import Foundation

// Read only released synthetic questions. No keys, text, IDs or proposals
// leave this process, and no local model is called.
@main struct Reach {
    struct Question: Decodable { let id, question: String }
    enum Problem: Error { case invalid }
    static func main() throws {
        var ids = Set<String>(), seen = Set<String>()
        var counts = [0,0,0]
        while let line = readLine() {
            let q = try JSONDecoder().decode(Question.self,from:Data(line.utf8))
            guard !q.question.isEmpty, !q.id.isEmpty, ids.insert(q.id).inserted,
                  seen.insert(q.question).inserted else { throw Problem.invalid }
            if case .computed = Gate.practice(q.question) {
                guard Readback.prepare(q.question) == nil else { throw Problem.invalid }
                counts[0] += 1
            } else if Readback.prepare(q.question) != nil { counts[1] += 1 }
            else { counts[2] += 1 }
        }
        guard ids.count == Int(CommandLine.arguments[1]) else { throw Problem.invalid }
        print("Total \(ids.count) | existing numbers \(counts[0]) | eligible follow-ups \(counts[1]) | still withheld \(counts[2])")
    }
}
