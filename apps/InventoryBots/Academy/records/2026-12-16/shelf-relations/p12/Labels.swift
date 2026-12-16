import Foundation

@main struct Labels {
    static func main() async throws {
        _ = try await Device.identity()
        while let question = readLine() {
            let text = try Gate.normalize(question)
            let count = try Gate.index(text).count
            let data = try await Device.read(text, count:count)
            print(String(decoding:data,as:UTF8.self))
            var stage = Gate.Stage.input
            switch Gate.evaluate(question, path:.both, json:data, stage:&stage) {
            case .number(let result):
                print(stage.rawValue, result.answer, result.unit)
            case .clarify(_,let reason):
                print(stage.rawValue, reason)
            }
            let wrong = try JSONEncoder().encode(["physical","q0:containerCount","q1:packSize"])
            guard case .clarify = Gate.evaluate(question,path:.both,json:wrong) else {
                fatalError("Accepted a generic package label for an empty package")
            }
            print("Generic containerCount proposal refused")
        }
    }
}
