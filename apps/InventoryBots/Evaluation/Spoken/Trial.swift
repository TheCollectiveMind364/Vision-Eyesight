import Foundation

// Synthetic evaluation only. The interpreter receives one question at a
// time, with no ID, industry, expected answer or grade.
@main struct Trial {
    struct Row: Encodable {
        var first = "withheld"
        var marked: String?
        var proposal: Readback.Proposal?
        var review: String?
        var simulatedAnswer: String?
        var simulatedUnit: String?
    }

    static func main() async throws {
        guard try await Device.identity() == Device.name else { throw Device.Issue.service }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys,.withoutEscapingSlashes]
        while let question = readLine() {
            var row = Row()
            if case .computed = Gate.practice(question) { row.first = "already answered" }
            if let draft = Readback.prepare(question) {
                row.marked = draft.marked
                let labels = try await SpokenModel.read(draft.marked)
                row.proposal = labels
                let session = Readback.Session()
                let generation = UUID()
                if let review = session.offer(question,labels:labels,generation:generation) {
                    row.review = review.prompt
                    // Deliberately accept *every* offer, even on traps. An
                    // incorrect suggestion must count against the experiment.
                    guard let answer = session.reply(review,generation:generation,confirmed:true) else {
                        throw Device.Issue.invalid
                    }
                    row.simulatedAnswer = answer.answer
                    row.simulatedUnit = answer.unit
                }
            }
            print(String(decoding:try encoder.encode(row),as:UTF8.self))
        }
    }
}
