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
            case .computed(let result): result.answer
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
            if facts.has(#"\bpar(?: level)?\b"#) {
                guard facts.has(#"\bpar(?: level)? (?:(?:is|of) )?\d+"#) else { return .clarify("Confirm the target par level.") }
                guard facts.has(#"\b(?:on hand|in stock|have)\b"#) else { return .clarify("Confirm current stock on hand.") }
                return .unsupported
            }
            if facts.has(#"\bhow many (?:full )?sleeves\b"#) && !facts.has(#"\bper sleeve|sleeves of \d+"#) {
                return .clarify("Confirm the number of items per sleeve.")
            }
            guard !facts.numbers.isEmpty else { return .unsupported }
            if let result = try facts.conversion() { return .computed(result) }
            if facts.has(#"\b(?:oz|ounces?|lbs?|pounds?|gal|gallons?|liters?|litres?|ml|l)\b"#) {
                return .clarify("Confirm weight or volume, the measurement system and the requested unit.")
            }
            let nouns = ["bottle", "can", "egg", "jar", "bar"].filter { facts.has("\\b\($0)s\\b") }
            if nouns.count > 1 { return .clarify("Confirm a single item type for the count.") }
            if facts.has(#"%|\bpercent(?:age)?\b"#) { return .computed(try facts.percent()) }
            guard let operation = try facts.operation() else { return .unsupported }
            if case .packed = operation, facts.numbers.contains(where: { !facts.used.contains($0.range.location) }) {
                throw InventoryMath.Problem.invalid("Reconcile the stated total or extra quantities with the container breakdown.")
            }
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
            normalized = normalized.replacingOccurrences(
                of: #"(\d+) (?:sealed |full )?(\d+)-(?:packs?|cases?)\b"#,
                with: "$1 packs of $2", options: .regularExpression)
            normalized = normalized.replacingOccurrences(
                of: #"\b(?:the )?(?:final|last) (\d+) (?:were )?sold\b"#,
                with: "final sale $1", options: .regularExpression)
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
            var divisor = 1
            let unit: String
            switch source {
            case "oz by weight", "ounces by weight":
                guard ["lb", "lbs", "pounds"].contains(target) else { return nil }
                factor = 1
                divisor = 16
                unit = "lb"
            case "us fl oz", "fl oz", "us fluid ounces":
                guard ["us gal", "us gallons", "us gallon"].contains(target) else { return nil }
                factor = 1
                divisor = 128
                unit = "US gal"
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
            if divisor > 1 { return try InventoryMath.ratio(quantity, scale * divisor, unit: unit) }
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
                if has(#"\bjars?\b"#) { return "jars" }
                if has(#"\bbars?\b"#) { return "bars" }
                if has(#"\b(?:cartons?|cases?)\b"#) && has(#"\bpacks\b"#) { return "packs" }
                return "units"
            }
        }

        var wantsGrams: Bool { has(#"\b(?:in|total|raw|many) (?:grams?|g)\b"#) }

        func validate() throws {
            guard !has(#"[-−]\s*\d|\d[.,/]\d|\d\s*%|\b(?:half|approximately|about|maybe|roughly|unknown|unconfirmed|estimated|estimate|minus|negative|not|excluding|lbs?|pounds?|liters?)\b"#),
                  numbers.allSatisfy({ used.contains($0.range.location) }) else {
                throw Problem.invalid("Verify every quantity and unit before calculating.")
            }
        }

        // Bind a quantity to a role before doing arithmetic. A named role
        // without a value must never be silently defaulted to zero.
        func role(_ label: String, _ name: String, required: Bool = false) throws -> Int {
            guard has("\\b(?:\(label))\\b") else {
                if required { throw Problem.missing(name) }
                return 0
            }
            let pattern = "(?:\(label)) (?:(?:was|is|of|the last) )?(\\d+)"
            let match = try capture(pattern, name)
            guard Self.matches("\\b(?:\(label))\\b", in: text).count == 1 else {
                throw Problem.invalid("Reconcile repeated entries for " + name + ".")
            }
            return try number(match)
        }

        func balance() throws -> InventoryMath.Operation {
            guard !has(#"\b(?:price|cost|revenue|how many (?:were )?(?:sold|received)|missing|damaged|reserved|held|lost|gave away|donated|packs?|cases?|kg|grams?)\b"#) else {
                throw Problem.missing("the movements and unit for the closing count")
            }
            guard has(#"\b(?:left|remain(?:ing|s)?|balance|shift close|on hand|end(?:ing)? stock|in stock|closing stock|how many now)\b"#) else {
                throw Problem.missing("whether the requested result is the closing balance")
            }
            let opening = #"shift opening(?: balance)?|opening stock|opening balance|started with|began with|had"#
            let production = #"baked|made|produced"#
            let initial = try role(opening, "opening stock", required: !has("\\b(?:\(production))\\b"))
            let made = try role(production, "production quantity")
            let incoming = try role("received|receipts|restocked|added", "receipts")
            let sold = try role("sold|sales", "sales")
            let final = try role("final sale", "final sale quantity")
            let losses = try role("wrote off|discarded|tossed|scrapped|wasted", "discarded quantity")
            if has("final sale") && initial + made + incoming - sold - losses != final {
                throw Problem.invalid("Reconcile the final sale with the remaining stock.")
            }
            return try .shift(opening: initial, receipts: incoming + made,
                              sales: sold + final, losses: losses)
        }

        func percent() throws -> InventoryMath.Result {
            guard !has(#"\b(?:variance|below|above|shortfall|loss|shrink|difference|change|missing|short|over|under)\b"#),
                  has(#"(?:percent(?:age)?|%) of (?:the )?expected\b"#) else {
                throw Problem.missing("whether to calculate actual as a percent of expected or the difference")
            }
            let expected = try count(#"(?:expected(?: count)?|planned) (?:(?:was|is|of) )?(\d+)"#, "expected quantity")
            let actual = try role("actual(?: count)?|counted|found|observed", "actual quantity", required: true)
            try validate()
            guard expected > 0 else { throw Problem.missing("a nonzero expected quantity") }
            return try InventoryMath.ratio(actual * 100, expected, unit: "%")
        }

        func packages() throws -> InventoryMath.Operation {
            guard !has(#"\b(?:how many|total) (?:full |sealed )?(?:cases|cartons|sleeves)\b|\b(?:sold|pulled|taken|removed|cost|price|short|missing|damaged|except|includes|already|broken|opened|open|remaining|leftover|allocated|blocked|reserved|kg|grams?|g)\b"#)
            else { throw Problem.missing("the requested unit and which containers to include") }
            let kindPattern = has(#"\d+ (?:full |sealed )?(?:cases?|cartons?|sleeves?)\b"#)
                ? "(cases?|cartons?|sleeves?)" : "(packs?)"
            let containers = try capture(#"(\d+) (?:full |sealed )?"# + kindPattern, "container count")
            let count = try number(containers)
            let kind = (text as NSString).substring(with: containers.range(at: 2))
            let singular = kind.hasSuffix("s") ? String(kind.dropLast()) : kind
            if singular == "pack" && has(#"\b(?:total|how many) (?:full |sealed )?packs\b"#) {
                throw Problem.missing("whether the count is packs or individual items")
            }
            let item = #"(?:cans?|bottles?|units?|eggs?|items?|packs?|jars?|bars?|dozen)"#
            let size: Int
            if has("\\b\(singular)s? of \\d+") {
                size = try self.count("\(singular)s? of (\\d+)", "contents per " + singular)
            } else if has("\\b\(singular)(?:['’]s| (?:holds|contains)) \\d+") {
                size = try self.count("\(singular)(?:['’]s| (?:holds|contains)) (\\d+)", "contents per " + singular)
            } else {
                size = try self.count("(\\d+) (?:\(item) )?(?:a |per |to a )\(singular)", "contents per " + singular)
            }
            let loose = has(#"\b(?:loose|singles?)\b"#) ? try self.count(#"(\d+) (?:loose|singles?)"#, "loose count") : 0
            let dozens = has(#"\bdozen\b"#)
            if dozens {
                guard has(#"\d+ dozen (?:per|a) (?:case|carton|pack|sleeve)\b"#),
                      has(#"\b(?:how many|total|in) (?:eggs|units|items)\b"#) else {
                    throw Problem.missing("whether the total should be individual items or dozens")
                }
            }
            return .packed(containers: count, size: size * (dozens ? 12 : 1), loose: loose)
        }

        func operation() throws -> InventoryMath.Operation? {
            let grams = wantsGrams
            if has(#"\b(?:packs?|cases?|cartons?|sleeves?)\b"#) &&
                has(#"\b(?:how many|total|in) (?:full |sealed )?(?:pallets|boxes)\b|\b(?:weight|paid|value|expired|stolen|lost|donated|reserved|pulled|removed|taken|some)\b"#) {
                throw Problem.missing("the stock to include and requested counting unit")
            }
            if has(#"\bdozen\b"#) && !has(#"\d+ dozen (?:per|a) (?:case|carton|pack|sleeve)\b"#) {
                throw Problem.missing("the number of items in each dozen-based container")
            }
            if has(#"\bdozen\b"#) { return try packages() }
            if has(#"\d+ (?:full )?pallets?\b"#) {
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
            if has(#"\b(?:shift close|closing balance|final sale|sold|sales|discarded|tossed|scrapped|wasted|restocked|baked|produced|wrote off)\b"#) ||
                (has("received") && has("opening|began with|started with|had")) {
                return try balance()
            }
            if has(#"\b(?:allocated|blocked|consigned)\b"#) && has(#"\b(?:packs?|cases?|cartons?|sleeves?)\b"#) {
                throw Problem.missing("which container quantities remain in stock")
            }
            if has(#"\b(?:packs?|cases?|cartons?|sleeves?)\b"#) &&
                !(has(#"\b(?:packs|cases) of \d+"#) && has("loose|singles") && !has("dozen")) {
                return try packages()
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
