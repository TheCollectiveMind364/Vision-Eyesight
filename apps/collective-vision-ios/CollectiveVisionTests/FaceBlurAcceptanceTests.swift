// Face-blur acceptance tests for docs/privacy/FACE_BLUR_SPEC.md.
//
// Chart, registry, and production-gate checks run in the CollectiveVisionTests
// bundle, which CI executes on an iPhone simulator. productionFaceBlurGate()
// calls FramePrivacyGate.accept.

import Compression
import CryptoKit
import Foundation
import Testing
import UIKit
@testable import CollectiveVision

@Suite("Face blur")
struct FaceBlurAcceptanceTests {
    @MainActor
    @Test func uprightSyntheticFrameKeepsTopAndBottomThroughPrivacyGate() throws {
        let width = 8
        let height = 8
        var bytes: [UInt8] = []
        for y in 0..<height {
            let rowPixel: [UInt8] = y < height / 2 ? [255, 0, 0, 255] : [0, 0, 255, 255]
            for _ in 0..<width { bytes.append(contentsOf: rowPixel) }
        }
        let image = try #require(FramePixels.image(rgba: bytes, width: width, height: height))
        let raw = try #require(FramePixels.rawFrame(from: image, source: .mock))
        let release = FramePrivacyGate(detector: NoFacesForOrientation()).accept(raw)
        let frame = try #require(releasedForOrientation(release))
        #expect(frame.width == width)
        #expect(frame.height == height)
        let top = (1 * width + 1) * 4
        let bottom = ((height - 2) * width + 1) * 4
        #expect(frame.rgba[top] > frame.rgba[top + 2], "The top stripe must stay red")
        #expect(frame.rgba[bottom + 2] > frame.rgba[bottom], "The bottom stripe must stay blue")
    }

    @MainActor
    @Test func rightOrientedSyntheticFrameTurnsHorizontalBandsIntoVerticalBands() throws {
        let width = 8
        let height = 6
        var bytes: [UInt8] = []
        for y in 0..<height {
            let pixel: [UInt8] = y < height / 2 ? [255, 0, 0, 255] : [0, 0, 255, 255]
            for _ in 0..<width { bytes.append(contentsOf: pixel) }
        }
        let image = try #require(FramePixels.image(rgba: bytes, width: width, height: height))
        let original = try #require(image.cgImage)
        let rotated = UIImage(cgImage: original, scale: 1, orientation: .right)
        let raw = try #require(FramePixels.rawFrame(from: rotated, source: .mock))
        let release = FramePrivacyGate(detector: NoFacesForOrientation()).accept(raw)
        let frame = try #require(releasedForOrientation(release))
        try #require(frame.width == height && frame.height == width)
        let left = (frame.width + 1) * 4
        let right = (frame.width + frame.width - 2) * 4
        #expect(frame.rgba[left + 2] > frame.rgba[left], "The bottom blue band rotates to the left")
        #expect(frame.rgba[right] > frame.rgba[right + 2], "The top red band rotates to the right")
    }

    @Test func syntheticFaceChartMatchesItsPixelRulesAndCopies() throws {
        let root = try repoRoot()
        let canonicalPng = try Data(contentsOf: root.appending(path: "docs/privacy/fixtures/synthetic_face_v1.png"))
        let canonicalChart = try String(contentsOf: root.appending(path: "docs/privacy/fixtures/synthetic_face_v1.txt"), encoding: .utf8)
        let chart = try parseChart(canonicalChart)
        #expect(sha256Hex(canonicalPng) == chart.sha256)
        try assertChart(decodeRgbPng(canonicalPng), chart)
        for copy in chart.copies {
            let directory = root.appending(path: copy, directoryHint: .isDirectory)
            let png = try Data(contentsOf: directory.appending(path: "synthetic_face_v1.png"))
            let text = try String(contentsOf: directory.appending(path: "synthetic_face_v1.txt"), encoding: .utf8)
            #expect(png == canonicalPng)
            #expect(text == canonicalChart)
        }
    }

    @Test func auditedFrameSinksMatchTheRegistry() throws {
        let root = try repoRoot()
        let registry = try parseRegistry(String(contentsOf: root.appending(path: "docs/privacy/frame_sink_registry.txt"), encoding: .utf8))
        let problems = try scanSinks(root: root, registry: registry)
        #expect(problems.isEmpty, "\(problems.joined(separator: "\n"))")
    }

    @Test
    func faceRegionIsObscuredBeforePreviewDetectorOcrAndBarcode() throws {
        let input = try loadCanonicalChart()
        let gate = try productionFaceBlurGate()
        let decision = gate.accept(
            input.image,
            detector: FixedFaces(faces: [FaceRect(x: input.chart.faceX, y: input.chart.faceY, width: input.chart.faceWidth, height: input.chart.faceHeight)])
        )
        guard case .released(let released) = decision else {
            throw FixtureError("success path must release a frame")
        }
        try assertObscured(input.image, released, input.chart)
        let sinks = SinkLog()
        fanOut(decision, sinks)
        try assertSinksMatchReleased(sinks, released)
        try assertNoRawFaceLeak(sinks, input.chart)
    }

    @Test
    func detectorErrorWithholdsOrFullyObscuresTheFrame() throws {
        let input = try loadCanonicalChart()
        let gate = try productionFaceBlurGate()
        let decision = gate.accept(input.image, detector: FailingFaces())
        try assertFailClosed(decision, input.image, input.chart)
        let sinks = SinkLog()
        fanOut(decision, sinks)
        try assertFailClosedFanOut(decision, sinks, input.chart)
        try assertNoRawFaceLeak(sinks, input.chart)
    }

    @Test
    func missingDetectorWithholdsOrFullyObscuresTheFrame() throws {
        let input = try loadCanonicalChart()
        let gate = try productionFaceBlurGate()
        let decision = gate.accept(input.image, detector: nil)
        try assertFailClosed(decision, input.image, input.chart)
        let sinks = SinkLog()
        fanOut(decision, sinks)
        try assertFailClosedFanOut(decision, sinks, input.chart)
        try assertNoRawFaceLeak(sinks, input.chart)
    }

    @Test
    func ungatedFrameSinkListIsEmpty() throws {
        let root = try repoRoot()
        let registry = try parseRegistry(String(contentsOf: root.appending(path: "docs/privacy/frame_sink_registry.txt"), encoding: .utf8))
        let bare = registry.ungated.filter { $0.status == "ungated" }
        #expect(bare.isEmpty)
        #expect(registry.ungated.allSatisfy { allowedSinkStatus.contains($0.status) })
    }

    @Test
    func defaultBuildCannotReachUngatedLiveScanners() throws {
        let root = try repoRoot()
        let scanner = try String(contentsOf: root.appending(path: "apps/collective-vision-ios/CollectiveVision/Inventory/BarcodeScannerView.swift"), encoding: .utf8)
        #expect(!stripComments(scanner).contains("DataScannerViewController("))
        let preserved = try String(contentsOf: root.appending(path: "docs/privacy/preserved/IosDataScannerBarcodeView.swift"), encoding: .utf8)
        #expect(preserved.contains("DataScannerViewController("))
        let slow = LiveFramePipeline(gate: FramePrivacyGate(detector: SlowFaces()))
        let raw = RawFrame(width: 2, height: 2, rgba: [UInt8](repeating: 0, count: 16), source: .mock)
        var previewCalls = 0
        var previewWasNil = false
        var downstream = 0
        slow.submit(raw, preview: { frame in
            previewCalls += 1
            previewWasNil = frame == nil
        }, detectObjects: { _ in downstream += 1 }, readText: { _ in downstream += 1 }, readBarcode: { _ in downstream += 1 })
        #expect(previewCalls == 1)
        #expect(previewWasNil)
        #expect(downstream == 0)
        if case .withheld = FramePrivacyGate(detector: nil).accept(raw) {
        } else {
            Issue.record("a missing detector must withhold the frame")
        }
    }

    @Test
    func realVisionDetectorRunsOnTheSyntheticChart() throws {
        let input = try loadCanonicalChart()
        var rgba = [UInt8](repeating: 255, count: input.image.width * input.image.height * 4)
        for y in 0..<input.image.height {
            for x in 0..<input.image.width {
                let pixel = input.image.pixel(x, y)
                let index = (y * input.image.width + x) * 4
                rgba[index] = UInt8(pixel.r)
                rgba[index + 1] = UInt8(pixel.g)
                rgba[index + 2] = UInt8(pixel.b)
            }
        }
        let raw = RawFrame(width: input.image.width, height: input.image.height, rgba: rgba, source: .stillPhoto)
        let release = FramePrivacyGate(detector: VisionFaceRectangleDetector()).accept(raw)
        guard case .shown(let frame) = release else {
            throw FixtureError("real Vision detector should release the non-photographic chart or withhold only on error")
        }
        #expect(frame.width == input.image.width)
        #expect(frame.height == input.image.height)
    }

    @Test
    func privacySourcesDoNotReferenceNetworkClients() throws {
        let root = try repoRoot()
        let directories = [
            "apps/collective-vision-android/app/src/main/java/com/collective/vision/privacy",
            "apps/collective-vision-ios/CollectiveVision/Privacy",
        ]
        let banned = ["http://", "https://", "HttpURLConnection", "OkHttp", "URLSession", "ktor"]
        var problems: [String] = []
        let manager = FileManager.default
        for relative in directories {
            let directory = root.appending(path: relative, directoryHint: .isDirectory)
            var isDirectory: ObjCBool = false
            guard manager.fileExists(atPath: directory.path, isDirectory: &isDirectory), isDirectory.boolValue else {
                throw FixtureError("missing privacy directory \(relative)")
            }
            guard let enumerator = manager.enumerator(at: directory, includingPropertiesForKeys: nil) else { continue }
            for case let file as URL in enumerator {
                guard file.hasDirectoryPath == false else { continue }
                let text = try String(contentsOf: file, encoding: .utf8)
                for token in banned where text.contains(token) {
                    problems.append("\(file.path) contains \(token)")
                }
            }
        }
        #expect(problems.isEmpty, "\(problems.joined(separator: "\n"))")
    }
}

private struct FixtureError: Error, CustomStringConvertible {
    var description: String
    init(_ description: String) { self.description = description }
}

private struct Rgb: Equatable {
    var r: Int
    var g: Int
    var b: Int
}

private struct RgbImage: Equatable {
    var width: Int
    var height: Int
    var rgb: [UInt8]

    func pixel(_ x: Int, _ y: Int) -> Rgb {
        let index = (y * width + x) * 3
        return Rgb(r: Int(rgb[index]), g: Int(rgb[index + 1]), b: Int(rgb[index + 2]))
    }
}

private struct FaceRect {
    var x: Int
    var y: Int
    var width: Int
    var height: Int
}

private protocol FaceBoxDetector: Sendable {
    func findFaces(_ image: RgbImage) throws -> [FaceRect]
}

private struct FixedFaces: FaceBoxDetector {
    var faces: [FaceRect]
    func findFaces(_ image: RgbImage) throws -> [FaceRect] { faces }
}

private struct FailingFaces: FaceBoxDetector {
    func findFaces(_ image: RgbImage) throws -> [FaceRect] {
        throw FixtureError("face detector failed")
    }
}

private enum GateDecision {
    case released(RgbImage)
    case withheld
}

private protocol FaceBlurGate {
    func accept(_ image: RgbImage, detector: FaceBoxDetector?) -> GateDecision
}

private struct PendingFaceBlur: Error, CustomStringConvertible {
    var description: String {
        "PENDING: return the production gate. See docs/privacy/FACE_BLUR_SPEC.md section 10."
    }
}

private struct ProductionFaceBlurGate: FaceBlurGate {
    func accept(_ image: RgbImage, detector: FaceBoxDetector?) -> GateDecision {
        var rgba = [UInt8](repeating: 255, count: image.width * image.height * 4)
        for y in 0..<image.height {
            for x in 0..<image.width {
                let pixel = image.pixel(x, y)
                let index = (y * image.width + x) * 4
                rgba[index] = UInt8(pixel.r)
                rgba[index + 1] = UInt8(pixel.g)
                rgba[index + 2] = UInt8(pixel.b)
            }
        }
        let raw = RawFrame(width: image.width, height: image.height, rgba: rgba, source: .mock)
        let faceDetector: (any OnDeviceFaceDetector)?
        if let detector {
            faceDetector = ChartFaceDetector(detector: detector)
        } else {
            faceDetector = nil
        }
        switch FramePrivacyGate(detector: faceDetector).accept(raw) {
        case .shown(let frame):
            var rgb = [UInt8](repeating: 0, count: frame.width * frame.height * 3)
            for index in 0..<(frame.width * frame.height) {
                rgb[index * 3] = frame.rgba[index * 4]
                rgb[index * 3 + 1] = frame.rgba[index * 4 + 1]
                rgb[index * 3 + 2] = frame.rgba[index * 4 + 2]
            }
            return .released(RgbImage(width: frame.width, height: frame.height, rgb: rgb))
        case .withheld:
            return .withheld
        }
    }
}

private struct NoFacesForOrientation: OnDeviceFaceDetector {
    func detect(_ frame: RawFrame) throws -> [CGRect] { [] }
}

private func releasedForOrientation(_ result: FrameRelease) -> ReleasedFrame? {
    if case .shown(let frame) = result { return frame }
    return nil
}

private struct ChartFaceDetector: OnDeviceFaceDetector {
    let detector: any FaceBoxDetector

    func detect(_ frame: RawFrame) throws -> [CGRect] {
        var rgb = [UInt8]()
        rgb.reserveCapacity(frame.width * frame.height * 3)
        var index = 0
        while index + 3 < frame.rgba.count {
            rgb.append(frame.rgba[index])
            rgb.append(frame.rgba[index + 1])
            rgb.append(frame.rgba[index + 2])
            index += 4
        }
        let image = RgbImage(width: frame.width, height: frame.height, rgb: rgb)
        let faces = try detector.findFaces(image)
        var rects: [CGRect] = []
        rects.reserveCapacity(faces.count)
        for face in faces {
            rects.append(CGRect(x: face.x, y: face.y, width: face.width, height: face.height))
        }
        return rects
    }
}

private func productionFaceBlurGate() throws -> any FaceBlurGate {
    ProductionFaceBlurGate()
}

private final class SinkLog {
    var preview: [RgbImage?] = []
    var detector: [RgbImage] = []
    var ocr: [RgbImage] = []
    var barcode: [RgbImage] = []
    var order: [String] = []
}

private func fanOut(_ decision: GateDecision, _ sinks: SinkLog) {
    switch decision {
    case .released(let image):
        sinks.order.append(contentsOf: ["preview", "detector", "ocr", "barcode"])
        sinks.preview.append(image)
        sinks.detector.append(image)
        sinks.ocr.append(image)
        sinks.barcode.append(image)
    case .withheld:
        sinks.order.append("preview")
        sinks.preview.append(nil)
    }
}

private struct FaceChart {
    var width: Int
    var height: Int
    var faceX: Int
    var faceY: Int
    var faceWidth: Int
    var faceHeight: Int
    var bleed: Int
    var background: Rgb
    var faceEven: Rgb
    var faceOdd: Rgb
    var sentinelX: Int
    var sentinelY: Int
    var sentinel: Rgb
    var adjacentL1Max: Int
    var fullObscure: Rgb
    var sha256: String
    var copies: [String]
}

private struct ChartImage {
    var chart: FaceChart
    var image: RgbImage
}

private func loadCanonicalChart() throws -> ChartImage {
    let root = try repoRoot()
    let chart = try parseChart(String(contentsOf: root.appending(path: "docs/privacy/fixtures/synthetic_face_v1.txt"), encoding: .utf8))
    let image = try decodeRgbPng(Data(contentsOf: root.appending(path: "docs/privacy/fixtures/synthetic_face_v1.png")))
    return ChartImage(chart: chart, image: image)
}

private func parseChart(_ text: String) throws -> FaceChart {
    var values: [String: String] = [:]
    var copies: [String] = []
    for raw in text.split(whereSeparator: \.isNewline) {
        let line = raw.trimmingCharacters(in: .whitespaces)
        if line.isEmpty || line.hasPrefix("#") { continue }
        guard let colon = line.firstIndex(of: ":") else { continue }
        let key = line[..<colon].trimmingCharacters(in: .whitespaces)
        let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
        if key == "copy" {
            copies.append(String(value))
        } else {
            values[String(key)] = String(value)
        }
    }
    func rgb(_ key: String) throws -> Rgb {
        let parts = try required(values[key], key).split(separator: ",")
        guard parts.count == 3, let r = Int(parts[0]), let g = Int(parts[1]), let b = Int(parts[2]) else {
            throw FixtureError("bad rgb \(key)")
        }
        return Rgb(r: r, g: g, b: b)
    }
    return FaceChart(
        width: try integer(values, "width"),
        height: try integer(values, "height"),
        faceX: try integer(values, "face_x"),
        faceY: try integer(values, "face_y"),
        faceWidth: try integer(values, "face_width"),
        faceHeight: try integer(values, "face_height"),
        bleed: try integer(values, "bleed"),
        background: try rgb("background"),
        faceEven: try rgb("face_even"),
        faceOdd: try rgb("face_odd"),
        sentinelX: try integer(values, "sentinel_x"),
        sentinelY: try integer(values, "sentinel_y"),
        sentinel: try rgb("sentinel_rgb"),
        adjacentL1Max: try integer(values, "adjacent_l1_max"),
        fullObscure: try rgb("full_obscure"),
        sha256: try required(values["sha256"], "sha256"),
        copies: copies
    )
}

private func integer(_ values: [String: String], _ key: String) throws -> Int {
    guard let parsed = Int(try required(values[key], key)) else { throw FixtureError("bad integer \(key)") }
    return parsed
}

private func required(_ value: String?, _ key: String) throws -> String {
    guard let value else { throw FixtureError("missing \(key)") }
    return value
}

private func expectedPixel(_ chart: FaceChart, _ x: Int, _ y: Int) -> Rgb {
    if x == chart.sentinelX && y == chart.sentinelY { return chart.sentinel }
    let insideFace = x >= chart.faceX && x < chart.faceX + chart.faceWidth &&
        y >= chart.faceY && y < chart.faceY + chart.faceHeight
    if insideFace { return (x + y) % 2 == 0 ? chart.faceEven : chart.faceOdd }
    return chart.background
}

private func assertChart(_ image: RgbImage, _ chart: FaceChart) throws {
    guard image.width == chart.width, image.height == chart.height else {
        throw FixtureError("size \(image.width)x\(image.height)")
    }
    for y in 0..<image.height {
        for x in 0..<image.width {
            let actual = image.pixel(x, y)
            let expected = expectedPixel(chart, x, y)
            if actual != expected {
                throw FixtureError("pixel \(x),\(y) is \(actual) expected \(expected)")
            }
        }
    }
}

private func assertObscured(_ input: RgbImage, _ output: RgbImage, _ chart: FaceChart) throws {
    guard input.width == output.width, input.height == output.height else {
        throw FixtureError("size changed")
    }
    let left = chart.faceX - chart.bleed
    let top = chart.faceY - chart.bleed
    let right = chart.faceX + chart.faceWidth + chart.bleed
    let bottom = chart.faceY + chart.faceHeight + chart.bleed
    for y in 0..<output.height {
        for x in 0..<output.width {
            let expanded = x >= left && x < right && y >= top && y < bottom
            if expanded {
                if output.pixel(x, y) == input.pixel(x, y) {
                    throw FixtureError("expanded face pixel \(x),\(y) stayed raw")
                }
            } else if output.pixel(x, y) != input.pixel(x, y) {
                throw FixtureError("pixel \(x),\(y) outside the bleed changed")
            }
        }
    }
    let faceRight = chart.faceX + chart.faceWidth
    let faceBottom = chart.faceY + chart.faceHeight
    for y in chart.faceY..<faceBottom {
        for x in chart.faceX..<faceRight {
            if x + 1 < faceRight && channelL1(output.pixel(x, y), output.pixel(x + 1, y)) > chart.adjacentL1Max {
                throw FixtureError("horizontal detail survived at \(x),\(y)")
            }
            if y + 1 < faceBottom && channelL1(output.pixel(x, y), output.pixel(x, y + 1)) > chart.adjacentL1Max {
                throw FixtureError("vertical detail survived at \(x),\(y)")
            }
        }
    }
}

private func assertFailClosed(_ decision: GateDecision, _ input: RgbImage, _ chart: FaceChart) throws {
    switch decision {
    case .withheld:
        return
    case .released(let image):
        guard image.width == input.width, image.height == input.height else {
            throw FixtureError("obscured frame size changed")
        }
        for y in 0..<image.height {
            for x in 0..<image.width where image.pixel(x, y) != chart.fullObscure {
                throw FixtureError("pixel \(x),\(y) is not fully obscured")
            }
        }
    }
}

private func assertFailClosedFanOut(_ decision: GateDecision, _ sinks: SinkLog, _ chart: FaceChart) throws {
    switch decision {
    case .withheld:
        guard sinks.order == ["preview"], sinks.preview.count == 1, sinks.preview[0] == nil,
              sinks.detector.isEmpty, sinks.ocr.isEmpty, sinks.barcode.isEmpty else {
            throw FixtureError("withhold still called a downstream consumer")
        }
    case .released(let image):
        try assertSinksMatchReleased(sinks, image)
        _ = chart
    }
}

private func assertSinksMatchReleased(_ sinks: SinkLog, _ released: RgbImage) throws {
    guard sinks.order == ["preview", "detector", "ocr", "barcode"],
          sinks.preview.count == 1, sinks.preview[0] == released,
          sinks.detector == [released], sinks.ocr == [released], sinks.barcode == [released] else {
        throw FixtureError("consumers did not receive only the released frame")
    }
}

private func assertNoRawFaceLeak(_ sinks: SinkLog, _ chart: FaceChart) throws {
    let images = sinks.preview.compactMap { $0 } + sinks.detector + sinks.ocr + sinks.barcode
    for image in images where image.pixel(chart.sentinelX, chart.sentinelY) == chart.sentinel {
        throw FixtureError("a consumer received the raw sentinel pixel")
    }
}

private func channelL1(_ first: Rgb, _ second: Rgb) -> Int {
    abs(first.r - second.r) + abs(first.g - second.g) + abs(first.b - second.b)
}

private func decodeRgbPng(_ data: Data) throws -> RgbImage {
    guard data.count > 8, data[data.startIndex] == 0x89 else { throw FixtureError("not a png") }
    var offset = 8
    var width = 0
    var height = 0
    var idat = Data()
    while offset + 8 <= data.count {
        let length = readBE(data, offset)
        let typeStart = data.index(data.startIndex, offsetBy: offset + 4)
        let type = String(data: data[typeStart..<data.index(typeStart, offsetBy: 4)], encoding: .ascii) ?? ""
        let start = offset + 8
        let end = start + length
        if type == "IHDR" {
            width = readBE(data, start)
            height = readBE(data, start + 4)
            let bitDepth = data[data.index(data.startIndex, offsetBy: start + 8)]
            let colorType = data[data.index(data.startIndex, offsetBy: start + 9)]
            let interlace = data[data.index(data.startIndex, offsetBy: start + 12)]
            guard bitDepth == 8, colorType == 2, interlace == 0 else { throw FixtureError("unsupported png") }
        } else if type == "IDAT" {
            let rangeStart = data.index(data.startIndex, offsetBy: start)
            idat.append(data[rangeStart..<data.index(rangeStart, offsetBy: length)])
        } else if type == "IEND" {
            break
        }
        offset = end + 4
    }
    let expected = height * (width * 3 + 1)
    let inflated = [UInt8](try inflateZlib(idat, expectedSize: expected))
    var rgb = [UInt8](repeating: 0, count: width * height * 3)
    var source = 0
    let rowBytes = width * 3
    for y in 0..<height {
        let filter = inflated[source]
        source += 1
        guard filter == 0 else { throw FixtureError("unsupported png filter \(filter)") }
        rgb.replaceSubrange((y * rowBytes)..<(y * rowBytes + rowBytes), with: inflated[source..<(source + rowBytes)])
        source += rowBytes
    }
    return RgbImage(width: width, height: height, rgb: rgb)
}

private func readBE(_ data: Data, _ offset: Int) -> Int {
    let start = data.index(data.startIndex, offsetBy: offset)
    return (Int(data[start]) << 24) |
        (Int(data[data.index(start, offsetBy: 1)]) << 16) |
        (Int(data[data.index(start, offsetBy: 2)]) << 8) |
        Int(data[data.index(start, offsetBy: 3)])
}

private func inflateZlib(_ data: Data, expectedSize: Int) throws -> Data {
    // PNG stores RFC 1950 zlib framing; Apple's COMPRESSION_ZLIB reads raw DEFLATE.
    guard data.count > 6, expectedSize > 0 else { throw FixtureError("truncated PNG zlib stream") }
    let cmf = Int(data[data.startIndex])
    let flags = Int(data[data.index(after: data.startIndex)])
    guard cmf & 0x0f == 8, cmf >> 4 <= 7, flags & 0x20 == 0,
          ((cmf << 8) | flags) % 31 == 0 else {
        throw FixtureError("unsupported PNG zlib header")
    }
    let payload = data.dropFirst(2).dropLast(4)
    let expectedAdler32 = readBE(data, data.count - 4)
    let output = UnsafeMutablePointer<UInt8>.allocate(capacity: expectedSize)
    defer { output.deallocate() }
    let produced = payload.withUnsafeBytes { raw -> Int in
        guard let base = raw.bindMemory(to: UInt8.self).baseAddress else { return 0 }
        return compression_decode_buffer(output, expectedSize, base, payload.count, nil, COMPRESSION_ZLIB)
    }
    guard produced == expectedSize else {
        throw FixtureError("zlib produced \(produced) bytes, expected \(expectedSize)")
    }
    let decoded = UnsafeBufferPointer(start: output, count: produced)
    var adlerLow = 1
    var adlerHigh = 0
    for byte in decoded {
        adlerLow = (adlerLow + Int(byte)) % 65521
        adlerHigh = (adlerHigh + adlerLow) % 65521
    }
    guard ((adlerHigh << 16) | adlerLow) == expectedAdler32 else {
        throw FixtureError("PNG zlib checksum mismatch")
    }
    return Data(UnsafeRawBufferPointer(start: output, count: produced))
}

private let allowedSinkStatus: Set<String> = ["gated", "blocked", "ungated-behind-flag"]

private struct UngatedSink {
    var path: String
    var marker: String
    var count: Int
    var status: String
    var note: String
}

private struct SinkRegistry {
    var gateToken: String
    var roots: [String]
    var markers: [String]
    var ungated: [UngatedSink]
}

private func parseRegistry(_ text: String) throws -> SinkRegistry {
    var gateToken = ""
    var roots: [String] = []
    var markers: [String] = []
    var ungated: [UngatedSink] = []
    for raw in text.split(whereSeparator: \.isNewline) {
        let line = raw.trimmingCharacters(in: .whitespaces)
        if line.isEmpty || line.hasPrefix("#") { continue }
        guard let colon = line.firstIndex(of: ":") else { continue }
        let key = line[..<colon].trimmingCharacters(in: .whitespaces)
        let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
        switch key {
        case "gate_token":
            gateToken = String(value)
        case "root":
            roots.append(String(value))
        case "marker":
            markers.append(String(value))
        case "ungated":
            let parts = value.split(separator: "|").map { $0.trimmingCharacters(in: .whitespaces) }
            guard parts.count == 5, let count = Int(parts[2]), allowedSinkStatus.contains(parts[3]) else {
                throw FixtureError("bad ungated row \(line)")
            }
            ungated.append(UngatedSink(path: parts[0], marker: parts[1], count: count, status: parts[3], note: parts[4]))
        default:
            break
        }
    }
    return SinkRegistry(gateToken: gateToken, roots: roots, markers: markers, ungated: ungated)
}

private func scanSinks(root: URL, registry: SinkRegistry) throws -> [String] {
    var expected: [String: UngatedSink] = [:]
    for row in registry.ungated {
        expected["\(row.path)\u{0}\(row.marker)"] = row
    }
    var problems: [String] = []
    var seen = Set<String>()
    let manager = FileManager.default
    for relative in registry.roots {
        let directory = root.appending(path: relative, directoryHint: .isDirectory)
        var isDirectory: ObjCBool = false
        guard manager.fileExists(atPath: directory.path, isDirectory: &isDirectory), isDirectory.boolValue else {
            problems.append("missing scan root \(relative)")
            continue
        }
        guard let enumerator = manager.enumerator(at: directory, includingPropertiesForKeys: [.isRegularFileKey]) else { continue }
        for case let file as URL in enumerator {
            guard file.pathExtension == "kt" || file.pathExtension == "swift" else { continue }
            let values = try file.resourceValues(forKeys: [.isRegularFileKey])
            guard values.isRegularFile == true else { continue }
            let text = try String(contentsOf: file, encoding: .utf8)
            let relativePath = relativePath(file, root: root)
            let callsGate = gateEvidence(stripComments(text))
            for marker in registry.markers {
                let count = countOf(text, marker)
                guard count > 0 else { continue }
                let key = "\(relativePath)\u{0}\(marker)"
                guard let row = expected[key] else {
                    if !callsGate {
                        problems.append("\(relativePath) contains \"\(marker)\" x\(count) and does not call \(registry.gateToken)")
                    }
                    continue
                }
                seen.insert(key)
                if row.count != count {
                    problems.append("\(relativePath) contains \"\(marker)\" x\(count); registry expects \(row.count)")
                }
                if row.status == "gated" || row.status == "blocked" {
                    if !callsGate && !ingressMarkers.contains(marker) {
                        problems.append("\(relativePath) marker \"\(marker)\" is \(row.status) but has no FramePrivacyGate call or ReleasedFrame use")
                    }
                } else if row.status == "ungated-behind-flag" {
                    if !text.contains("allowUngatedSystemScanner") {
                        problems.append("\(relativePath) marker \"\(marker)\" is ungated-behind-flag but does not check allowUngatedSystemScanner")
                    }
                } else {
                    problems.append("\(relativePath) marker \"\(marker)\" has status \(row.status)")
                }
            }
        }
    }
    for row in registry.ungated {
        let key = "\(row.path)\u{0}\(row.marker)"
        if row.count == 0 {
            let file = root.appending(path: row.path)
            let text = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
            if countOf(text, row.marker) != 0 {
                problems.append("\(row.path) still contains \"\(row.marker)\"")
            }
            seen.insert(key)
        }
        if !seen.contains(key) {
            problems.append("missing expected sink \(row.path) [\"\(row.marker)\"] x\(row.count)")
        }
    }
    return problems
}

private let ingressMarkers: Set<String> = [
    "onFrame?(",
    "frame.makeUIImage()",
    "AVCaptureVideoDataOutput",
    "PhoneCameraAdapter",
]

private func stripComments(_ text: String) -> String {
    let withoutBlocks = text.replacingOccurrences(of: "/\\*[\\s\\S]*?\\*/", with: "", options: .regularExpression)
    return withoutBlocks.split(separator: "\n", omittingEmptySubsequences: false).map { line in
        guard let marker = line.range(of: "//") else { return String(line) }
        return String(line[..<marker.lowerBound])
    }.joined(separator: "\n")
}

private func gateEvidence(_ stripped: String) -> Bool {
    stripped.contains("FramePrivacyGate(") || stripped.contains("LiveFramePipeline(") || stripped.contains("ReleasedFrame") || stripped.contains("OnDeviceFaceDetector")
}

private struct SlowFaces: OnDeviceFaceDetector {
    func detect(_ frame: RawFrame) throws -> [CGRect] {
        Thread.sleep(forTimeInterval: 0.08)
        return []
    }
}

private func countOf(_ text: String, _ marker: String) -> Int {
    var count = 0
    var search = text.startIndex
    while let range = text.range(of: marker, range: search..<text.endIndex) {
        count += 1
        search = range.upperBound
    }
    return count
}

private func relativePath(_ file: URL, root: URL) -> String {
    let rootPath = root.standardizedFileURL.path
    let prefix = rootPath.hasSuffix("/") ? rootPath : rootPath + "/"
    let path = file.standardizedFileURL.path
    guard path.hasPrefix(prefix) else { return path }
    return String(path.dropFirst(prefix.count))
}

private func repoRoot() throws -> URL {
    var url = URL(fileURLWithPath: #filePath)
    let manager = FileManager.default
    for _ in 0..<10 {
        url.deleteLastPathComponent()
        let marker = url.appending(path: "docs/privacy/frame_sink_registry.txt")
        if manager.fileExists(atPath: marker.path) { return url }
    }
    throw FixtureError("repository root not found from \(#filePath)")
}

private func sha256Hex(_ data: Data) -> String {
    SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
}
