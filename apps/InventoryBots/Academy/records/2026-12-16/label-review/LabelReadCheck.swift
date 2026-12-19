import Foundation
import CoreGraphics
import CoreText

/// Draw fictional packaging only in memory and pass through the actual Apple reader.
@main struct LabelReadCheck {
    static func main() throws {
        let samples = [
            ("Cranberrry Soda", "NORTH VALE Dry Cranberry Soda"),
            ("Vanila Coffee", "NORTH VALE Dry Vanilla Coffee"),
            ("Lime Water", "NORTH VALE Dry Lime Water")
        ]
        var hits = 0
        for (flavor, expected) in samples {
            guard let canvas = CGContext(data: nil, width: 1280, height: 720, bitsPerComponent: 8,
                    bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { exit(2) }
            canvas.setFillColor(CGColor(gray: 1, alpha: 1))
            canvas.fill(CGRect(x: 0, y: 0, width: 1280, height: 720))
            canvas.setFillColor(CGColor(gray: 0, alpha: 1))
            for (word, size, y) in [("NORTH VALE", 72, 565), ("Dry", 86, 410), (flavor, 108, 230), ("330 mL", 56, 80)] {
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
            print("Front", flavor, "reader", result.readingOrder, "suggested", name)
            if name == expected && draft?.size == "330 mL" { hits += 1 }
        }
        print("Expected first name and printed measurement", hits, "of", samples.count)
        if hits != samples.count { exit(1) }
    }
}
