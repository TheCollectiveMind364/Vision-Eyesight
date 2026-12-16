// Generate a synthetic label entirely in RAM. No real products or camera frames.
import Foundation
import CoreGraphics
import CoreText

@main struct ReaderCheck {
    static func main() throws {
        let canvas = CGContext(data: nil, width: 1280, height: 720, bitsPerComponent: 8,
            bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        canvas.setFillColor(CGColor(gray: 1,alpha: 1))
        canvas.fill(CGRect(x: 0, y: 0, width: 1280, height: 720))
        let blank = canvas.makeImage()!
        precondition(!CheckedProductFrame.permitsForTest(blank,faceCount: nil))
        precondition(!CheckedProductFrame.permitsForTest(blank,faceCount: 1))
        precondition(CheckedProductFrame.permitsForTest(blank,faceCount: 0))
        print("Face gate decisions passed")
        canvas.setFillColor(CGColor(gray: 0,alpha: 1))
        for (word, x, y) in [("ORBIT OATS",295,530),("750 mL",410,355)] {
            let attrs = [NSAttributedString.Key(kCTFontAttributeName as String): CTFontCreateWithName("Helvetica-Bold" as CFString,102,nil)]
            let line = CTLineCreateWithAttributedString(NSAttributedString(string: word,attributes: attrs))
            canvas.textPosition = CGPoint(x:x,y:y)
            CTLineDraw(line,canvas)
        }
        // EAN-13 with leading zero and a private in-store prefix. Right bars
        // are the complement of the left encoding. No files or external lookup.
        let code = "0200000000011"
        let left = ["0001101","0011001","0010011","0111101","0100011",
                    "0110001","0101111","0111011","0110111","0001011"]
        let bits = code.dropFirst().map { left[Int(String($0))!] }
        let right = String(bits.suffix(6).joined().map { $0 == "0" ? "1" : "0" })
        let stripes = "101" + bits.prefix(6).joined() + "01010" + right + "101"
        for (i,bit) in stripes.enumerated() where bit == "1" {
            canvas.fill(CGRect(x: 260+i*8, y: 60, width: 8, height: 225))
        }
        guard let image = canvas.makeImage() else { fatalError("render") }
        do {
            let frame = try CheckedProductFrame.check(image)
            do {
                _ = try frame.read { false }
                fatalError("cancelled read")
            } catch is CancellationError {}
            let result = try frame.read { true }
            print("Name", result.answer(.label).uppercased().contains("ORBIT"))
            print("Size", result.answer(.size).contains("750"))
            print("Code", result.codes == [code])
            guard result.answer(.label).uppercased().contains("ORBIT"),
                  result.answer(.size).contains("750"), result.codes == [code] else { exit(1) }
            print("Synthetic label passed through privacy, recognition and Counter")
        } catch {
            print("Vision unavailable or incomplete",String(describing:error))
            exit(2)
        }
    }
}
