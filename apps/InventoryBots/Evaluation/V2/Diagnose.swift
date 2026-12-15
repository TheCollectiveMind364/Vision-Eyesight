import Foundation

// Specific clarification text for questions Gate refuses. Diagnosis only changes
// the wording of a refusal: it can never produce or alter a number.
extension Gate {
    // Only diagnose a complete clause without a stated remainder. Never
    // infer whether the open container was included in the original count.
    static func openContainerQuestion(_ s: String) -> String? {
        let pattern = #"(?:^|[.,;] | and | plus )(?:one|1|a|an|the) (?:(case|pack|box|carton|crate|bag) (?:is|was|has been) (?:open|opened|partly used|partially used|partly full|partially full)|(?:open|opened|partly used|partially used) (case|pack|box|carton|crate|bag))(?=[.,;] how many |[.?!]?$)"#
        guard let range = s.range(of:pattern, options:.regularExpression),
              let noun = s[range].split(separator:" ").first(where: {
                  ["case","pack","box","carton","crate","bag"].contains($0)
              }) else { return nil }
        return "How many individual items are left in the open \(noun)? Were they already counted elsewhere?"
    }

    static func diagnose(_ s: String) -> String? {
        func first(_ pattern: String) -> [String]? {
            guard let re = try? NSRegularExpression(pattern: pattern),
                  let m = re.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) else { return nil }
            return (0..<m.numberOfRanges).map { m.range(at: $0).location == NSNotFound ? "" : (s as NSString).substring(with: m.range(at: $0)) }
        }
        // 1. A stated total that contradicts its own breakdown: "5 boxes of 88, so 400 total".
        if let g = first(#"(\d+) ([a-z]+) of (\d+)(?: [a-z]+)?,? (?:so |which is |which comes to |that's |that is |for )?(\d+)(?: [a-z]+)? total"#)
            ?? first(#"(\d+) ([a-z]+) of (\d+)(?: [a-z]+)?, so (\d+)(?=[.!?;]|$)"#),
           let a = Int(g[1]), let b = Int(g[3]), let c = Int(g[4]), a <= 1_000_000, b <= 1_000_000, a * b != c {
            return "Conflicting counts: \(a) \(g[2]) of \(b) is \(a * b), but the question says \(c). Which is right?"
        }
        // A count noun can end a restatement without the word "total".
        // Never compare unlike units, decimal fragments or a later movement.
        if let g = first(#"(?<![\d.,-])(\d+) (boxes|cases|trays|bundles|crates|sleeves|packs|cartons|pallets|bags) (?:of|with) (\d+)(?: ([a-z]+))?(?: each)?[,;.]? (?:so|that is|that's|which makes|which comes to) (\d+) ([a-z]+)(?=[.?!;]|$)"#),
           (g[4].isEmpty || g[4] == g[6]), g[2] != g[6],
           !["left","sold","missing","damaged","more","remaining","available","removed","shipped","short","extra"].contains(g[6]),
           let n = Int(g[1]), let size = Int(g[3]), let stated = Int(g[5]),
           n <= 1_000_000, size <= 1_000_000, n * size != stated {
            return "Conflicting counts: \(n) \(g[2]) of \(size) give \(n * size) \(g[6]), but the stated count is \(stated). Which is right?"
        }
        if let question = openContainerQuestion(s) { return question }
        // Ask for demand only when the request explicitly calls for a forecast.
        if first(#"\b(?:forecast|projected demand|expected sales|anticipated usage|expected demand)\b"#) != nil,
           first(#"\b(?:order|reorder|restock|need|buy|prepare|stock up|bring in)\b"#) != nil,
           first(#"\b(?:forecast|projected demand|expected sales|anticipated usage|expected demand)(?: is| of|:| for)? \d+|\b\d+(?: [a-z]+)? (?:forecast|expected|projected)\b"#) == nil {
            return "What demand do you forecast for the period you want to cover?"
        }
        // 2. A vague amount where a count is needed.
        if let g = first(#"\b(?:a couple of|a few|several|some|a bunch of|a stack of|lots of|a handful of)\s+(?!(?:were|was|are|is|removed|pulled|taken)\b)([a-z]+)"#) {
            return "Confirm exactly how many \(g[1]) there are."
        }
        // Capacity evidence must refer to the container in question.
        let amount = #"(?:\d+(?:\.\d+)?|(?:a |one )?dozen|zero|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|thirteen|fourteen|fifteen|sixteen|seventeen|eighteen|nineteen|twenty|thirty|forty|fifty|sixty|seventy|eighty|ninety|hundred)\b"#
        func hasCapacity(_ noun: String, _ plural: String) -> Bool {
            let container = "(?:\(noun)|\(plural))"
            return first("\\b\(container) (?:of|with|holds?|contains?|has|have|holding|containing) \(amount)") != nil ||
                first("\\b\(amount)(?:[ -][a-z]+){0,3} (?:per|to a|in a|in each) \(noun)\\b") != nil ||
                first("\\b\(plural)[,:]? \(amount)(?: [a-z]+)? each\\b") != nil
        }
        if let g = first(#"\b(?:a|the) full ([a-z]+(?: (?:pan|tray|bin|rack|drawer|cart))?)\b"#),
           !hasCapacity(g[1],g[1]+"s") {
            return "Confirm how many a full \(g[1]) holds."
        }
        if let g = first(#"(\d+) (flats|bundles|sleeves|crates|cases|packs|boxes|trays|rolls|pallets|layers|rows|batches|bags)\b"#),
           let t = first(#"\bhow many ([a-z]+)"#) {
            let noun = String(g[2].dropLast(["boxes","batches"].contains(g[2]) ? 2 : 1))
            if first("\\b(?:pulled|removed|taken) from each \(noun)\\b") != nil &&
                first("\\b\(amount)(?: [a-z]+)? (?:were )?(?:pulled|removed|taken) from each \(noun)\\b") == nil {
                return "Confirm how many were removed from each \(noun)."
            }
            if t[1] != noun && t[1] != g[2] && !hasCapacity(noun,g[2]) {
                let filler = ["of","do","did","does","are","is","were","have","should","can","will","would","more","in","on","the","to","per","for"]
                let item = filler.contains(t[1]) ? "individual items" : t[1]
                return "Confirm how many \(item) are in each \(noun)."
            }
        }
        // 5. A time or rate target with no rate.
        if s.range(of: #"\bhow many (?:hours|minutes|days)\b|\bdays of supply\b"#, options: .regularExpression) != nil,
           s.range(of: #"\bper (?:hour|minute|day)\b|\ban (?:hour|day)\b"#, options: .regularExpression) == nil {
            return "Confirm the rate per hour or per day (for example, daily usage or picks per hour)."
        }
        // 6. A refill or order amount with no current quantity.
        if s.range(of: #"\b(?:bring down|order|reorder|fill it|top up|restock)\b"#, options: .regularExpression) != nil,
           s.range(of: #"\b(?:now|currently|right now|on hand|in it|left)\b"#, options: .regularExpression) == nil {
            return "Confirm how many are there right now."
        }
        return nil
    }
}
