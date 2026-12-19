import Foundation

// This process receives only question text, never the teaching key.
@main struct Student {
    struct Response: Encodable {
        let status: String
        let answer: String?
        let unit: String?
        let explanation: String
    }

    static func main() throws {
        while let question = readLine() {
            let result: Response
            switch Gate.practice(question) {
            case .computed(let r):
                result = Response(status:"computed",answer:r.answer,unit:r.unit,explanation:r.equation)
            case .clarify(_,let reason):
                result = Response(status:"clarify",answer:nil,unit:nil,explanation:reason)
            case .unsupported:
                result = Response(status:"unsupported",answer:nil,unit:nil,explanation:"No interpretation")
            }
            print(String(decoding:try JSONEncoder().encode(result),as:UTF8.self))
        }
    }
}
