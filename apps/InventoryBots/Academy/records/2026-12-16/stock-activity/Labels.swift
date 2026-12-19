import Foundation
@main struct Labels {
    static func main() async throws {
        _ = try await Device.identity()
        while let q = readLine() {
            let text = try Gate.normalize(q)
            let data = try await Device.read(text,count: Gate.index(text).count)
            var stage = Gate.Stage.input
            let result = Gate.evaluate(q,path:.both,json:data,stage:&stage)
            let value:String
            if case .number(let r) = result { value = r.answer + " " + r.unit } else { value = "-" }
            print(String(decoding:data,as:UTF8.self),stage.rawValue,value,separator:"\t")
        }
    }
}
