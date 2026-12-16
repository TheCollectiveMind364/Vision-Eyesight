import Foundation
@main struct Labels {
    static func main() async throws {
        _ = try await Device.identity()
        while let question = readLine() {
            let s = try Gate.normalize(question)
            let spans = try Gate.index(s)
            let src = try Device.markedSource(s,count:spans.count)
            print(src)
            if spans.isEmpty { print("no indexed quantities"); continue }
            let data = try await Device.read(s,count:spans.count)
            print(String(decoding:data,as:UTF8.self))
        }
    }
}
