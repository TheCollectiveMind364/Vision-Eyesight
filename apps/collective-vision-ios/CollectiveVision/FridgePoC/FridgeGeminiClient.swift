// Christmas fridge proof of concept (Dec 2026): Direct Free Cloud (No Mac) mode.
// The phone sends each glasses frame straight to Google's Gemini API over HTTPS, so the demo works
// on cellular or any Wi-Fi without a Mac. Pure Foundation, no UIKit or SwiftUI, so it is unit-tested
// on Linux as well as in Xcode.
//
// The API key goes only in the "x-goog-api-key" header: never in the URL, never logged, and removed
// from any error text before it is shown.

import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Which vision service reads the frames.
enum FridgeScanMode: String, CaseIterable, Identifiable, Sendable {
    /// Phone -> Gemini over HTTPS. No Mac needed.
    case directCloud
    /// Phone -> server.py on Robbie's Mac on the same Wi-Fi.
    case localMac

    var id: String { rawValue }

    var title: String {
        switch self {
        case .directCloud: return "Direct Free Cloud (No Mac)"
        case .localMac: return "Local Mac Server"
        }
    }

    /// Default seconds between frames: 3.5 s keeps direct cloud under free-tier per-minute limits.
    var defaultIntervalSeconds: Double {
        switch self {
        case .directCloud: return 3.5
        case .localMac: return 1.8
        }
    }

    static let intervalChoices: [Double] = [1.8, 2.5, 3.5, 5, 8, 10]
}

/// Pure request building, response parsing and error sanitising for Gemini.
enum FridgeGemini {
    static let defaultModel = "gemini-3.5-flash-lite"
    static let baseURL = "https://generativelanguage.googleapis.com/v1beta/models/"
    static let apiKeyHeader = "x-goog-api-key"
    /// How long to wait after HTTP 429 before sending another frame.
    static let rateLimitPauseSeconds: Double = 20

    /// The same prompt as poc/christmas-fridge/mac-server/server.py.
    static let prompt = "You are looking through smart glasses into an open home refrigerator. "
        + "List only the food and drink items you can actually see in this image. "
        + "Use short everyday names such as \"milk\", \"eggs\", \"orange juice\", \"butter\", \"leftovers\". "
        + "Count how many of each item are visible in this image; if unsure, use 1. "
        + "Do not list shelves, the fridge itself, hands, people, or anything you cannot see. "
        + "Reply with JSON only, exactly in this form: {\"items\": [{\"name\": \"milk\", \"count\": 1}]}. "
        + "If you see no food or drink, reply {\"items\": []}."

    enum GeminiError: LocalizedError, Equatable {
        case missingKey
        case invalidModel(String)
        case http(status: Int, message: String)
        case noText
        case badResponse

        var isRateLimited: Bool {
            if case .http(let status, _) = self { return status == 429 }
            return false
        }

        var errorDescription: String? {
            switch self {
            case .missingKey:
                return "Paste your free Google AI Studio key in the Gemini key field first."
            case .invalidModel(let model):
                return "\"\(model)\" isn't a valid Gemini model name. Use letters, numbers, dots and dashes."
            case .http(_, let message):
                return message
            case .noText:
                return "Gemini sent no answer for this frame."
            case .badResponse:
                return "Gemini's answer could not be read."
            }
        }
    }

    /// Trimmed model name, or the default when blank. Letters, digits, ".", "_" and "-" only.
    static func normalizedModel(_ text: String?) -> String? {
        var model = (text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if model.isEmpty { model = defaultModel }
        if model.hasPrefix("models/") { model.removeFirst("models/".count) }
        guard !model.isEmpty, model.count <= 100,
              model.allSatisfy({ ($0.isASCII && ($0.isLetter || $0.isNumber)) || $0 == "." || $0 == "_" || $0 == "-" })
        else { return nil }
        return model
    }

    static func generateURL(model: String) -> URL? { URL(string: baseURL + model + ":generateContent") }
    static func modelInfoURL(model: String) -> URL? { URL(string: baseURL + model) }

    private struct GenerateRequest: Encodable {
        struct Content: Encodable { let parts: [Part] }
        struct Part: Encodable {
            let text: String?
            let inlineData: InlineData?
        }
        struct InlineData: Encodable {
            let mimeType: String
            let data: String
        }
        struct GenerationConfig: Encodable {
            let temperature: Double
            let responseMimeType: String
        }
        let contents: [Content]
        let generationConfig: GenerationConfig
    }

    /// POST generateContent with the JPEG inline as base64 and the key in the header.
    static func makeGenerateRequest(jpeg: Data, apiKey: String?, model: String, timeout: TimeInterval = 30) throws -> URLRequest {
        let key = (apiKey ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw GeminiError.missingKey }
        guard let model = normalizedModel(model) else { throw GeminiError.invalidModel(model) }
        guard let url = generateURL(model: model) else { throw GeminiError.invalidModel(model) }
        let body = GenerateRequest(
            contents: [.init(parts: [
                .init(text: prompt, inlineData: nil),
                .init(text: nil, inlineData: .init(mimeType: "image/jpeg", data: jpeg.base64EncodedString())),
            ])],
            generationConfig: .init(temperature: 0, responseMimeType: "application/json")
        )
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(key, forHTTPHeaderField: apiKeyHeader)
        request.timeoutInterval = timeout
        request.httpBody = try JSONEncoder().encode(body)
        return request
    }

    /// GET models/<model>: checks the key and model name without sending an image.
    static func makeModelCheckRequest(apiKey: String?, model: String, timeout: TimeInterval = 10) throws -> URLRequest {
        let key = (apiKey ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw GeminiError.missingKey }
        guard let model = normalizedModel(model) else { throw GeminiError.invalidModel(model) }
        guard let url = modelInfoURL(model: model) else { throw GeminiError.invalidModel(model) }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(key, forHTTPHeaderField: apiKeyHeader)
        request.timeoutInterval = timeout
        return request
    }

    // MARK: - Responses

    private struct GenerateResponse: Decodable {
        struct Candidate: Decodable {
            struct Content: Decodable {
                struct Part: Decodable { let text: String? }
                let parts: [Part]?
            }
            let content: Content?
        }
        let candidates: [Candidate]?
    }

    private struct ErrorEnvelope: Decodable {
        struct Body: Decodable {
            let message: String?
            let status: String?
        }
        let error: Body?
    }

    private struct ModelInfo: Decodable {
        let name: String?
        let displayName: String?
    }

    /// Removes the key and anything that looks like a Google API key from text shown to people.
    static func sanitize(_ text: String, apiKey: String?) -> String {
        var result = text
        if let key = apiKey?.trimmingCharacters(in: .whitespacesAndNewlines), !key.isEmpty {
            result = result.replacingOccurrences(of: key, with: "[key]")
        }
        result = result.replacingOccurrences(of: #"AIza[0-9A-Za-z_\-]{10,}"#, with: "[key]", options: .regularExpression)
        result = result.replacingOccurrences(of: #"key=[^&\s"]+"#, with: "key=[key]", options: .regularExpression)
        return String(result.prefix(200))
    }

    static func httpError(status: Int, data: Data, apiKey: String?) -> GeminiError {
        let detail = (try? JSONDecoder().decode(ErrorEnvelope.self, from: data))?.error
        let reason = sanitize(detail?.message ?? "", apiKey: apiKey)
        let message: String
        switch status {
        case 400 where (detail?.status ?? "") == "INVALID_ARGUMENT" && reason.localizedCaseInsensitiveContains("api key"):
            message = "Gemini rejected the key. Check the key pasted in the app."
        case 400:
            message = "Gemini rejected the request (HTTP 400)." + (reason.isEmpty ? "" : " " + reason)
        case 401, 403:
            message = "Gemini refused the key (HTTP \(status)). Check the key, or that the Gemini API is enabled for it."
        case 404:
            message = "Gemini doesn't know this model (HTTP 404). Check the model name."
        case 429:
            message = "Gemini free-tier limit reached (HTTP 429). Pausing \(Int(rateLimitPauseSeconds)) s, then continuing."
        case 500...599:
            message = "Gemini had a server problem (HTTP \(status)). Trying again on the next frame."
        default:
            message = "Gemini answered with HTTP \(status)." + (reason.isEmpty ? "" : " " + reason)
        }
        return .http(status: status, message: message)
    }

    /// generateContent answer -> items, using the same parser rules as the Mac server.
    static func parseGenerateResponse(data: Data, status: Int, apiKey: String?) throws -> [FridgeDetectedItem] {
        guard (200..<300).contains(status) else { throw httpError(status: status, data: data, apiKey: apiKey) }
        guard let decoded = try? JSONDecoder().decode(GenerateResponse.self, from: data) else { throw GeminiError.badResponse }
        let text = (decoded.candidates?.first?.content?.parts ?? []).compactMap(\.text).joined()
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw GeminiError.noText }
        return parseItems(fromModelText: text)
    }

    /// models/<model> answer -> short description for the Connected status.
    static func parseModelCheck(data: Data, status: Int, apiKey: String?) throws -> String {
        guard (200..<300).contains(status) else { throw httpError(status: status, data: data, apiKey: apiKey) }
        guard let info = try? JSONDecoder().decode(ModelInfo.self, from: data), let name = info.name else {
            throw GeminiError.badResponse
        }
        return info.displayName ?? name
    }

    // MARK: - Model text -> items (mirrors fridge_parser.py)

    /// First JSON object or array in model text, including markdown fences or chatty text.
    static func extractJSON(from text: String) -> Any? {
        var candidates: [String] = []
        if let fence = text.range(of: "\u{60}\u{60}\u{60}(?:json)?\\s*([\\s\\S]*?)\u{60}\u{60}\u{60}",
                                  options: [.regularExpression, .caseInsensitive]) {
            let block = String(text[fence])
                .replacingOccurrences(of: "\u{60}\u{60}\u{60}json", with: "", options: .caseInsensitive)
                .replacingOccurrences(of: "\u{60}\u{60}\u{60}", with: "")
            candidates.append(block.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        candidates.append(text.trimmingCharacters(in: .whitespacesAndNewlines))
        for candidate in candidates {
            let scalars = Array(candidate.unicodeScalars)
            if let whole = jsonValue(candidate) { return whole }
            for (index, scalar) in scalars.enumerated() where scalar == "{" || scalar == "[" {
                if let slice = balancedSlice(scalars, from: index), let value = jsonValue(slice) { return value }
            }
        }
        return nil
    }

    private static func jsonValue(_ text: String) -> Any? {
        guard let data = text.data(using: .utf8) else { return nil }
        return try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
    }

    /// Text from an opening bracket to its matching close, respecting strings and escapes.
    private static func balancedSlice(_ scalars: [Unicode.Scalar], from start: Int) -> String? {
        var depth = 0
        var inString = false
        var escaped = false
        for index in start..<scalars.count {
            let s = scalars[index]
            if inString {
                if escaped { escaped = false }
                else if s == "\\" { escaped = true }
                else if s == "\"" { inString = false }
                continue
            }
            if s == "\"" { inString = true }
            else if s == "{" || s == "[" { depth += 1 }
            else if s == "}" || s == "]" {
                depth -= 1
                if depth == 0 {
                    var view = String.UnicodeScalarView()
                    view.append(contentsOf: scalars[start...index])
                    return String(view)
                }
            }
        }
        return nil
    }

    static func parseItems(fromModelText text: String) -> [FridgeDetectedItem] {
        let data = extractJSON(from: text)
        var raw: [Any]?
        if let object = data as? [String: Any] {
            raw = object["items"] as? [Any]
            if raw == nil { raw = object.values.compactMap { $0 as? [Any] }.first }
        } else if let array = data as? [Any] {
            raw = array
        }
        guard let raw else { return [] }
        var order: [String] = []
        var counts: [String: Int] = [:]
        var names: [String: String] = [:]
        for entry in raw {
            var name: String?
            var count: Int? = 1
            if let text = entry as? String {
                name = text
            } else if let object = entry as? [String: Any] {
                name = (object["name"] as? String) ?? (object["item"] as? String) ?? (object["label"] as? String)
                let rawCount = object["count"] ?? object["quantity"]
                count = lenientCount(rawCount)
            }
            let key = FridgeListMerger.canonicalKey(name ?? "")
            guard !key.isEmpty, let count, let valid = FridgeListMerger.validatedCount(count) else { continue }
            if counts[key] == nil {
                order.append(key)
                counts[key] = 0
                names[key] = FridgeListMerger.displayName(name ?? "")
            }
            counts[key] = min(FridgeListMerger.maxCount, (counts[key] ?? 0) + valid)
        }
        return order.map { FridgeDetectedItem(name: names[$0] ?? $0, count: counts[$0] ?? 1) }
    }

    /// Missing or unreadable means 1. Zero or negative is returned as-is and dropped by the caller.
    private static func lenientCount(_ value: Any?) -> Int? {
        guard let value, !(value is NSNull) else { return 1 }
        if let number = value as? NSNumber {
            // JSON true/false decode as NSNumber with this type code on Apple and Linux.
            if String(cString: number.objCType) == "c" { return 1 }
            let double = number.doubleValue
            guard double.isFinite else { return 1 }
            return Int(max(min(double.rounded(), 1000), -1000))
        }
        if let text = value as? String {
            guard let range = text.range(of: #"-?[0-9]+(\.[0-9]+)?"#, options: .regularExpression),
                  let double = Double(text[range]) else { return 1 }
            return Int(max(min(double.rounded(), 1000), -1000))
        }
        return 1
    }
}

/// Sends frames to Gemini directly from the phone.
struct FridgeGeminiClient: Sendable {
    let apiKey: String?
    let model: String
    var session: URLSession = .shared

    func sendFrame(_ jpeg: Data) async throws -> FridgeFrameResponse {
        let request = try FridgeGemini.makeGenerateRequest(jpeg: jpeg, apiKey: apiKey, model: model)
        let started = Date()
        let (data, response) = try await session.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        let items = try FridgeGemini.parseGenerateResponse(data: data, status: status, apiKey: apiKey)
        return FridgeFrameResponse(items: items, backend: "gemini " + (FridgeGemini.normalizedModel(model) ?? model),
                                   latencyMs: Int(Date().timeIntervalSince(started) * 1000))
    }

    func checkModel() async throws -> String {
        let request = try FridgeGemini.makeModelCheckRequest(apiKey: apiKey, model: model)
        let (data, response) = try await session.data(for: request)
        return try FridgeGemini.parseModelCheck(data: data, status: (response as? HTTPURLResponse)?.statusCode ?? 0, apiKey: apiKey)
    }
}
