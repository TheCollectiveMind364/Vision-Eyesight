// Face-blur acceptance tests for docs/privacy/FACE_BLUR_SPEC.md.
//
// Chart and registry checks run in the CollectiveVisionTests bundle, which CI
// executes on an iPhone simulator. Gate tests are .disabled until the production
// gate exists. productionFaceBlurGate() is the seam to point at that type.

import Compression
import CryptoKit
import Foundation
import Testing

@Suite("Face blur")
struct FaceBlurAcceptanceTests {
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

    @Test func faceBlurGateIsNotImplementedYet() throws {
        let root = try repoRoot()
        let androidGate = root.appending(path: "apps/collective-vision-android/app/src/main/java/com/collective/vision/privacy/FramePrivacyGate.kt")
        let iosGate = root.appending(path: "apps/collective-vision-ios/CollectiveVision/Privacy/FramePrivacyGate.swift")
        #expect(!FileManager.default.fileExists(atPath: androidGate.path))
        #expect(!FileManager.default.fileExists(atPath: iosGate.path))
    }

    @Test(.disabled("PENDING: the production face-blur gate is not implemented. See docs/privacy/FACE_BLUR_SPEC.md section 10."))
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

    @Test(.disabled("PENDING: the production face-blur gate is not implemented. See docs/privacy/FACE_BLUR_SPEC.md section 10."))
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

    @Test(.disabled("PENDING: the production face-blur gate is not implemented. See docs/privacy/FACE_BLUR_SPEC.md section 10."))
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

    @Test(.disabled("PENDING: enable when every ungated row has been removed. See docs/privacy/FACE_BLUR_SPEC.md section 10."))
    func ungatedFrameSinkListIsEmpty() throws {
        let root = try repoRoot()
        let registry = try parseRegistry(String(contentsOf: root.appending(path: "docs/privacy/frame_sink_registry.txt"), encoding: .utf8))
        #expect(registry.ungated.isEmpty)
    }

    @Test(.disabled("PENDING: enable with the privacy sources. See docs/privacy/FACE_BLUR_SPEC.md FB-5."))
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

private protocol FaceBoxDetector {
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

private func productionFaceBlurGate() throws -> any FaceBlurGate {
    throw PendingFaceBlur()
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
    // PNG IDAT is a zlib wrapper. Apple's COMPRESSION_ZLIB decoder reads raw
    // deflate, so the 2-byte header and 4-byte Adler trailer are removed first.
    // The wrapped buffer is attempted second in case a future SDK accepts it.
    var attempts: [Data] = []
    if data.count > 6, data[data.startIndex] == 0x78 {
        let start = data.index(data.startIndex, offsetBy: 2)
        let end = data.index(data.endIndex, offsetBy: -4)
        attempts.append(data.subdata(in: start..<end))
    }
    attempts.append(data)
    var notes: [String] = []
    for attempt in attempts {
        if let decoded = decodeDeflate(attempt, expectedSize: expectedSize) {
            return decoded
        }
        notes.append("\(attempt.count) input bytes did not expand to \(expectedSize)")
    }
    throw FixtureError("zlib decode failed (\(notes.joined(separator: "; ")))")
}

private func decodeDeflate(_ data: Data, expectedSize: Int) -> Data? {
    let capacity = expectedSize + 64
    let output = UnsafeMutablePointer<UInt8>.allocate(capacity: capacity)
    defer { output.deallocate() }
    let scratchSize = compression_decode_scratch_buffer_size(COMPRESSION_ZLIB)
    let scratch = UnsafeMutableRawPointer.allocate(byteCount: scratchSize, alignment: 16)
    defer { scratch.deallocate() }
    let produced = data.withUnsafeBytes { raw -> Int in
        guard let base = raw.bindMemory(to: UInt8.self).baseAddress else { return 0 }
        return compression_decode_buffer(output, capacity, base, data.count, scratch, COMPRESSION_ZLIB)
    }
    guard produced == expectedSize else { return nil }
    return Data(UnsafeRawBufferPointer(start: output, count: produced))
}

private struct UngatedSink {
    var path: String
    var marker: String
    var count: Int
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
            guard parts.count == 4, let count = Int(parts[2]) else { throw FixtureError("bad ungated row \(line)") }
            ungated.append(UngatedSink(path: parts[0], marker: parts[1], count: count))
        default:
            break
        }
    }
    return SinkRegistry(gateToken: gateToken, roots: roots, markers: markers, ungated: ungated)
}

private func scanSinks(root: URL, registry: SinkRegistry) throws -> [String] {
    var expected: [String: Int] = [:]
    for row in registry.ungated {
        expected["\(row.path)\u{0}\(row.marker)"] = row.count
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
            if text.contains(registry.gateToken) { continue }
            for marker in registry.markers {
                let count = countOf(text, marker)
                guard count > 0 else { continue }
                let key = "\(relativePath)\u{0}\(marker)"
                seen.insert(key)
                if expected[key] != count {
                    problems.append("\(relativePath) contains \"\(marker)\" x\(count); registry expects \(expected[key] ?? 0)")
                }
            }
        }
    }
    for row in registry.ungated {
        let key = "\(row.path)\u{0}\(row.marker)"
        if !seen.contains(key) {
            problems.append("missing expected sink \(row.path) [\"\(row.marker)\"] x\(row.count)")
        }
    }
    return problems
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
