// Christmas fridge proof of concept (Dec 2026): sends a glasses frame to the Mac server about every
// 1.8 s and feeds the answers into FridgeListMerger. Frames are resized and JPEG-encoded in memory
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

/// Drives a fridge scan: samples frames, posts them, merges the answers. Session-local only.
@MainActor
@Observable
final class FridgeScanController {
    enum Status: Equatable {
        case idle
        case checking
        case connected(String)
        case scanning
        case waitingForCamera
        case error(String)
    }

    static let serverURLKey = "fridgePoC.serverURL"
    static let defaultServerURL = "http://robbies-mac.local:8787"

    private(set) var merger = FridgeListMerger()
    private(set) var status: Status = .idle
    private(set) var isScanning = false
    private(set) var isRequestInFlight = false
    private(set) var framesSent = 0
    private(set) var lastLatencyMs: Int?
    var serverURLText: String

    @ObservationIgnored private let frameProvider: @MainActor () -> UIImage?
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let session: URLSession
    @ObservationIgnored private let sampleInterval: Duration
    @ObservationIgnored private var loop: Task<Void, Never>?
    /// Bumped by clear(), so an answer that arrives after Clear can't refill the list.
    @ObservationIgnored private var generation = 0

    init(
        frameProvider: @escaping @MainActor () -> UIImage?,
        defaults: UserDefaults = .standard,
        session: URLSession = .shared,
        sampleInterval: Duration = .milliseconds(1800)
    ) {
        self.frameProvider = frameProvider
        self.defaults = defaults
        self.session = session
        self.sampleInterval = sampleInterval
        serverURLText = defaults.string(forKey: Self.serverURLKey) ?? Self.defaultServerURL
    }

    func persistServerURL() {
        defaults.set(serverURLText.trimmingCharacters(in: .whitespacesAndNewlines), forKey: Self.serverURLKey)
    }

    func start() {
        guard !isScanning else { return }
        persistServerURL()
        guard let url = FridgeFrameClient.normalizedBaseURL(serverURLText) else {
            status = .error(FridgeClientError.invalidURL.errorDescription ?? "Invalid server address.")
            return
        }
        let client = FridgeFrameClient(baseURL: url, session: session)
        let interval = sampleInterval
        isScanning = true
        status = .scanning
        loop = Task { [weak self] in
            while !Task.isCancelled {
                self?.tick(client: client)
                do { try await Task.sleep(for: interval) } catch { return }
            }
        }
    }

    func stop() {
        loop?.cancel()
        loop = nil
        isScanning = false
        if case .error = status { return }
        status = .idle
    }

    func testConnection() async {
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

    private func tick(client: FridgeFrameClient) {
        guard isScanning, !isRequestInFlight else { return }
        guard let image = frameProvider() else {
            status = .waitingForCamera
            return
        }
        guard let jpeg = FridgeImageEncoder.jpegData(from: image) else { return }
        isRequestInFlight = true
        let started = generation
        Task { [weak self] in
            do {
                let response = try await client.sendFrame(jpeg)
                self?.finish(response: response, generation: started)
            } catch {
                self?.finish(error: error, url: client.baseURL)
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

    private func finish(error: Error, url: URL) {
        isRequestInFlight = false
        if isScanning { status = .error(Self.message(for: error, url: url)) }
    }

    static func message(for error: Error, url: URL) -> String {
        if let urlError = error as? URLError {
            switch urlError.code {
            case .cannotConnectToHost, .cannotFindHost, .timedOut, .networkConnectionLost, .notConnectedToInternet, .dnsLookupFailed:
                return "Can't reach the Mac at \(url.absoluteString). Is server.py running on the same Wi-Fi?"
            case .appTransportSecurityRequiresSecureConnection:
                return "iOS blocked plain http to \(url.host ?? "the Mac"). Use the Mac's IP address or .local name."
            default:
                return urlError.localizedDescription
            }
        }
        return (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
    }
}
