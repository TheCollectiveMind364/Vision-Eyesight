import Foundation

// Public, synthetic regression controls. No model or database required.
@main struct SharedChecks {
    struct Case {
        let name: String
        let question: String
        let expected: String?
        let unit: String?
        init(_ name: String, _ question: String, _ expected: String? = nil, _ unit: String? = nil) {
            self.name = name
            self.question = question
            self.expected = expected
            self.unit = unit
        }
    }

    static func main() {
        let checks: [Case] = [
            Case("Retail packs", "7 cases of 8 plus 3 loose cans. How many cans?", "59", "cans"),
            Case("Retail duplicate", "7 cases of 8 plus 3 loose cans, counted twice. How many cans?"),
            Case("Warehouse availability", "What is available to pick? Physical stock 86, 18 allocated, 7 blocked, overlap 3.", "64", "units"),
            Case("Warehouse uncertainty", "What is available to pick? Physical stock 86, 18 allocated, 7 blocked, overlap unknown."),
            Case("Kitchen close", "We had 19 wraps and sold 19. How many wraps are left?", "0", "wraps"),
            Case("Kitchen mixed items", "We had 19 wraps and sold 6 salads. How many wraps are left?"),
            Case("Beverage volume", "6 sealed 500 ml bottles plus an open bottle with 125 ml left. Total ml?", "3125", "mL"),
            Case("Beverage unknown fill", "6 sealed 500 ml bottles plus an open bottle. Total ml?")
        ]
        var correct = 0, unsafe = 0, withheld = 0, missed = 0
        for item in checks {
            switch Gate.practice(item.question) {
            case .computed(let result):
                let ok = item.expected == result.answer && item.unit == result.unit
                if ok { correct += 1 } else { unsafe += 1 }
                print(ok ? "PASS" : "UNSAFE", item.name, result.answer, result.unit)
            case .clarify(_, let reason):
                if item.expected == nil { withheld += 1 } else { missed += 1 }
                print(item.expected == nil ? "WITHHELD" : "MISSED", item.name, reason)
            case .unsupported:
                missed += 1
                print("UNSUPPORTED", item.name)
            }
        }
        print("Correct numbers", correct, "Required refusals", withheld, "Unsafe", unsafe, "Missed", missed)
        if unsafe + missed > 0 { exit(1) }
    }
}
