import Foundation
import CryptoKit

/// Compile only with InventorySolver and InventoryMath. No curriculum or key linked.
@main struct Predict {
    struct Question: Decodable {
        let id: String
        let industry: String
        let question: String
    }
    struct Prediction: Encodable {
        let id: String
        let status: String
        let unit: String?
        let answer: String?
        let explanation: String?
    }
    enum InputError: Error { case usage, invalidQuestions }

    static func main() throws {
        guard CommandLine.arguments.count == 3 else { throw InputError.usage }
        let input = URL(fileURLWithPath: CommandLine.arguments[1])
        let output = URL(fileURLWithPath: CommandLine.arguments[2])
        let bytes = try Data(contentsOf: input)
        guard bytes.count <= 1_000_000, let text = String(data: bytes, encoding: .utf8) else {
            throw InputError.invalidQuestions
        }
        var ids = Set<String>()
        var results = Data()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        for line in text.split(whereSeparator: \.isNewline) {
            let data = Data(line.utf8)
            guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  Set(object.keys) == ["id", "industry", "question"] else { throw InputError.invalidQuestions }
            let item = try JSONDecoder().decode(Question.self, from: data)
            guard !item.id.isEmpty, !item.question.isEmpty, ids.insert(item.id).inserted else {
                throw InputError.invalidQuestions
            }
            let decision = InventorySolver.solve(item.question)
            let status: String
            switch decision {
            case .computed: status = "computed"
            case .clarify: status = "clarify"
            case .unsupported: status = "unsupported"
            }
            results.append(try encoder.encode(Prediction(id: item.id, status: status,
                unit: decision.unit, answer: decision.response, explanation: decision.explanation)))
            results.append(10)
        }
        guard !ids.isEmpty else { throw InputError.invalidQuestions }
        try results.write(to: output, options: .withoutOverwriting)
        print("Questions", ids.count, SHA256.hash(data: bytes))
        print("Predictions", SHA256.hash(data: results))
    }
}
