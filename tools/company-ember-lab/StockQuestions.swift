import Foundation

// Fictional fixture supplied by the lab host. No record is parsed from chat.
struct StockFixture {
    let company, location, product: UUID
    let units, revision: Int
    let updated: Date
}

enum StockQuestion {
    case visible, recorded, compare

    static func parse(_ text: String) -> Self? {
        guard text.utf8.count <= 160,
              text.utf8.allSatisfy({ (32...126).contains($0) || $0 >= 128 }) else { return nil }
        var words = text.lowercased().replacingOccurrences(of:"’",with:"'")
            .trimmingCharacters(in:.whitespaces)
        // Accept an older forwarded greeting without assuming the caller’s identity.
        if words.hasPrefix("ember, ") { words.removeFirst(7) }
        if words.last == "?" { words.removeLast() }
        switch words {
        case "how many can you see", "how many units can you see", "what's visible",
             "how many are visible", "what do you see on the shelf": return .visible
        case "what's on record", "how many are on record", "what does the system say",
             "what's the recorded count", "how many units are recorded": return .recorded
        case "compare the two", "compare this view with the record",
             "how does that compare to the system", "does that match the record": return .compare
        default: return nil
        }
    }
}

enum StockAnswer: Equatable {
    case denied, chooseSource, missingRecord, needView, unclearProduct
    case visible(Int)
    case recorded(Int,revision:Int)
    case comparison(visible:Int, recorded:Int, revision:Int)

    var spoken: String {
        func record(_ count: Int, _ revision: Int) -> String {
            "The record for this location shows \(count) \(count == 1 ? "unit" : "units") at revision \(revision)."
        }
        func seen(_ count: Int) -> String {
            "I see \(count) \(count == 1 ? "unit" : "units") in this view."
        }
        switch self {
        case .denied: return "I can't access that request."
        case .chooseSource: return "Do you mean what I can see or what's on record? I can also compare the two."
        case .missingRecord: return "I need a verified stock record for this product and location."
        case .needView: return "Please show me the product again so I can verify the current view."
        case .unclearProduct: return "The selected product doesn't match this view. Please check the selection."
        case .visible(let n): return seen(n)
        case .recorded(let n, let version): return record(n,version)
        case .comparison(let n, let total, let version):
            return seen(n) + " " + record(total,version) +
                " A shelf view can't verify the whole location. Check other storage areas before making changes."
        }
    }
}
