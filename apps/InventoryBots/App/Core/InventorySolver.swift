import Foundation

/// Only the current question crosses this boundary. No scenario ID, expected
/// answer, guide example, transcript or customer data is supplied to the parser.
enum InventorySolver {
    enum Decision: Equatable {
        case computed(InventoryMath.Result)
        case clarify(String)
        case unsupported

        var response: String? {
            switch self {
            case .computed(let result): String(result.value)
            case .clarify: "UNKNOWN"
            case .unsupported: nil
            }
        }
        var explanation: String? {
            switch self {
            case .computed(let result): result.equation
            case .clarify(let reason): "UNKNOWN · " + reason
            case .unsupported: nil
            }
        }
    }

    static func solve(_ question: String) -> Decision {
        guard question.count <= 500 else { return .unsupported }
        let text = question.lowercased()
        guard text.contains(where: \.isNumber) else { return .unsupported }
        let facts = Facts(text)
        do {
            guard let operation = try facts.operation() else { return .unsupported }
            try facts.validate()
            return .computed(try InventoryMath.calculate(operation))
        } catch InventoryMath.Problem.missing(let field) {
            return .clarify("Confirm " + field + ".")
        } catch InventoryMath.Problem.invalid(let message) {
            return .clarify(message)
        } catch { return .clarify("Check units and quantities.") }
    }

    private final class Facts {
        typealias Problem = InventoryMath.Problem
        let text: String
        var used = Set<Int>()
        let numbers: [NSTextCheckingResult]
        private let weight = #"(kg|kilograms?|grams?|g)\b"#

        init(_ input: String) {
            let digits = ["zero","one","two","three","four","five","six","seven","eight","nine","ten","eleven","twelve"]
            var normalized = input.replacingOccurrences(of: "vendor-owned", with: "vendor owned")
                .replacingOccurrences(of: "store-owned", with: "store owned")
            for (index, word) in digits.enumerated() {
                normalized = normalized.replacingOccurrences(of: "\\b" + word + "\\b", with: String(index), options: .regularExpression)
            }
            // Convert common spoken pack descriptions before binding quantities.
            normalized = normalized.replacingOccurrences(
                of: #"(\d+) (\d+)[ -]packs?\b"#, with: "$1 packs of $2", options: .regularExpression)
                .replacingOccurrences(of: #"\bindividual (bottles?|cans?|units?)\b"#,
                                      with: "loose $1", options: .regularExpression)
            text = normalized
            numbers = Self.matches(#"[0-9]+"#, in: normalized)
        }

        static func matches(_ pattern: String, in text: String) -> [NSTextCheckingResult] {
            guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
            return regex.matches(in: text, range: NSRange(text.startIndex..., in: text))
        }

        func has(_ pattern: String) -> Bool { text.range(of: pattern, options: .regularExpression) != nil }

        func capture(_ pattern: String, _ field: String) throws -> NSTextCheckingResult {
            let matches = Self.matches("\\b(?:" + pattern + ")\\b", in: text)
            guard let match = matches.first else { throw Problem.missing(field) }
            guard matches.count == 1 else { throw Problem.invalid("Multiple values for " + field + ".") }
            return match
        }

        func number(_ match: NSTextCheckingResult) throws -> Int {
            let range = match.range(at: 1)
            guard range.location != NSNotFound, let value = Int((text as NSString).substring(with: range)),
                  value <= 1_000_000, used.insert(range.location).inserted else {
                throw Problem.invalid("Check repeated or oversized quantities.")
            }
            return value
        }

        func count(_ pattern: String, _ field: String) throws -> Int {
            try number(capture(pattern, field))
        }

        func mass(_ pattern: String, _ field: String, grams: Bool) throws -> Int {
            let match = try capture(pattern.replacingOccurrences(of: "@", with: weight), field)
            let amount = try number(match)
            let unit = (text as NSString).substring(with: match.range(at: 2))
            if unit.hasPrefix("k") { return grams ? amount * 1000 : amount }
            if grams { return amount }
            guard amount.isMultiple(of: 1000) else { throw Problem.invalid("Ask for a whole result in grams.") }
            return amount / 1000
        }

        func validate() throws {
            guard !has(#"[-−]\s*\d|\d[.,/]\d|\d\s*%|\b(?:half|dozen|approximately|about|maybe|roughly|unknown|unconfirmed|estimated|estimate|minus|negative|not|excluding|lbs?|pounds?|liters?)\b"#),
                  numbers.allSatisfy({ used.contains($0.range.location) }) else {
                throw Problem.invalid("Verify every quantity and unit before calculating.")
            }
        }

        func operation() throws -> InventoryMath.Operation? {
            let grams = has(#"\b(?:in|total|raw) (?:grams?|g)\b"#)
            if has(#"\bpallets?\b"#) {
                let none = has("no extras")
                return try .pallet(pallets: count(#"(\d+) (?:full )?pallets?"#, "full pallets"),
                    cartons: count(#"(\d+) cartons per pallet"#, "cartons per pallet"),
                    extra: none ? 0 : count(#"(\d+) (?:extra |sealed )cartons"#, "extra cartons"),
                    size: count(#"(?:each carton contains )?(\d+) units(?: per carton)?"#, "units per carton"),
                    loose: none ? 0 : count(#"(\d+) loose units?"#, "loose units"))
            }
            if has("available to pick") {
                let a = try count(#"(\d+) allocated"#, "allocated units")
                let b = try count(#"(\d+) blocked"#, "blocked units")
                let intersection: Int
                if has("no overlap") || (min(a, b) == 0 && !has("overlap")) { intersection = 0 }
                else if has("also among") { intersection = try count(#"(\d+) are also among"#, "shared units") }
                else { intersection = try count(#"overlap (\d+)"#, "overlap") }
                return try .available(physical: count(#"physical stock (?:is )?(\d+)"#, "physical stock"),
                                      allocated: a, blocked: b, overlap: intersection)
            }
            if has("receiving dock|packing slip") && has("accepted") {
                if has("packing slip") { _ = try count(#"packing slip (?:lists )?(\d+)"#, "slip quantity") }
                return try .exclude(total: count(#"(\d+) delivered"#, "delivered units"),
                                    excluded: count(#"rejected (\d+)"#, "rejections"))
            }
            if has("portion size|full portions") {
                return try .portions(usable: mass(#"usable yield (?:(?:of|is) )?(\d+) @"#, "usable yield", grams: true),
                    size: mass(#"portion size (?:(?:of|is) )?(\d+) @"#, "portion size", grams: true))
            }
            if has("raw inventory") {
                if has(#"\d+ meals"#) { _ = try count(#"(\d+) meals"#, "finished meals") }
                return try .exclude(total: mass(#"raw inventory (?:(?:was|of) )?(\d+) @"#, "opening raw weight", grams: grams),
                    excluded: mass(#"(?:issued|used) (\d+) @"#, "weight issued", grams: grams))
            }
            if has("unopened bags|pantry count") {
                return try .packed(containers: count(#"(\d+) unopened bags"#, "full bags"),
                    size: mass(#"bags of (\d+) @"#, "bag weight", grams: grams),
                    loose: mass(#"(\d+) @ remaining"#, "open remainder", grams: grams))
            }
            if has("net weight|tare") {
                if has("net after tare") {
                    if has("crate weighs") { _ = try mass(#"crate weighs (\d+) @"#, "tare", grams: grams) }
                    return try .net(gross: mass(#"(\d+) @ net after tare"#, "net reading", grams: grams), containers: 0, tare: 0)
                }
                let total = has("total tare")
                return try .net(gross: mass(#"gross weight (?:of )?(\d+) @"#, "gross weight", grams: grams),
                    containers: total ? 1 : count(#"(\d+) (?:crates?|bins?)"#, "container count"),
                    tare: mass(#"(?:tare (?:is )?|each empty (?:crate|bin) weighs )(\d+) @"#, "tare", grams: grams))
            }
            if has("endcap|shelf subtotal") {
                guard has("includes") != has("excludes") else { throw Problem.missing("whether the endcap is included") }
                let endcap = try has("on the endcap") ? count(#"(\d+) on the endcap"#, "display count") :
                    count(#"endcap with (\d+)"#, "display count")
                return try .display(shelf: count(#"shelf subtotal (?:is )?(\d+)"#, "shelf quantity"),
                    endcap: endcap, included: has("includes"),
                    back: count(#"(?:stockroom has|another) (\d+)"#, "back stock"))
            }
            if has("held lot|held units|on hold") && has("available") {
                if has("already exclude") {
                    _ = try count(#"(\d+) held units"#, "held units")
                    return try .exclude(total: count(#"(\d+) available units"#, "available units"), excluded: 0)
                }
                let total = try totalCount()
                let held: Int
                if has(#"all \d+ \w+ are on hold"#) { held = total }
                else if has("held lot of") { held = try count(#"held lot of (\d+)"#, "held stock") }
                else { held = try count(#"(\d+) (?:held units|are on hold)"#, "held stock") }
                return .exclude(total: total, excluded: held)
            }
            if has("store owned") {
                return try .exclude(total: totalCount(),
                    excluded: count(#"(\d+) (?:are )?(?:vendor owned|consigned|on consignment)"#, "consigned stock"))
            }
            if has("shift close|closing balance") {
                return try .shift(opening: count(#"(?:shift opening(?: balance)?|opening stock) (?:was )?(\d+)"#, "opening balance"),
                    receipts: count(#"received (\d+)"#, "receipts"), sales: count(#"sold (\d+)"#, "sales"),
                    losses: has("no other movements") && !has("wrote off") ? 0 : count(#"wrote off (\d+)"#, "losses"))
            }
            if has(#"\b(?:packs|cases)\b"#) && has("loose|singles") {
                guard !has(#"how many (?:sealed |full )?(?:packs|cases)|total (?:packs|cases)|\b(?:cost|price|dollars?|damaged|sold|missing|except|excluding)\b"#)
                else { throw Problem.missing("the requested unit and which stock to include") }
                if has("camera passes") {
                    guard has("same") else { throw Problem.missing("whether camera views overlap") }
                    _ = try count(#"(\d+) camera passes"#, "camera passes")
                }
                guard !(has("bottles") && has("cans")) else { throw Problem.invalid("Separate different unit types.") }
                return try .packed(containers: count(#"(\d+) (?:sealed )?(?:packs|cases)"#, "pack count"),
                    size: count(#"(?:packs|cases) of (\d+)"#, "units per pack"),
                    loose: count(#"(\d+) (?:loose|singles)"#, "loose units"))
            }
            return nil
        }

        func totalCount() throws -> Int {
            if has(#"\d+ (?:\w+ ){1,3}total\b"#) {
                return try count(#"(\d+) (?:\w+ ){1,3}total"#, "total stock")
            }
            return try count(#"(?:of|all|physical stock|shelf holds) (\d+)"#, "total stock")
        }
    }
}
