// Christmas fridge proof of concept (Dec 2026): sends a glasses frame to the vision service about every
// 1.8 s (Mac) or 3.5 s (Gemini) and feeds the answers into FridgeListMerger. Frames are resized and JPEG-encoded in memory
// only; nothing is saved on the phone. A tick is skipped while the previous request is in flight.

import Foundation
import Observation
import UIKit

/// Resizes a frame from VisionViewModel.latestFrame (UIImage, 504x896 from the glasses) for upload.
@MainActor
enum FridgeImageEncoder {
    static func jpegData(from image: UIImage, maxDimension: CGFloat = 640, quality: CGFloat = 0.7) -> Data? {
        let size = CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
        guard size.width > 0, size.height > 0, maxDimension > 0 else { return nil }
        let scale = min(1, maxDimension / max(size.width, size.height))
        let target = CGSize(width: max(1, (size.width * scale).rounded()), height: max(1, (size.height * scale).rounded()))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: target, format: format)
        return renderer.jpegData(withCompressionQuality: quality) { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }
}

enum FridgeClientError: LocalizedError, Equatable {
    case invalidURL
    case server(status: Int, message: String?)
    case badResponse

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Enter the Mac server address, for example http://192.168.1.20:8787."
        case .server(let status, let message): return message ?? "The Mac server answered with HTTP \(status)."
        case .badResponse: return "The Mac server's answer could not be read."
        }
    }
}

/// HTTP client for poc/christmas-fridge/mac-server/server.py.
struct FridgeFrameClient: Sendable {
    let baseURL: URL
    var session: URLSession = .shared
    var frameTimeout: TimeInterval = 30
    var healthTimeout: TimeInterval = 5

    /// "192.168.1.20:8787" or "http://robbies-mac.local:8787/" -> http URL without a trailing slash.
    static func normalizedBaseURL(_ text: String) -> URL? {
        var value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return nil }
        if !value.contains("://") { value = "http://" + value }
        while value.hasSuffix("/") { value.removeLast() }
        guard let url = URL(string: value),
              let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https",
              let host = url.host, !host.isEmpty else { return nil }
        return url
    }

    func sendFrame(_ jpeg: Data) async throws -> FridgeFrameResponse {
        var request = URLRequest(url: baseURL.appending(path: "fridge/frame"))
        request.httpMethod = "POST"
        request.setValue("image/jpeg", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = frameTimeout
        let (data, response) = try await session.upload(for: request, from: jpeg)
        return try Self.decodeFrame(data: data, response: response)
    }

    func checkHealth() async throws -> FridgeHealth {
        var request = URLRequest(url: baseURL.appending(path: "health"))
        request.timeoutInterval = healthTimeout
        let (data, response) = try await session.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else { throw FridgeClientError.server(status: status, message: nil) }
        guard let health = try? JSONDecoder().decode(FridgeHealth.self, from: data) else { throw FridgeClientError.badResponse }
        return health
    }

    static func decodeFrame(data: Data, response: URLResponse) throws -> FridgeFrameResponse {
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        let decoded = try? JSONDecoder().decode(FridgeFrameResponse.self, from: data)
        guard (200..<300).contains(status) else {
            throw FridgeClientError.server(status: status, message: decoded?.error)
        }
        guard let decoded else { throw FridgeClientError.badResponse }
        return decoded
    }
}

/// Drives a fridge scan: samples frames, sends them (Gemini directly, or the Mac server), merges the
/// answers. Session-local only.
@MainActor
@Observable
final class FridgeScanController {
    enum Status: Equatable {
        case idle
        case checking
        case connected(String)
        case scanning
        case waitingForCamera
        case paused(String)
        case error(String)
    }

    static let serverURLKey = "fridgePoC.serverURL"
    static let defaultServerURL = "http://robbies-mac.local:8787"
    static let modeKey = "fridgePoC.mode"
    static let geminiModelKey = "fridgePoC.geminiModel"
    static func intervalKey(for mode: FridgeScanMode) -> String { "fridgePoC.interval." + mode.rawValue }

    private(set) var merger = FridgeListMerger()
    private(set) var status: Status = .idle
    private(set) var isScanning = false
    private(set) var isRequestInFlight = false
    private(set) var framesSent = 0
    private(set) var lastLatencyMs: Int?
    var serverURLText: String
    private(set) var mode: FridgeScanMode
    var geminiModelText: String
    /// Seconds between frames for the current mode.
    private(set) var intervalSeconds: Double
    /// Where the Gemini key comes from. The key itself is never stored on this object for display.
    private(set) var keySource: FridgeGeminiKeyStore.Source = .none

    @ObservationIgnored private let frameProvider: @MainActor () -> UIImage?
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let session: URLSession
    @ObservationIgnored private var loop: Task<Void, Never>?
    /// Bumped by clear(), so an answer that arrives after Clear can't refill the list.
    @ObservationIgnored private var generation = 0
    /// After HTTP 429, no frame is sent before this time.
    @ObservationIgnored private var pausedUntil: Date?

    init(
        frameProvider: @escaping @MainActor () -> UIImage?,
        defaults: UserDefaults = .standard,
        session: URLSession = .shared
    ) {
        self.frameProvider = frameProvider
        self.defaults = defaults
        self.session = session
        serverURLText = defaults.string(forKey: Self.serverURLKey) ?? Self.defaultServerURL
        let savedMode = defaults.string(forKey: Self.modeKey).flatMap(FridgeScanMode.init(rawValue:)) ?? .directCloud
        mode = savedMode
        geminiModelText = defaults.string(forKey: Self.geminiModelKey) ?? FridgeGemini.defaultModel
        let savedInterval = defaults.double(forKey: Self.intervalKey(for: savedMode))
        intervalSeconds = savedInterval > 0 ? savedInterval : savedMode.defaultIntervalSeconds
        keySource = FridgeGeminiKeyStore.currentKey().source
    }

    var hasGeminiKey: Bool { keySource != .none }

    func persistServerURL() {
        defaults.set(serverURLText.trimmingCharacters(in: .whitespacesAndNewlines), forKey: Self.serverURLKey)
    }

    func persistGeminiModel() {
        let model = FridgeGemini.normalizedModel(geminiModelText) ?? FridgeGemini.defaultModel
        geminiModelText = model
        defaults.set(model, forKey: Self.geminiModelKey)
    }

    func setMode(_ newMode: FridgeScanMode) {
        guard newMode != mode else { return }
        if isScanning { stop() }
        mode = newMode
        defaults.set(newMode.rawValue, forKey: Self.modeKey)
        let saved = defaults.double(forKey: Self.intervalKey(for: newMode))
        intervalSeconds = saved > 0 ? saved : newMode.defaultIntervalSeconds
        status = .idle
    }

    func setInterval(_ seconds: Double) {
        guard seconds > 0 else { return }
        intervalSeconds = seconds
        defaults.set(seconds, forKey: Self.intervalKey(for: mode))
    }

    // MARK: - Gemini key

    @discardableResult
    func saveGeminiKey(_ key: String) -> Bool {
        let ok = FridgeGeminiKeyStore.save(key)
        keySource = FridgeGeminiKeyStore.currentKey().source
        if !ok { status = .error("The key couldn't be saved in the Keychain.") }
        return ok
    }

    func clearGeminiKey() {
        FridgeGeminiKeyStore.save("")
        keySource = FridgeGeminiKeyStore.currentKey().source
        status = .idle
    }

    // MARK: - Scan

    private enum Destination {
        case mac(FridgeFrameClient)
        case gemini(FridgeGeminiClient)
    }

    private func destination() -> Destination? {
        switch mode {
        case .localMac:
            persistServerURL()
            guard let url = FridgeFrameClient.normalizedBaseURL(serverURLText) else {
                status = .error(FridgeClientError.invalidURL.errorDescription ?? "Invalid server address.")
                return nil
            }
            return .mac(FridgeFrameClient(baseURL: url, session: session))
        case .directCloud:
            persistGeminiModel()
            let key = FridgeGeminiKeyStore.currentKey()
            keySource = key.source
            guard key.key != nil else {
                status = .error(FridgeGemini.GeminiError.missingKey.errorDescription ?? "No Gemini key.")
                return nil
            }
            guard FridgeGemini.normalizedModel(geminiModelText) != nil else {
                status = .error(FridgeGemini.GeminiError.invalidModel(geminiModelText).errorDescription ?? "Invalid model.")
                return nil
            }
            return .gemini(FridgeGeminiClient(apiKey: key.key, model: geminiModelText, session: session))
        }
    }

    func start() {
        guard !isScanning, let destination = destination() else { return }
        let interval = Duration.milliseconds(Int(intervalSeconds * 1000))
        isScanning = true
        status = .scanning
        pausedUntil = nil
        loop = Task { [weak self] in
            while !Task.isCancelled {
                self?.tick(destination: destination)
                do { try await Task.sleep(for: interval) } catch { return }
            }
        }
    }

    func stop() {
        loop?.cancel()
        loop = nil
        isScanning = false
        pausedUntil = nil
        if case .error = status { return }
        status = .idle
    }

    /// Test button: Mac /health, or Gemini model lookup with the saved key.
    func testConnection() async {
        switch mode {
        case .localMac:
            persistServerURL()
            guard let url = FridgeFrameClient.normalizedBaseURL(serverURLText) else {
                status = .error(FridgeClientError.invalidURL.errorDescription ?? "Invalid server address.")
                return
            }
            status = .checking
            do {
                let health = try await FridgeFrameClient(baseURL: url, session: session).checkHealth()
                status = .connected("\(health.backend) · \(health.model)")
            } catch {
                status = .error(Self.message(for: error, url: url))
            }
        case .directCloud:
            guard case .gemini(let client)? = destination() else { return }
            status = .checking
            do {
                let name = try await client.checkModel()
                status = .connected("Gemini · \(name)")
            } catch {
                status = .error(Self.message(for: error, url: nil))
            }
        }
    }

    // MARK: - List edits

    func increment(id: UUID) { merger.increment(id: id) }
    func decrement(id: UUID) { merger.decrement(id: id) }
    func remove(id: UUID) { merger.remove(id: id) }
    func remove(atOffsets offsets: IndexSet) {
        let ids = offsets.compactMap { merger.items.indices.contains($0) ? merger.items[$0].id : nil }
        for id in ids { merger.remove(id: id) }
    }
    func rename(id: UUID, to name: String) { merger.rename(id: id, to: name) }
    func clear() {
        generation += 1
        merger.clear()
        framesSent = 0
    }

    // MARK: - Sampling

    private func tick(destination: Destination) {
        guard isScanning, !isRequestInFlight else { return }
        if let pausedUntil, pausedUntil > Date() {
            status = .paused("Gemini free-tier limit reached. Waiting \(max(1, Int(pausedUntil.timeIntervalSinceNow.rounded(.up)))) s…")
            return
        }
        pausedUntil = nil
        guard let image = frameProvider() else {
            status = .waitingForCamera
            return
        }
        guard let jpeg = FridgeImageEncoder.jpegData(from: image) else { return }
        isRequestInFlight = true
        let started = generation
        Task { [weak self] in
            do {
                let response: FridgeFrameResponse
                switch destination {
                case .mac(let client): response = try await client.sendFrame(jpeg)
                case .gemini(let client): response = try await client.sendFrame(jpeg)
                }
                self?.finish(response: response, generation: started)
            } catch {
                self?.finish(error: error, destination: destination)
            }
        }
    }

    private func finish(response: FridgeFrameResponse, generation started: Int) {
        isRequestInFlight = false
        framesSent += 1
        lastLatencyMs = response.latencyMs
        guard started == generation else { return }
        merger.ingest(response.items)
        if isScanning { status = .scanning }
    }

    private func finish(error: Error, destination: Destination) {
        isRequestInFlight = false
        guard isScanning else { return }
        if let geminiError = error as? FridgeGemini.GeminiError, geminiError.isRateLimited {
            pausedUntil = Date().addingTimeInterval(FridgeGemini.rateLimitPauseSeconds)
            status = .paused(geminiError.errorDescription ?? "Gemini free-tier limit reached. Pausing…")
            return
        }
        var url: URL?
        if case .mac(let client) = destination { url = client.baseURL }
        status = .error(Self.message(for: error, url: url))
    }

    static func message(for error: Error, url: URL?) -> String {
        if let urlError = error as? URLError {
            switch urlError.code {
            case .cannotConnectToHost, .cannotFindHost, .timedOut, .networkConnectionLost, .notConnectedToInternet, .dnsLookupFailed:
                if let url { return "Can't reach the Mac at \(url.absoluteString). Is server.py running on the same Wi-Fi?" }
                return "Can't reach Gemini. Check the phone's internet connection (cellular or Wi-Fi)."
            case .appTransportSecurityRequiresSecureConnection:
                return "iOS blocked plain http to \(url?.host ?? "the Mac"). Use the Mac's IP address or .local name."
            default:
                return urlError.localizedDescription
            }
        }
        return (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
    }
}
