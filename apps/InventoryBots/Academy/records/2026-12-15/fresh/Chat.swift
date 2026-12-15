import Foundation
@main struct ChatProbe {
    static func main() throws {
        var chat = Gate.PracticeConversation()
        while let line = readLine() {
            if line.isEmpty { chat.reset(); continue }
            let result: [String:String]
            switch chat.answer(line,bot:"Counter") {
            case .computed(let r):
                result = ["status":"computed","answer":r.answer,"unit":r.unit,"explanation":r.equation]
            case .clarify(_,let reason):
                result = ["status":"clarify","explanation":reason]
            case .unsupported:
                result = ["status":"unsupported","explanation":"No interpretation"]
            }
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            print(String(decoding:try encoder.encode(result),as:UTF8.self))
        }
    }
}
