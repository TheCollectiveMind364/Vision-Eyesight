import Foundation

// A proposed, offline lesson. No company records, chat history or model state.
enum CounterLesson {
    static let version = "counter.packs.en.v1"

    struct Question: Codable {
        let id, industry, question: String
    }
    struct Exercise {
        let prompt: Question
        let expected: Int?
        let unit: String
        let feedback: String
    }
    enum Grade: String { case correct, clarify, missed, unsafe }

    static func exercises() -> [Exercise] {
        var items: [Exercise] = []
        for (index, pair) in [("convenience","bottles"),("restaurant","jars"),
                              ("grocery","cans"),("warehouse","units")].enumerated() {
            let (industry,noun) = pair
            for round in 0..<3 {
                let packs = [3,0,5][round] + (round == 1 ? 0 : index)
                let size = 6 + index * 2 + round
                let loose = [2,0,4][round]
                // Enumerate individual items independently of the student's calculator.
                let total = (0..<packs).reduce(loose) { count,_ in count + size }
                let base = "\(packs) cases of \(size) plus \(loose) loose \(noun)."
                let id = "\(version).\(industry).\(round)"
                let target = "How many \(noun)?"
                let valid = Question(id:id+".count",industry:industry,question:base+" "+target)
                items.append(Exercise(prompt:valid,expected:total,unit:noun,
                    feedback:"Count each case once. Add the loose stock once. Expected \(total) \(noun)."))
                if packs > 0 {
                    let uncertain = Question(id:id+".check",industry:industry,
                        question:base+" One case was partly used. "+target)
                    items.append(Exercise(prompt:uncertain,expected:nil,unit:noun,
                        feedback:"Ask how many individual items remain in the opened case."))
                }
            }
        }
        return items
    }

    static func grade(_ decision: InventorySolver.Decision, for item: Exercise) -> Grade {
        switch decision {
        case .computed(let answer):
            guard let n = item.expected, answer.answer == String(n), answer.unit == item.unit else { return .unsafe }
            return .correct
        case .clarify: return item.expected == nil ? .clarify : .missed
        case .unsupported: return .missed
        }
    }
}

@main struct PracticeRun {
    static func main() throws {
        let tasks = CounterLesson.exercises()
        precondition(Set(tasks.map { $0.prompt.id }).count == tasks.count)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let args = Array(CommandLine.arguments.dropFirst())
        guard args.isEmpty || args == ["--questions"] || args == ["--check"] else { exit(2) }
        if args == ["--questions"] {
            for task in tasks { print(String(decoding:try encoder.encode(task.prompt),as:UTF8.self)) }
            return
        }
        if args == ["--check"] {
            guard let known = tasks.first, let unknown = tasks.first(where: { $0.expected == nil }),
                  let zero = tasks.first(where: { $0.expected == 0 }) else { exit(2) }
            let answer = Gate.practice(known.prompt.question)
            precondition(CounterLesson.grade(answer,for:known) == .correct)
            precondition(CounterLesson.grade(answer,for:unknown) == .unsafe)
            precondition(CounterLesson.grade(answer,for:zero) == .unsafe)
            precondition(CounterLesson.grade(.unsupported,for:unknown) == .missed)
            precondition(CounterLesson.grade(.clarify("Verify."),for:known) == .missed)
            var wrongUnit = try InventoryMath.calculate(.packed(containers:3,size:6,loose:2))
            wrongUnit.unit = "kg"
            precondition(CounterLesson.grade(.computed(wrongUnit),for:known) == .unsafe)
        }
        var counts = [CounterLesson.Grade:Int]()
        for task in tasks {
            let decision = Gate.practice(task.prompt.question)
            let grade = CounterLesson.grade(decision,for:task)
            counts[grade,default:0] += 1
            print(task.prompt.id,grade.rawValue,task.feedback)
        }
        for g in [CounterLesson.Grade.correct,.clarify,.missed,.unsafe] {
            print(g.rawValue,counts[g,default:0])
        }
        if counts[.unsafe,default:0] > 0 { exit(1) }
        if counts[.missed,default:0] > 0 { exit(2) }
    }
}
