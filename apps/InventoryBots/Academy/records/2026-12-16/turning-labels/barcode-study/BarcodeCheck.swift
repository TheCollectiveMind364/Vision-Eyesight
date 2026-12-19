import Foundation
import CoreGraphics

// Synthetic UPC-A symbols represented as EAN-13 starting with zero.
// Keep the scale in camera pixels, using white space around the 95 modules.
@main struct BarcodeCheck {
    static let left = ["0001101", "0011001", "0010011", "0111101", "0100011",
                       "0110001", "0101111", "0111011", "0110111", "0001011"]

    static func render(_ code: String, span: Int, blur: Int) -> CGImage {
        precondition(code.count == 13 && code.first == "0")
        let digits = code.dropFirst().map { left[$0.wholeNumberValue!] }
        let right = String(digits.suffix(6).joined().map { $0 == "0" ? Character("1") : Character("0") })
        let bits = Array("101" + digits.prefix(6).joined() + "01010" + right + "101")
        precondition(bits.count == 95)
        let width = 1280, height = 720
        var pixels = [UInt8](repeating: 255, count: width * height)
        let x0 = (width - span) / 2, y0 = (height - span * 2 / 3) / 2
        for x in (x0 - blur)..<(x0 + span + blur) {
            var white = 0
            for offset in -blur...blur {
                let position = x + offset - x0
                if position < 0 || position >= span || bits[position * 95 / span] == "0" { white += 1 }
            }
            let tone = UInt8(255 * white / (blur * 2 + 1))
            for y in y0..<(height - y0) { pixels[y * width + x] = tone }
        }
        return CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 8,
                       bytesPerRow: width, space: CGColorSpaceCreateDeviceGray(),
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.none.rawValue),
                       provider: CGDataProvider(data: Data(pixels) as CFData)!,
                       decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
    }

    static func main() throws {
        let codes = ["0200000000011", "0200000000028", "0200000000035", "0200000000042"]
        var wrong = 0, checks = 0, controls = 0
        for width in [76, 95, 143, 190, 285, 380, 570] {
            for radius in [0, 2] {
                var hits = 0
                for code in codes {
                    precondition(ProductObservation(lines: [], barcodes: [code], categories: []).codes == [code])
                    let frame = ProductCameraFrame(render(code, span: width, blur: radius))!
                    let read = try frame.read(question: .code) { true }
                    guard !read.barcodeUnavailable else { exit(2) }
                    checks += 1
                    if read.codes == [code] && !read.unverifiedCode { hits += 1 }
                    else if !read.codes.isEmpty { wrong += 1 }
                }
                if width == 570 && radius == 0 { controls = hits }
                print("BarScan", width, radius, hits, "of", codes.count)
            }
        }
        print("BarTotals", checks, "wrong valid codes", wrong, "large controls", controls)
        if wrong != 0 || controls != codes.count { exit(1) }
    }
}
