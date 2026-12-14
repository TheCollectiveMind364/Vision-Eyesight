import Foundation

extension InventoryMath {
    static func percentOf(_ n: Int, _ d: Int) throws -> Result {
        guard (0...1_000_000).contains(n), (1...1_000_000).contains(d) else { throw Problem.missing("positive denominator") }
        return try ratio(n * 100, d, unit:"%")
    }

    // Exact integer arithmetic. Inputs are nonnegative, <= 10^6 and factors
    // have at most six decimals. No binary floating point or implicit rounding.
    static func portions(_ stock: Int, _ size: Int, cue: String) throws -> Result {
        guard (0...1_000_000).contains(stock), (1...1_000_000).contains(size) else {
            throw Problem.invalid("Check stock and portion size.")
        }
        let whole = stock / size, rest = stock % size
        let n: Int
        switch cue {
        case "full","complete","whole": n = whole
        case "needed","round up","order enough": n = whole + (rest == 0 ? 0 : 1)
        case "nearest":
            guard rest * 2 != size else { throw Problem.missing("a tie-breaking rule") }
            n = whole + (rest * 2 > size ? 1 : 0)
        case "": return try ratio(stock, size, unit: "portions")
        default: throw Problem.missing("a rounding rule")
        }
        return Result(value:n, equation:"\(stock) ÷ \(size) (\(cue)) = \(n)", unit:"portions")
    }

    static func scaled(_ n: Int, factor: String?, reference: Int, unit: String) throws -> Result {
        let raw = factor ?? String(reference)
        let parts = raw.split(separator: ".", omittingEmptySubsequences: false)
        guard raw.range(of: #"^[0-9]{1,6}(?:\.[0-9]{1,6})?$"#, options:.regularExpression) != nil,
              let f = Int(parts.joined()), f > 0, (0...1_000_000).contains(n),
              (1...1_000_000).contains(reference) else { throw Problem.invalid("Check conversion factor.") }
        let scale = parts.count == 2 ? parts[1].reduce(1) { x,_ in x * 10 } : 1
        let note = factor == nil ? "standard" : "supplied factor"
        let warning = abs(f - reference * scale) * 100 > reference * scale ? ", exact reference \(reference)" : ""
        let result = try ratio(n * f, scale, unit:unit)
        return Result(value:result.value, equation:"\(n) × \(raw) (\(note)\(warning)) = \(result.answer)",
                      unit:unit, divisor:result.divisor)
    }
}

extension Gate {
    // An accepted sentence must be entirely covered by a rule. Numeric labels
    // are one occurrence, even when their internal notation has several digits.
    static func index(_ s: String) throws -> [NSRange] {
        let pattern = #"#\d+ can\b|\b(?:\d+w-\d+|\d+% milk|(?:sku|bin) [a-z0-9-]+|q[1-4]|\d+ oz bottle|a dozen|a|another|\d+(?:\.\d+)?)\b"#
        return try NSRegularExpression(pattern:pattern).matches(in:s, range:NSRange(s.startIndex...,in:s)).map(\.range)
    }

    static func additional(_ s: String, _ spans: [NSRange]) throws -> Plan? {
        let ns = s as NSString
        func match(_ pattern: String) throws -> NSTextCheckingResult? {
            try NSRegularExpression(pattern:"^" + pattern + "$").firstMatch(in:s, range:NSRange(location:0,length:ns.length))
        }
        func field(_ m: NSTextCheckingResult, _ i: Int) -> String {
            m.range(at:i).location == NSNotFound ? "" : ns.substring(with:m.range(at:i))
        }
        func bind(_ m: NSTextCheckingResult, _ groups: [Int], _ roles: [String]) throws -> [Fact] {
            guard groups.count == roles.count, groups.map({m.range(at:$0)}) == spans else {
                throw Failure("Unmatched quantity or label.")
            }
            return try roles.enumerated().map { i,role in
                let literal = field(m,groups[i])
                let implied = ["a","another","a dozen"].contains(literal)
                let n: Int
                if role == "label" || role == "conversionFactor" { n = 0 }
                else if implied { n = literal == "a dozen" ? 12 : 1 }
                else if let value = Int(literal), value <= 1_000_000 { n = value }
                else { throw Failure("Verify quantity.") }
                return Fact(span:spans[i], value:n, implicit:implied, role:role, owner:"unknown",
                            status:"unknown", partOf:nil, correction:nil)
            }
        }
        func build(_ facts:[Fact], _ unit:String, _ scope:String = "physical",
                   _ calculate:@escaping () throws -> InventoryMath.Result) -> Plan {
            Plan(source:s,scope:scope,facts:facts,calculate:calculate,unit:unit)
        }
        if let m = try match(#"(#\d+ can|\d+w-\d+|\d+% milk|(?:sku|bin) [a-z0-9-]+|q[1-4]|\d+ oz bottle): (\d+) units on hand\. total units\?"#) {
            let f = try bind(m,[1,2],["label","physical"])
            return build(f,"units") { try InventoryMath.calculate(.exclude(total:f[1].value, excluded:0)) }
        }
        if let m = try match(#"(\d+) (case|carton)s of (\d+|a dozen) units(?: plus (another) \2 of the same size)?\. total units\?"#) {
            let extra = m.range(at:4).location != NSNotFound
            let f = try bind(m,extra ? [1,3,4] : [1,3],extra ? ["containerCount","packSize","containerCount"] : ["containerCount","packSize"])
            return build(f,"units") {
                let n = try InventoryMath.calculate(.shift(opening:f[0].value,receipts:extra ? f[2].value : 0,sales:0,losses:0))
                return try InventoryMath.calculate(.packed(containers:n.value,size:f[1].value,loose:0))
            }
        }
        if let m = try match(#"(\d+) (g|ml|fl oz) stock, (\d+) \2 per portion\. how many (?:(full|complete|whole) )?portions(?: (needed|round up|order enough|nearest))?\?"#) {
            let f = try bind(m,[1,3],["stockMeasure","portionMeasure"])
            let cues = [field(m,4),field(m,5)].filter { !$0.isEmpty }
            guard cues.count <= 1 else { throw Failure("Conflicting rounding cues.") }
            return build(f,"portions") { try InventoryMath.portions(f[0].value, f[1].value, cue:cues.first ?? "") }
        }
        if let m = try match(#"convert (\d+) (kg|lb|us quarts) to (g|oz|fl oz)(?: using (\d+(?:\.\d+)?) \3 per \2)?[.?]"#) {
            let pair = field(m,2) + "/" + field(m,3)
            guard let reference = ["kg/g":1000,"lb/oz":16,"us quarts/fl oz":32][pair] else {
                throw Failure("Incompatible conversion dimensions.")
            }
            let factor = field(m,4)
            let f = try bind(m,factor.isEmpty ? [1] : [1,4],factor.isEmpty ? ["stockMeasure"] : ["stockMeasure","conversionFactor"])
            let unit = field(m,3)
            return build(f,unit) {
                try InventoryMath.scaled(f[0].value,factor:factor.isEmpty ? nil : factor,reference:reference,unit:unit)
            }
        }
        if let m = try match(#"(\d+) (liters|quarts) of (olive|corn|canola|sunflower) oil and (\d+) \2 of (olive|corn|canola|sunflower) oil\. total \2 of (?:all |both )?oils?\?"#) {
            let f = try bind(m,[1,4],["stockMeasure","stockMeasure"])
            guard field(m,3) != field(m,5) else { throw Failure("Confirm distinct quantities.") }
            return build(f,field(m,2)) { try InventoryMath.calculate(.shift(opening:f[0].value,receipts:f[1].value,sales:0,losses:0)) }
        }
        if let m = try match(#"(\d+) (cases|cartons) of (\d+) units, (\d+) loose units\. stated total (\d+) units\. total units\?"#) {
            let f = try bind(m,[1,3,4,5],["containerCount","packSize","loose","statedTotal"])
            return build(f,"units") {
                let r = try InventoryMath.calculate(.packed(containers:f[0].value,size:f[1].value,loose:f[2].value))
                guard r.value == f[3].value else { throw Failure("Stated total conflicts with the breakdown.") }
                return r
            }
        }
        // Scope comes from the target. Ownership, status and presence are
        // independent attributes. A subset is subtracted at most once.
        if let m = try match(#"physical stock (\d+) units, (\d+) (?:of those|of which) (are held|are damaged|are committed|belong to the vendor)\. how many units (are physically present|are available|are sellable|do we own)\?"#) {
            let cue = field(m,3)
            let vendor = cue == "belong to the vendor"
            let scope = ["are physically present":"physical","are available":"available",
                         "are sellable":"sellable","do we own":"owned"][field(m,4)]!
            guard scope == "physical" || (vendor && scope == "owned") ||
                  (!vendor && scope == "available") || (cue == "are damaged" && scope == "sellable") else {
                throw Failure("Confirm eligibility of this subset for the requested scope.")
            }
            var f = try bind(m,[1,2],["physical","physical"])
            guard f[1].value <= f[0].value else { throw Failure("Subset exceeds physical count.") }
            f[1] = Fact(span:f[1].span,value:f[1].value,implicit:false,role:"physical",
                        owner:vendor ? "other" : "unknown",status:vendor ? "unknown" : String(cue.dropFirst(4)),
                        partOf:0,correction:nil)
            let values = f
            return build(values,"units",scope) {
                try InventoryMath.calculate(.exclude(total:values[0].value,excluded:scope == "physical" ? 0 : values[1].value))
            }
        }
        if let m = try match(#"(\d+) units (received at|on hand at) ([a-z]+), (\d+) units (received at|on hand at) ([a-z]+)\. how many units (received at|on hand at) ([a-z]+)\?"#) {
            guard field(m,3) != field(m,6), field(m,2) == field(m,5), field(m,5) == field(m,7),
                  let selected = [field(m,3),field(m,6)].firstIndex(of:field(m,8)) else {
                throw Failure("Confirm the destination and receipt status.")
            }
            let received = field(m,7) == "received at"
            let role = received ? "received" : "physical"
            var f = try bind(m,[1,4],[role,role])
            f[0].location = field(m,3)
            f[1].location = field(m,6)
            let values = f
            return build(values,"units",received ? "receivedAt" : "atLocation") {
                try InventoryMath.calculate(.exclude(total:values[selected].value,excluded:0))
            }
        }
        // Only an explicit unique reference can cancel a movement without a number.
        if let m = try match(#"opening stock (\d+), received (\d+)\. (?:cancel|void) that receipt\. closing balance\?"#) {
            var f = try bind(m,[1,2],["opening","received"])
            f[1].event = "voidReceipt"
            let values = f
            return build(values,"units") { try InventoryMath.calculate(.exclude(total:values[0].value,excluded:0)) }
        }
        if let m = try match(#"(\d+) (kg|g|ml|liters) (?:of stock|available), (\d+) (g|ml) per (portion|serving)\. how many (full|complete|whole) (portions|servings)\?"#) {
            let f = try bind(m,[1,3],["stockMeasure","portionMeasure"])
            let from = field(m,2), to = field(m,4), unit = field(m,7), cue = field(m,6)
            guard field(m,5) + "s" == unit, (from == "kg" && to == "g") ||
                  (from == "liters" && to == "ml") || from == to else { throw Failure("Incompatible dimensions.") }
            return build(f,unit) {
                let converted = try InventoryMath.scaled(f[0].value,factor:nil,reference:from == to ? 1 : 1000,unit:to)
                return try InventoryMath.portions(converted.value,f[1].value,cue:cue)
            }
        }
        if let m = try match(#"(?:counted|found) (\d+) units, expected (\d+) units\. (?:what )?percent of expected\?"#) {
            let f = try bind(m,[1,2],["numerator","denominator"])
            return build(f,"%") { try InventoryMath.percentOf(f[0].value,f[1].value) }
        }
        return nil
    }
}
