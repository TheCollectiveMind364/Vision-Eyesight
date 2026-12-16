import XCTest
import UIKit
@testable import CollectiveVision

/// Christmas fridge PoC: merger, decoding and image resizing.
final class FridgeListMergerTests: XCTestCase {
    private func frame(_ pairs: (String, Int)...) -> [FridgeDetectedItem] {
        pairs.map { FridgeDetectedItem(name: $0.0, count: $0.1) }
    }

    func testCanonicalization() {
        let cases: [String: String] = [
            "milk carton": "milk", "Milk": "milk", "  carton of   MILK ": "milk", "a jug of milk": "milk",
            "bottle of ketchup": "ketchup", "ketchup bottle": "ketchup", "pack of sparkling water": "sparkling water",
            "sparkling water cans": "sparkling water", "eggs": "egg", "egg carton": "egg", "strawberries": "strawberry",
            "tomatoes": "tomato", "OJ": "orange juice", "3 apples": "apple", "2x yogurt cups": "yogurt",
            "7up": "7up", "hummus": "hummus", "swiss cheese": "swiss cheese", "half gallon of milk": "milk",
            "leftovers container": "leftovers", "box": "box",
        ]
        for (raw, expected) in cases {
            XCTAssertEqual(FridgeListMerger.canonicalKey(raw), expected, raw)
        }
        XCTAssertEqual(FridgeListMerger.canonicalKey("   "), "")
        XCTAssertEqual(FridgeListMerger.displayName("carton of eggs"), "Eggs")
        XCTAssertEqual(FridgeListMerger.displayName("oj"), "Orange Juice")
    }

    func testNeedsTwoSightings() {
        var merger = FridgeListMerger()
        merger.ingest(frame(("pickles", 1)))
        XCTAssertEqual(merger.itemCount, 0)
        XCTAssertEqual(merger.pendingNames, ["Pickles"])
        merger.ingest(frame(("jar of pickles", 1)))
        XCTAssertEqual(merger.items.map(\.name), ["Pickles"])
        XCTAssertTrue(merger.pendingNames.isEmpty)
    }

    func testThreeSecondsOnOneMilkIsOne() {
        var merger = FridgeListMerger()
        for _ in 0..<30 { merger.ingest(frame(("milk carton", 1))) }
        XCTAssertEqual(merger.itemCount, 1)
        XCTAssertEqual(merger.totalCount, 1)
        XCTAssertEqual(merger.items.first?.name, "Milk")
    }

    func testPeakVisibleCountAndDuplicatesWithinFrame() {
        var merger = FridgeListMerger()
        merger.ingest(frame(("eggs", 6)))
        merger.ingest(frame(("eggs", 12)))
        merger.ingest(frame(("eggs", 4)))
        XCTAssertEqual(merger.items.first?.count, 12)
        merger.ingest(frame(("milk", 1), ("milk carton", 1)))
        merger.ingest(frame(("milk", 1)))
        XCTAssertEqual(merger.items.last?.count, 2)
        merger.ingest(frame(("butter", 0), ("", 3)))
        merger.ingest(frame(("butter", -1)))
        XCTAssertEqual(merger.itemCount, 2)
    }

    func testLookAwayKeepsItems() {
        var merger = FridgeListMerger(confirmThreshold: 1)
        merger.ingest(frame(("milk", 1), ("butter", 1)))
        merger.ingest([])
        merger.ingest(frame(("cheese", 1)))
        XCTAssertEqual(merger.items.map(\.name), ["Milk", "Butter", "Cheese"])
        XCTAssertEqual(merger.totalCount, 3)
    }

    func testPlusMinusClampAndManualCountWins() throws {
        var merger = FridgeListMerger(confirmThreshold: 1)
        merger.ingest(frame(("yogurt", 4)))
        let id = try XCTUnwrap(merger.items.first?.id)
        merger.decrement(id: id)
        merger.ingest(frame(("yogurt", 4)))
        XCTAssertEqual(merger.items.first?.count, 3)
        for _ in 0..<5 { merger.decrement(id: id) }
        XCTAssertEqual(merger.items.first?.count, 1)
        merger.increment(id: id)
        XCTAssertEqual(merger.totalCount, 2)
    }

    func testRemoveStaysRemovedUntilClear() throws {
        var merger = FridgeListMerger(confirmThreshold: 1)
        merger.ingest(frame(("fridge shelf", 1)))
        merger.remove(id: try XCTUnwrap(merger.items.first?.id))
        merger.ingest(frame(("fridge shelf", 1)))
        XCTAssertEqual(merger.itemCount, 0)
        merger.clear()
        merger.ingest(frame(("fridge shelf", 1)))
        XCTAssertEqual(merger.itemCount, 1)
    }

    func testRenameKeepsAliasAndMerges() throws {
        var merger = FridgeListMerger(confirmThreshold: 1)
        merger.ingest(frame(("white bottle", 1), ("milk", 2)))
        let white = try XCTUnwrap(merger.items.first { $0.key == "white" })
        XCTAssertTrue(merger.rename(id: white.id, to: "Ranch dressing"))
        merger.ingest(frame(("white bottle", 1)))
        XCTAssertEqual(merger.items.map(\.name), ["Ranch dressing", "Milk"])
        XCTAssertEqual(merger.items.first?.count, 1)
        XCTAssertTrue(merger.rename(id: white.id, to: "milk"))
        XCTAssertEqual(merger.items.map(\.key), ["milk"])
        XCTAssertEqual(merger.items.first?.count, 2)
        merger.ingest(frame(("white bottle", 1)))
        XCTAssertEqual(merger.itemCount, 1)
        XCTAssertFalse(merger.rename(id: UUID(), to: "x"))
        XCTAssertFalse(merger.rename(id: try XCTUnwrap(merger.items.first?.id), to: "   "))
    }

    func testClearResetsEverything() {
        var merger = FridgeListMerger()
        merger.ingest(frame(("milk", 1), ("eggs", 12)))
        merger.ingest(frame(("milk", 1)))
        merger.clear()
        XCTAssertEqual(merger.itemCount, 0)
        XCTAssertEqual(merger.totalCount, 0)
        XCTAssertTrue(merger.pendingNames.isEmpty)
    }

    func testJSONDecoding() throws {
        let json = #"{"items":[{"name":"Milk","count":1},{"name":"Eggs","count":"12"},{"item":"Butter"},{"name":"Cheese","count":2.6}],"backend":"fake","latency_ms":42}"#
        let response = try JSONDecoder().decode(FridgeFrameResponse.self, from: Data(json.utf8))
        XCTAssertEqual(response.items, [
            FridgeDetectedItem(name: "Milk", count: 1), FridgeDetectedItem(name: "Eggs", count: 12),
            FridgeDetectedItem(name: "Butter", count: 1), FridgeDetectedItem(name: "Cheese", count: 3),
        ])
        XCTAssertEqual(response.backend, "fake")
        XCTAssertEqual(response.latencyMs, 42)
        let empty = try JSONDecoder().decode(FridgeFrameResponse.self, from: Data(#"{"error":"x"}"#.utf8))
        XCTAssertTrue(empty.items.isEmpty)
        let health = try JSONDecoder().decode(FridgeHealth.self, from: Data(#"{"status":"ok","backend":"ollama","model":"qwen2.5vl:7b"}"#.utf8))
        XCTAssertEqual(health.model, "qwen2.5vl:7b")
    }

    func testDecodeFrameStatusHandling() throws {
        let url = try XCTUnwrap(URL(string: "http://192.168.1.20:8787/fridge/frame"))
        let ok = try XCTUnwrap(HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil))
        let bad = try XCTUnwrap(HTTPURLResponse(url: url, statusCode: 502, httpVersion: nil, headerFields: nil))
        let body = Data(#"{"items":[{"name":"milk","count":1}],"backend":"fake","latency_ms":1}"#.utf8)
        XCTAssertEqual(try FridgeFrameClient.decodeFrame(data: body, response: ok).items.count, 1)
        XCTAssertThrowsError(try FridgeFrameClient.decodeFrame(data: Data(#"{"error":"Ollama down","items":[]}"#.utf8), response: bad)) { error in
            XCTAssertEqual(error as? FridgeClientError, .server(status: 502, message: "Ollama down"))
        }
        XCTAssertThrowsError(try FridgeFrameClient.decodeFrame(data: Data("nope".utf8), response: ok)) { error in
            XCTAssertEqual(error as? FridgeClientError, .badResponse)
        }
    }

    func testNormalizedBaseURL() {
        XCTAssertEqual(FridgeFrameClient.normalizedBaseURL("192.168.1.20:8787")?.absoluteString, "http://192.168.1.20:8787")
        XCTAssertEqual(FridgeFrameClient.normalizedBaseURL(" http://robbies-mac.local:8787/ ")?.absoluteString, "http://robbies-mac.local:8787")
        XCTAssertNil(FridgeFrameClient.normalizedBaseURL(""))
        XCTAssertNil(FridgeFrameClient.normalizedBaseURL("ftp://mac:8787"))
    }

    @MainActor
    func testImageResizedTo640JPEG() throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let source = UIGraphicsImageRenderer(size: CGSize(width: 504, height: 896), format: format).image { context in
            UIColor.orange.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 504, height: 896))
        }
        let data = try XCTUnwrap(FridgeImageEncoder.jpegData(from: source))
        XCTAssertEqual(Array(data.prefix(3)), [0xFF, 0xD8, 0xFF])
        let decoded = try XCTUnwrap(UIImage(data: data))
        XCTAssertEqual(decoded.size.height * decoded.scale, 640, accuracy: 1)
        XCTAssertEqual(decoded.size.width * decoded.scale, 360, accuracy: 1)
    }
}
