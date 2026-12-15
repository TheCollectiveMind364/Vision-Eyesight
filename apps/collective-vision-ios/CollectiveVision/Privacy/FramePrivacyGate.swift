// The only publisher of camera and still-photo pixels.
// Face rectangles exist only inside accept. Nothing here opens a socket.
// FrontLabelReader from the live-count draft must take a ReleasedFrame.

import UIKit
import Vision

enum FrameSource: Sendable {
    case metaGlasses, phoneCamera, stillPhoto, mock
}

struct RawFrame: Sendable {
    var width: Int
    var height: Int
    var rgba: [UInt8]
    var source: FrameSource
}

protocol OnDeviceFaceDetector: Sendable {
    func detect(_ frame: RawFrame) throws -> [CGRect]
}

struct ReleasedFrame: Sendable {
    fileprivate init(width: Int, height: Int, rgba: [UInt8]) {
        self.width = width
        self.height = height
        self.rgba = rgba
    }

    let width: Int
    let height: Int
    let rgba: [UInt8]

    var uiImage: UIImage? { FramePixels.image(from: self) }
    var cgImage: CGImage? { uiImage?.cgImage }
}

enum FrameRelease {
    case shown(ReleasedFrame)
    case withheld
}

enum FaceBlurBudget {
    static let milliseconds: Int = 50
    static let withheldText = "Preview withheld until on-device face blur succeeds."
    static let detectLongSide = 640
}

struct FramePrivacyGate: Sendable {
    var detector: (any OnDeviceFaceDetector)?

    init(detector: (any OnDeviceFaceDetector)? = VisionFaceRectangleDetector()) {
        self.detector = detector
    }

    func accept(_ raw: RawFrame) -> FrameRelease {
        guard let detector else { return .withheld }
        let boxes: [CGRect]
        do { boxes = try detectMapped(raw, detector: detector) } catch { return .withheld }
        return obscure(raw, boxes: boxes)
    }

    /// Still photos can be up to 2048 px. Detect on a copy whose long side is at
    /// most 640, then map boxes back onto the full frame before blurring it.
    private func detectMapped(_ raw: RawFrame, detector: any OnDeviceFaceDetector) throws -> [CGRect] {
        let longSide = max(raw.width, raw.height)
        guard longSide > FaceBlurBudget.detectLongSide else { return try detector.detect(raw) }
        let scale = Double(FaceBlurBudget.detectLongSide) / Double(longSide)
        let scaledWidth = max(1, Int((Double(raw.width) * scale).rounded(.down)))
        let scaledHeight = max(1, Int((Double(raw.height) * scale).rounded(.down)))
        let scaled = RawFrame(
            width: scaledWidth,
            height: scaledHeight,
            rgba: FramePixels.downscale(raw.rgba, sourceWidth: raw.width, sourceHeight: raw.height, destWidth: scaledWidth, destHeight: scaledHeight),
            source: raw.source
        )
        let scaleX = CGFloat(raw.width) / CGFloat(scaledWidth)
        let scaleY = CGFloat(raw.height) / CGFloat(scaledHeight)
        return try detector.detect(scaled).map { box in
            CGRect(
                x: box.minX * scaleX,
                y: box.minY * scaleY,
                width: box.width * scaleX,
                height: box.height * scaleY
            )
        }
    }

    private func obscure(_ raw: RawFrame, boxes: [CGRect]) -> FrameRelease {
        guard raw.width > 0, raw.height > 0, raw.rgba.count == raw.width * raw.height * 4 else {
            return .withheld
        }
        var output = raw.rgba
        for box in boxes {
            guard let expanded = Self.expand(box, width: raw.width, height: raw.height) else { continue }
            FramePixels.averageRect(&output, width: raw.width, height: raw.height, rect: expanded)
        }
        return .shown(ReleasedFrame(width: raw.width, height: raw.height, rgba: output))
    }

    static func expand(_ box: CGRect, width: Int, height: Int) -> CGRect? {
        let boxWidth = Int(box.width.rounded(.down))
        let boxHeight = Int(box.height.rounded(.down))
        guard boxWidth > 0, boxHeight > 0 else { return nil }
        let pad = max(8, boxWidth / 4, boxHeight / 4)
        let left = max(0, Int(box.minX.rounded(.down)) - pad)
        let top = max(0, Int(box.minY.rounded(.down)) - pad)
        let right = min(width, Int(box.maxX.rounded(.up)) + pad)
        let bottom = min(height, Int(box.maxY.rounded(.up)) + pad)
        guard right > left, bottom > top else { return nil }
        return CGRect(x: left, y: top, width: right - left, height: bottom - top)
    }
}

struct VisionFaceRectangleDetector: OnDeviceFaceDetector {
    func detect(_ frame: RawFrame) throws -> [CGRect] {
        guard let image = FramePixels.image(rgba: frame.rgba, width: frame.width, height: frame.height),
              let cgImage = image.cgImage else {
            throw FacePrivacyError.unreadableFrame
        }
        let request = VNDetectFaceRectanglesRequest()
        if let revision = VNDetectFaceRectanglesRequest.supportedRevisions.max() {
            request.revision = revision
        }
        let handler = VNImageRequestHandler(cgImage: cgImage, orientation: .up, options: [:])
        try handler.perform([request])
        let pixelWidth = CGFloat(cgImage.width)
        let pixelHeight = CGFloat(cgImage.height)
        return (request.results ?? []).compactMap { observation in
            let box = observation.boundingBox
            let rectWidth = box.width * pixelWidth
            let rectHeight = box.height * pixelHeight
            guard rectWidth > 0, rectHeight > 0 else { return nil }
            return CGRect(
                x: box.origin.x * pixelWidth,
                y: (1 - box.origin.y - box.height) * pixelHeight,
                width: rectWidth,
                height: rectHeight
            )
        }
    }
}

enum FacePrivacyError: Error {
    case unreadableFrame
}

final class LiveFramePipeline: @unchecked Sendable {
    private let gate: FramePrivacyGate
    private let lock = NSLock()
    private var busy = false

    init(gate: FramePrivacyGate) {
        self.gate = gate
    }

    func submit(
        _ raw: RawFrame,
        preview: (ReleasedFrame?) -> Void,
        detectObjects: (ReleasedFrame) -> Void,
        readText: (ReleasedFrame) -> Void,
        readBarcode: (ReleasedFrame) -> Void
    ) {
        lock.lock()
        if busy {
            lock.unlock()
            preview(nil)
            return
        }
        busy = true
        lock.unlock()
        defer {
            lock.lock()
            busy = false
            lock.unlock()
        }
        var scratch = raw.rgba
        defer { scratch = [UInt8](repeating: 0, count: scratch.count) }
        let owned = RawFrame(width: raw.width, height: raw.height, rgba: scratch, source: raw.source)
        let started = ContinuousClock.now
        let release = gate.accept(owned)
        if ContinuousClock.now - started > .milliseconds(FaceBlurBudget.milliseconds) {
            preview(nil)
            return
        }
        switch release {
        case .shown(let frame):
            preview(frame)
            detectObjects(frame)
            readText(frame)
            readBarcode(frame)
        case .withheld:
            preview(nil)
        }
    }
}

enum FramePrivacyDispatch {
    static func submitOffMain(
        _ raw: RawFrame,
        pipeline: LiveFramePipeline,
        preview: @escaping @MainActor (ReleasedFrame?) -> Void,
        detectObjects: @escaping @MainActor (ReleasedFrame) -> Void = { _ in },
        readText: @escaping @MainActor (ReleasedFrame) -> Void = { _ in },
        readBarcode: @escaping @MainActor (ReleasedFrame) -> Void = { _ in }
    ) {
        let pipeline = pipeline
        let width = raw.width
        let height = raw.height
        let source = raw.source
        let rgba = raw.rgba
        Task.detached {
            var local = RawFrame(width: width, height: height, rgba: rgba, source: source)
            pipeline.submit(
                local,
                preview: { frame in Task { @MainActor in preview(frame) } },
                detectObjects: { frame in Task { @MainActor in detectObjects(frame) } },
                readText: { frame in Task { @MainActor in readText(frame) } },
                readBarcode: { frame in Task { @MainActor in readBarcode(frame) } }
            )
            local.rgba = [UInt8](repeating: 0, count: local.rgba.count)
        }
    }
}

enum FramePixels {
    static func image(from frame: ReleasedFrame) -> UIImage? {
        image(rgba: frame.rgba, width: frame.width, height: frame.height)
    }

    static func image(rgba: [UInt8], width: Int, height: Int) -> UIImage? {
        guard width > 0, height > 0, rgba.count == width * height * 4 else { return nil }
        let data = Data(rgba) as CFData
        guard let provider = CGDataProvider(data: data),
              let cgImage = CGImage(
                width: width,
                height: height,
                bitsPerComponent: 8,
                bitsPerPixel: 32,
                bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue),
                provider: provider,
                decode: nil,
                shouldInterpolate: false,
                intent: .defaultIntent
              ) else { return nil }
        return UIImage(cgImage: cgImage, scale: 1, orientation: .up)
    }

    static func rawFrame(from image: UIImage, source: FrameSource) -> RawFrame? {
        guard let buffer = uprightRGBA(image) else { return nil }
        return RawFrame(width: buffer.width, height: buffer.height, rgba: buffer.bytes, source: source)
    }

    static func downscale(_ source: [UInt8], sourceWidth: Int, sourceHeight: Int, destWidth: Int, destHeight: Int) -> [UInt8] {
        var dest = [UInt8](repeating: 0, count: destWidth * destHeight * 4)
        for y in 0..<destHeight {
            let sourceY = y * sourceHeight / destHeight
            for x in 0..<destWidth {
                let sourceX = x * sourceWidth / destWidth
                let from = (sourceY * sourceWidth + sourceX) * 4
                let to = (y * destWidth + x) * 4
                dest[to] = source[from]
                dest[to + 1] = source[from + 1]
                dest[to + 2] = source[from + 2]
                dest[to + 3] = source[from + 3]
            }
        }
        return dest
    }

    static func averageRect(_ bytes: inout [UInt8], width: Int, height: Int, rect: CGRect) {
        let left = max(0, min(width - 1, Int(rect.minX)))
        let top = max(0, min(height - 1, Int(rect.minY)))
        let right = max(left + 1, min(width, Int(rect.maxX)))
        let bottom = max(top + 1, min(height, Int(rect.maxY)))
        var sumR = 0
        var sumG = 0
        var sumB = 0
        var count = 0
        var y = top
        while y < bottom {
            var x = left
            while x < right {
                let index = (y * width + x) * 4
                sumR += Int(bytes[index])
                sumG += Int(bytes[index + 1])
                sumB += Int(bytes[index + 2])
                count += 1
                x += 1
            }
            y += 1
        }
        guard count > 0 else { return }
        let red = UInt8(sumR / count)
        let green = UInt8(sumG / count)
        let blue = UInt8(sumB / count)
        y = top
        while y < bottom {
            var x = left
            while x < right {
                let index = (y * width + x) * 4
                bytes[index] = red
                bytes[index + 1] = green
                bytes[index + 2] = blue
                bytes[index + 3] = 255
                x += 1
            }
            y += 1
        }
    }

    private static func uprightRGBA(_ image: UIImage) -> (bytes: [UInt8], width: Int, height: Int)? {
        let pixelWidth: Int
        let pixelHeight: Int
        if let cgImage = image.cgImage {
            switch image.imageOrientation {
            case .left, .leftMirrored, .right, .rightMirrored:
                pixelWidth = cgImage.height
                pixelHeight = cgImage.width
            default:
                pixelWidth = cgImage.width
                pixelHeight = cgImage.height
            }
        } else {
            pixelWidth = max(1, Int((image.size.width * image.scale).rounded()))
            pixelHeight = max(1, Int((image.size.height * image.scale).rounded()))
        }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let rendered = UIGraphicsImageRenderer(
            size: CGSize(width: pixelWidth, height: pixelHeight),
            format: format
        ).image { _ in
            image.draw(in: CGRect(x: 0, y: 0, width: pixelWidth, height: pixelHeight))
        }
        guard let cgImage = rendered.cgImage else { return nil }
        let width = cgImage.width
        let height = cgImage.height
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        let wrote = bytes.withUnsafeMutableBytes { raw -> Bool in
            guard let context = CGContext(
                data: raw.baseAddress,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
            ) else { return false }
            // The UIKit render above already applies UIImage orientation.
            // Draw that upright CGImage without a second vertical flip so row
            // order agrees with FramePixels.image and face-box coordinates.
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard wrote else { return nil }
        return (bytes, width, height)
    }
}
