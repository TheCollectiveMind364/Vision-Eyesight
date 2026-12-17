import Foundation
import CoreGraphics
import CoreText

/// Printed label fixtures, not photographs. The producer is larger than the product type.
/// The bottom of each image is also the bottom of the package.
@main struct LabelReadCheck {
    static func main() throws {
        let tests = [
            ("WILLOW RIDGE", "Hard", "BIDGE BREWING COMPANY", "Plum Soda"),
            ("SILVER LAKE", "Fresh", "PACKED BY SILVER LAKE", "Pear Juice"),
            ("RIDGE FARM", "Organic", "VALE ROASTING CO.", "Ground Coffee")
        ]
        var measured = 0, exact = 0, leaks = 0, partial = 0
        for (brand, modifier, maker, flavor) in tests {
            for missing in [true, false] {
                guard let canvas = CGContext(data: nil, width: 1280, height: 900, bitsPerComponent: 8,
                        bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { exit(2) }
                canvas.setFillColor(CGColor(gray: 1, alpha: 1))
                canvas.fill(CGRect(x: 0, y: 0, width: 1280, height: 900))
                canvas.setFillColor(CGColor(gray: 0, alpha: 1))
                for (word, size, y) in [(brand, 86, 735), (modifier, 94, 565), (maker, 72, 390),
                                       (missing ? "" : flavor, 64, 235), ("350 g", 55, 70)] where !word.isEmpty {
                    let attrs = [NSAttributedString.Key(kCTFontAttributeName as String):
                        CTFontCreateWithName("Helvetica-Bold" as CFString, CGFloat(size), nil)]
                    let line = CTLineCreateWithAttributedString(NSAttributedString(string: word, attributes: attrs))
                    let width = CTLineGetTypographicBounds(line, nil, nil, nil)
                    canvas.textPosition = CGPoint(x: (1280 - width) / 2, y: Double(y))
                    CTLineDraw(line, canvas)
                }
                guard let image = canvas.makeImage(), let frame = ProductCameraFrame(image) else { exit(2) }
                let result = try frame.read(question: .describe) { true }
                let draft = FrontDraft(result, code: "0200000000011", source: UUID(), now: 1)
                let name = draft?.choices.first ?? "(none)"
                if draft?.size == "350 g" { measured += 1 }
                if draft?.choices.contains(where: { $0.contains(maker) }) == true { leaks += 1 }
                if missing && draft?.incomplete == true && name == brand { partial += 1 }
                if !missing && draft?.incomplete == false && name == [brand,modifier,flavor].joined(separator: " ") { exact += 1 }
                print("LabelRead", missing ? "partial" : "full", result.readingOrder, "=>", name)
            }
        }
        print("LabelTotals full", exact, "of 3, partial", partial, "of 3, sizes", measured, "of 6, maker lines in choices", leaks)
        if exact != 3 || partial != 3 || measured != 6 || leaks != 0 { exit(1) }
    }
}
