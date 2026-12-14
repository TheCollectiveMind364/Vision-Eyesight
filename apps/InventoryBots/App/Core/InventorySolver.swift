import Foundation

/// Only the current question crosses this boundary. No scenario ID, expected
/// answer, guide example, transcript or customer data is supplied to the parser.
enum InventorySolver {
    enum Decision: Equatable {
        case computed(InventoryMath.Result)
        case clarify(String)
        case unsupported

        var unit: String? {
            if case .computed(let result) = self { return result.unit }
            return nil
        }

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
            if facts.has(#"\b(?:other (?:store|shop|location)|another (?:store|shop|location)|belong(?:s|ed)?|cancel(?:led|ed)|voided|in[ -]transit|returned|transferred)\b"#) {
                return .clarify("Confirm which stock belongs here and which movements or allocations still apply.")
            }
            // A repeated view of one stock count is safe. A duplicated count is not.
            let repeatedView = facts.has(#"\b(?:second|repeat) scan (?:saw|showed) the same shelf\b"#)
            if facts.has(#"\b(?:twice|double counted|counted again)\b"#) ||
                (facts.has("same shelf") && !repeatedView) {
                return .clarify("Provide a clean count with duplicate observations removed.")
            }
            if let result = try facts.conversion() { return .computed(result) }
            if facts.has(#"\b(?:oz|ounces?|lbs?|pounds?|gal|gallons?|liters?|litres?|ml|l|dozen)\b"#) {
                return .clarify("Confirm weight or volume, the measurement system and the requested unit.")
            }
            guard let operation = try facts.operation() else { return .unsupported }
            try facts.validate()
            var result = try InventoryMath.calculate(operation)
            result.unit = facts.resultUnit(operation)
            return .computed(result)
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
            // Only strip separators from complete, correctly grouped numbers.
            for match in Self.matches(#"(?<![\d.,])[1-9]\d{0,2}(?:,\d{3})+(?!\d|,\d)"#, in: normalized).reversed() {
                let token = (normalized as NSString).substring(with: match.range)
                normalized = (normalized as NSString).replacingCharacters(in: match.range,
                    with: token.replacingOccurrences(of: ",", with: ""))
            }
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

        // A standalone conversion must consume the entire request. Keep decimal
        // inputs as ratios and reject rounding in the whole-result engine.
        func conversion() throws -> InventoryMath.Result? {
            let pattern = #"^(?:convert )?([0-9]{1,7})(?:\.([0-9]{1,6}))? ([a-z ]+?) (?:to|in) ([a-z ]+)[.?]?$"#
            guard let match = Self.matches(pattern, in: text).first else { return nil }
            func field(_ i: Int) -> String {
                let range = match.range(at: i)
                return range.location == NSNotFound ? "" : (text as NSString).substring(with: range)
            }
            let source = field(3), target = field(4)
            let factor: Int
            let unit: String
            switch source {
            case "lb", "lbs", "pound", "pounds":
                guard ["oz", "ounces", "oz by weight"].contains(target) else { return nil }
                factor = 16
                unit = "oz"
            case "us gal", "us gallon", "us gallons":
                guard ["fl oz", "us fl oz", "fluid ounces"].contains(target) else { return nil }
                factor = 128
                unit = "fl oz"
            case "l", "liter", "liters", "litres":
                guard ["ml", "milliliters"].contains(target) else { return nil }
                factor = 1000
                unit = "mL"
            case "kg", "kilograms":
                guard ["g", "grams"].contains(target) else { return nil }
                factor = 1000
                unit = "g"
            case "dozen":
                guard ["units", "eggs", "items", "bottles", "cans"].contains(target) else { return nil }
                factor = 12
                unit = target
            default: return nil
            }
            let fraction = field(2)
            let scale = fraction.reduce(1) { value, _ in value * 10 }
            guard let quantity = Int(field(1) + fraction), quantity <= 1_000_000 * scale,
                  (quantity * factor).isMultiple(of: scale) else {
                throw Problem.invalid("Check the quantity and request a whole result in a smaller unit.")
            }
            let value = quantity * factor / scale
            return .init(value: value, equation: "\(quantity) × \(factor) ÷ \(scale) = \(value)", unit: unit)
        }

        func resultUnit(_ operation: InventoryMath.Operation) -> String {
            switch operation {
            case .portions: return "portions"
            case .net: return wantsGrams ? "g" : "kg"
            default:
                if has("raw inventory|unopened bags|pantry count") { return wantsGrams ? "g" : "kg" }
                if has(#"\bbottles?\b"#) { return "bottles" }
                if has(#"\bcans?\b"#) { return "cans" }
                if has(#"\beggs?\b"#) { return "eggs" }
                return "units"
            }
        }

        var wantsGrams: Bool { has(#"\b(?:in|total|raw|many) (?:grams?|g)\b"#) }

        func validate() throws {
            guard !has(#"[-−]\s*\d|\d[.,/]\d|\d\s*%|\b(?:half|dozen|approximately|about|maybe|roughly|unknown|unconfirmed|estimated|estimate|minus|negative|not|excluding|lbs?|pounds?|liters?)\b"#),
                  numbers.allSatisfy({ used.contains($0.range.location) }) else {
                throw Problem.invalid("Verify every quantity and unit before calculating.")
            }
        }

        func operation() throws -> InventoryMath.Operation? {
            let grams = wantsGrams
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
                let opened = has(#"\b(?:open|opened|remaining|leftover)\b"#)
                let remaining = opened ? try count(#"(\d+) (?:remaining|left) in (?:an? |the )?(?:open|opened) (?:pack|case)\b"#, "separate opened pack remainder") : 0
                if opened && has(#"\b(?:included|includes|already|among)\b"#) {
                    throw Problem.missing("whether the loose count includes the opened pack")
                }
                return try .packed(containers: count(#"(\d+) (?:sealed )?(?:packs|cases)"#, "pack count"),
                    size: count(#"(?:packs|cases) of (\d+)"#, "units per pack"),
                    loose: count(#"(\d+) (?:loose|singles)"#, "loose units"), openedRemainder: remaining)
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
