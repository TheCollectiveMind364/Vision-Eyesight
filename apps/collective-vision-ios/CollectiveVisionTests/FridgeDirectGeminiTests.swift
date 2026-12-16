import XCTest
@testable import CollectiveVision

/// Christmas fridge PoC: Direct Free Cloud (No Mac) mode. Pure request building, parsing and errors.
final class FridgeDirectGeminiTests: XCTestCase {
    /// Made-up key used only to prove it never leaks into URLs or errors.
    private let fakeKey = "test-key-not-real-12345"

    // MARK: Request builder

    func testGenerateRequestURLHeadersAndBody() throws {
        let jpeg = Data([0xFF, 0xD8, 0xFF, 0xE0, 0x01, 0x02])
        let request = try FridgeGemini.makeGenerateRequest(jpeg: jpeg, apiKey: "  \(fakeKey)\n", model: "")
        XCTAssertEqual(request.url?.absoluteString,
                       "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent")
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertEqual(request.value(forHTTPHeaderField: "x-goog-api-key"), fakeKey)
        XCTAssertNil(request.url?.query)
        XCTAssertFalse(request.url!.absoluteString.contains(fakeKey))
        let body = try XCTUnwrap(request.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        let parts = try XCTUnwrap(((json["contents"] as? [[String: Any]])?.first)?["parts"] as? [[String: Any]])
        XCTAssertEqual(parts.count, 2)
        XCTAssertEqual(parts[0]["text"] as? String, FridgeGemini.prompt)
        let inline = try XCTUnwrap(parts[1]["inlineData"] as? [String: Any])
        XCTAssertEqual(inline["mimeType"] as? String, "image/jpeg")
        XCTAssertEqual(Data(base64Encoded: try XCTUnwrap(inline["data"] as? String)), jpeg)
        XCTAssertFalse(String(decoding: body, as: UTF8.self).contains(fakeKey))
    }

    func testModelOverrideAndModelsPrefix() throws {
        let request = try FridgeGemini.makeGenerateRequest(jpeg: Data([1]), apiKey: fakeKey, model: " models/gemini-2.5-flash ")
        XCTAssertEqual(request.url?.absoluteString,
                       "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent")
        XCTAssertEqual(FridgeGemini.normalizedModel(nil), "gemini-3.5-flash-lite")
        XCTAssertNil(FridgeGemini.normalizedModel("bad/model?key=x"))
        XCTAssertThrowsError(try FridgeGemini.makeGenerateRequest(jpeg: Data([1]), apiKey: fakeKey, model: "../x")) { error in
            XCTAssertEqual(error as? FridgeGemini.GeminiError, .invalidModel("../x"))
        }
    }

    func testMissingOrBlankKeyFails() {
        for key: String? in [nil, "", "   \n"] {
            XCTAssertThrowsError(try FridgeGemini.makeGenerateRequest(jpeg: Data([1]), apiKey: key, model: "")) { error in
                XCTAssertEqual(error as? FridgeGemini.GeminiError, .missingKey)
            }
            XCTAssertThrowsError(try FridgeGemini.makeModelCheckRequest(apiKey: key, model: "")) { error in
                XCTAssertEqual(error as? FridgeGemini.GeminiError, .missingKey)
            }
        }
    }

    func testModelCheckRequest() throws {
        let request = try FridgeGemini.makeModelCheckRequest(apiKey: fakeKey, model: "gemini-3.5-flash-lite")
        XCTAssertEqual(request.url?.absoluteString,
                       "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite")
        XCTAssertEqual(request.httpMethod, "GET")
        XCTAssertEqual(request.value(forHTTPHeaderField: "x-goog-api-key"), fakeKey)
        XCTAssertNil(request.url?.query)
        let ok = Data(#"{"name":"models/gemini-3.5-flash-lite","displayName":"Gemini 3.5 Flash-Lite"}"#.utf8)
        XCTAssertEqual(try FridgeGemini.parseModelCheck(data: ok, status: 200, apiKey: fakeKey), "Gemini 3.5 Flash-Lite")
    }

    // MARK: Response parser

    private func geminiReply(_ text: String) -> Data {
        let escaped = String(decoding: try! JSONEncoder().encode(text), as: UTF8.self)
        return Data(#"{"candidates":[{"content":{"parts":[{"text":\#(escaped)}],"role":"model"}}]}"#.utf8)
    }

    func testParsesPlainJSONText() throws {
        let items = try FridgeGemini.parseGenerateResponse(
            data: geminiReply(#"{"items":[{"name":"milk carton","count":1},{"name":"eggs","count":12}]}"#),
            status: 200, apiKey: fakeKey)
        XCTAssertEqual(items, [FridgeDetectedItem(name: "Milk", count: 1), FridgeDetectedItem(name: "Eggs", count: 12)])
    }

    func testParsesFencedAndChattyText() throws {
        let fenced = "Here you go:\n\u{60}\u{60}\u{60}json\n{\"items\": [{\"name\": \"orange juice bottle\", \"count\": \"2\"}, {\"name\": \"butter\", \"count\": 0}]}\n\u{60}\u{60}\u{60}"
        XCTAssertEqual(try FridgeGemini.parseGenerateResponse(data: geminiReply(fenced), status: 200, apiKey: fakeKey),
                       [FridgeDetectedItem(name: "Orange Juice", count: 2)])
        let chatty = #"Sure! [{"name":"yogurt cups","count":4},{"name":"Yogurt","count":1}] hope that helps"#
        XCTAssertEqual(FridgeGemini.parseItems(fromModelText: chatty), [FridgeDetectedItem(name: "Yogurt", count: 5)])
    }

    func testMalformedOrEmptyCandidates() {
        for body in [#"{"candidates":[]}"#, #"{}"#, #"{"candidates":[{"content":{"parts":[{"text":""}]}}]}"#,
                     #"{"promptFeedback":{"blockReason":"OTHER"}}"#] {
            XCTAssertThrowsError(try FridgeGemini.parseGenerateResponse(data: Data(body.utf8), status: 200, apiKey: fakeKey)) { error in
                XCTAssertEqual(error as? FridgeGemini.GeminiError, .noText, body)
            }
        }
        XCTAssertThrowsError(try FridgeGemini.parseGenerateResponse(data: Data("not json".utf8), status: 200, apiKey: fakeKey)) { error in
            XCTAssertEqual(error as? FridgeGemini.GeminiError, .badResponse)
        }
        for text in ["", "nothing here", #"{"items": "milk"}"#, #"{"items": [{"name": "milk""#] {
            XCTAssertEqual(FridgeGemini.parseItems(fromModelText: text), [], text)
        }
    }

    func testHTTPErrorsNeverContainTheKey() {
        let leaky = Data(#"{"error":{"code":400,"message":"API key not valid: \#(fakeKey) AIzaSyFAKEFAKEFAKEFAKE","status":"INVALID_ARGUMENT"}}"#.utf8)
        for status in [400, 401, 403, 404, 429, 500, 503] {
            XCTAssertThrowsError(try FridgeGemini.parseGenerateResponse(data: leaky, status: status, apiKey: fakeKey)) { error in
                guard case .http(let got, let message)? = error as? FridgeGemini.GeminiError else {
                    return XCTFail("expected http error for \(status)")
                }
                XCTAssertEqual(got, status)
                XCTAssertFalse(message.contains(fakeKey), "key leaked for \(status)")
                XCTAssertFalse(message.contains("AIza"), "key-like text leaked for \(status)")
                XCTAssertFalse((error.localizedDescription).contains(fakeKey))
                if status == 429 { XCTAssertTrue((error as? FridgeGemini.GeminiError)?.isRateLimited ?? false) }
            }
            XCTAssertThrowsError(try FridgeGemini.parseModelCheck(data: leaky, status: status, apiKey: fakeKey)) { error in
                XCTAssertFalse(error.localizedDescription.contains(fakeKey))
            }
        }
        XCTAssertEqual(FridgeGemini.sanitize("see https://x/?key=\(fakeKey)&a=1", apiKey: nil).contains(fakeKey), false)
    }

    func testHTTPErrorMessages() {
        XCTAssertThrowsError(try FridgeGemini.parseGenerateResponse(data: Data(), status: 429, apiKey: fakeKey)) { error in
            XCTAssertTrue(error.localizedDescription.contains("429"))
        }
        XCTAssertThrowsError(try FridgeGemini.parseGenerateResponse(data: Data(), status: 403, apiKey: fakeKey)) { error in
            XCTAssertTrue(error.localizedDescription.contains("refused the key"))
        }
    }

    // MARK: Modes

    func testModeDefaults() {
        XCTAssertEqual(FridgeScanMode.allCases.first, .directCloud)
        XCTAssertEqual(FridgeScanMode.directCloud.title, "Direct Free Cloud (No Mac)")
        XCTAssertEqual(FridgeScanMode.localMac.title, "Local Mac Server")
        XCTAssertEqual(FridgeScanMode.directCloud.defaultIntervalSeconds, 3.5)
        XCTAssertEqual(FridgeScanMode.localMac.defaultIntervalSeconds, 1.8)
        XCTAssertEqual(FridgeScanMode(rawValue: "directCloud"), .directCloud)
    }

    func testPromptMatchesMacServer() throws {
        // Keep the phone's prompt identical to poc/christmas-fridge/mac-server/server.py.
        // Walk up from this file until the repo root that holds poc/christmas-fridge is found.
        var dir = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        var source: String?
        for _ in 0..<8 {
            let candidate = dir.appending(path: "poc/christmas-fridge/mac-server/server.py")
            if let text = try? String(contentsOf: candidate, encoding: .utf8) { source = text; break }
            dir.deleteLastPathComponent()
        }
        guard let source else {
            throw XCTSkip("server.py not found next to the app sources")
        }
        let start = try XCTUnwrap(source.range(of: "PROMPT = ("))
        let end = try XCTUnwrap(source.range(of: "\n)\n", range: start.upperBound..<source.endIndex))
        let block = source[start.upperBound..<end.lowerBound]
        var pieces: [String] = []
        var current = ""
        var inString = false
        var escaped = false
        for ch in block {
            if inString {
                if escaped { current.append(ch == "\"" ? "\"" : "\\"); if ch != "\"" { current.append(ch) }; escaped = false }
                else if ch == "\\" { escaped = true }
                else if ch == "\"" { inString = false; pieces.append(current); current = "" }
                else { current.append(ch) }
            } else if ch == "\"" { inString = true }
        }
        XCTAssertEqual(pieces.joined(), FridgeGemini.prompt)
    }
}
