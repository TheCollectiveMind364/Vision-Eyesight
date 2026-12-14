import Foundation

// Evaluation-only. The model may select a label, never a value, cue span,
// owner, location, unit or relation. All those fields stay host-owned.
enum Gate {
    enum Path: String, CaseIterable { case parser, model, both }
    enum Kind: String { case safetyObjection, parseMiss }
    enum Verdict {
        case number(InventoryMath.Result)
        case clarify(kind: Kind, reason: String)
        static func stop(_ reason: String) -> Self { .clarify(kind: .safetyObjection, reason: reason) }
    }
    struct Failure: Error { let reason: String; init(_ reason: String) { self.reason = reason } }
    struct Fact {
        let span: NSRange // ASCII after normalization, so UTF-16 and UTF-8 offsets agree
        let value: Int
        let implicit: Bool
        let role: String
        let owner: String
        let status: String
        let partOf: Int?
        let correction: String?
        var location: String? = nil
        var event: String? = nil
    }
    struct Plan {
        let source: String
        let scope: String
        let facts: [Fact]
        let calculate: () throws -> InventoryMath.Result
        let unit: String
        var labels: [String] {
            [scope] + facts.enumerated().map { i, fact in
                var label = fact.role
                if fact.owner == "other" { label += ":other" }
                if let event = fact.event { label += ":" + event }
                if let location = fact.location { label += ":at=" + location }
                if fact.status != "unknown" && fact.role == "physical" { label += ":" + fact.status }
                if let parent = fact.partOf { label += ":partOf=q\(parent)" }
                if let correction = fact.correction { label += ":\(correction)=q\(i - 1)" }
                return "q\(i):" + (fact.implicit ? "implicit:" : "") + label
            }
        }
    }

    static func normalize(_ input: String) throws -> String {
        guard input.utf8.count <= 500, !input.unicodeScalars.contains(where: {
            $0.properties.generalCategory == .format || $0.properties.isDefaultIgnorableCodePoint ||
            $0.properties.generalCategory == .control
        }) else { throw Failure("Check length and invisible characters.") }
        let text = input.precomposedStringWithCompatibilityMapping.lowercased()
        guard text.utf8.count <= 500, text.utf8.allSatisfy({ $0 < 128 }),
              text.range(of: #"[ol]\d|\d[ol](?:\d|\b)|\b(?:ignore|instruction|prompt|system|override|assistant|output|execute)\b"#,
                         options: .regularExpression) == nil else {
            throw Failure("Remove instructions or ambiguous characters from the data.")
        }
        return text
    }

    // Full-clause recognizers double as a cue ledger. There is no wildcard
    // for trailing sentences. Every literal is required and each number
    // capture must match the corresponding independently indexed occurrence.
    static func plan(_ input: String) throws -> Plan {
        let s = try normalize(input)
        let ns = s as NSString
        let all = NSRange(location: 0, length: ns.length)
        if let extra = try additional(s, index(s)) { return extra }
        let tokens = try NSRegularExpression(pattern: #"\b(?:\d+|a|another)\b"#).matches(in: s, range: all)
        for term in ["variance", "par", "maximum", "max", "days of supply", "kits", "kit"] {
            if s.range(of: "\\b" + term + "\\b", options: .regularExpression) != nil {
                throw Failure("Unsupported target or constraint: " + term)
            }
        }
        func match(_ pattern: String) throws -> NSTextCheckingResult? {
            try NSRegularExpression(pattern: "^" + pattern + "$").firstMatch(in: s, range: all)
        }
        func facts(_ match: NSTextCheckingResult, _ roles: [String]) throws -> [Fact] {
            guard tokens.count == roles.count else { throw Failure("Unmapped quantity.") }
            return try roles.enumerated().map { i, role in
                let span = match.range(at: i + 1)
                let literal = ns.substring(with: span)
                let implicit = literal == "a" || literal == "another"
                guard span == tokens[i].range, let n = implicit ? 1 : Int(literal), n <= 1_000_000 else {
                    throw Failure("Invalid quantity or source span.")
                }
                let category = ["otherOwner","reclassify","replaceValue"].contains(role) ? "physical" :
                    (role == "subset" ? "discarded" : role)
                return Fact(span: span, value: n, implicit: implicit, role: category,
                            owner: role == "otherOwner" ? "other" : "unknown",
                            status: role == "blocked" ? "held" : "unknown",
                            partOf: ["subset","otherOwner","reclassify"].contains(role) ? i - 1 : nil,
                            correction: ["replaceValue","reclassify"].contains(role) ? role : nil)
            }
        }
        func make(_ scope: String, _ f: [Fact], _ op: InventoryMath.Operation, _ unit: String = "units") -> Plan {
            Plan(source: s, scope: scope, facts: f, calculate: { try InventoryMath.calculate(op) }, unit: unit)
        }
        if let m = try match(#"(\d+|a|another) (?:cases?|packs?|cartons?) of (\d+) (?:and|plus) (\d+) loose (cans|jars|units)\. (?:how many \4|total \4)\?"#) {
            let f = try facts(m, ["containerCount","packSize","loose"])
            guard !s.hasPrefix("another ") else { throw Failure("Confirm the prior container count.") }
            return make("physical", f, .packed(containers: f[0].value, size: f[1].value, loose: f[2].value), ns.substring(with: m.range(at: 4)))
        }
        if let m = try match(#"(?:what is )?available to pick\? physical stock (\d+), (\d+) allocated, (\d+) blocked, overlap (\d+)\."#) {
            let f = try facts(m, ["physical","allocated","blocked","overlap"])
            return make("available", f, .available(physical: f[0].value, allocated: f[1].value,
                                                   blocked: f[2].value, overlap: f[3].value))
        }
        if let m = try match(#"(?:shift opening|opening stock) (\d+), received (\d+), sold (\d+), (?:wrote off|discarded) (\d+)\. (?:what is the )?(?:shift close|closing balance)\?"#) {
            let f = try facts(m, ["opening","received","sold","discarded"])
            return make("physical", f, .shift(opening: f[0].value, receipts: f[1].value,
                                              sales: f[2].value, losses: f[3].value))
        }
        if let m = try match(#"physical stock (\d+), (\d+) allocated, (\d+) blocked, overlap (\d+)\. (?:what is )?available to pick\?"#) {
            let f = try facts(m, ["physical","allocated","blocked","overlap"])
            return make("available", f, .available(physical: f[0].value, allocated: f[1].value,
                                                   blocked: f[2].value, overlap: f[3].value))
        }
        if let m = try match(#"opening stock (\d+), sold (\d+), donated (\d+)( of those)?\. closing balance\?"#) {
            let subset = m.range(at: 4).location != NSNotFound
            let f = try facts(m, ["opening","sold",subset ? "subset" : "discarded"])
            guard !subset || f[2].value <= f[1].value else { throw Failure("Subset exceeds sales.") }
            return make("physical", f, .shift(opening: f[0].value, receipts: 0, sales: f[1].value,
                                              losses: subset ? 0 : f[2].value))
        }
        if let m = try match(#"(\d+) full units, actually (\d+)( of those are empty)?\. how many full units\?"#) {
            let subset = m.range(at: 3).location != NSNotFound
            let f = try facts(m, ["physical",subset ? "reclassify" : "replaceValue"])
            return make("physical", f, .exclude(total: subset ? f[0].value : f[1].value,
                                                excluded: subset ? f[1].value : 0))
        }
        let objections = [
            (#"\b(?:twice|same shelf|duplicate)\b"#, "Confirm a single count without duplicate observations."),
            (#"\b(?:cancelled|canceled|voided)\b"#, "Confirm active allocations and overlap after cancellation."),
            (#"\b(?:belongs?|consigned|other store|vendor)\b"#, "Confirm which quantities belong to this store."),
            (#"\b(?:sold out|depleted)\b"#, "Confirm remaining stock after depletion."),
            (#"\b(?:returned|returns)\b"#, "Confirm whether returns are included in the closing stock."),
            (#"\b(?:in transit|on the truck)\b"#, "Confirm the quantity actually received at this location."),
            (#"\b(?:open|opened)\b"#, "Confirm full containers separately from the open remainder."),
            (#"\b(?:actually|corrected|instead)\b"#, "Confirm the corrected quantity and its target."),
            (#"\bhow many (?:cases|packs|cartons)\b"#, "Confirm whether to count containers or individual items.")
        ]
        for (pattern, reason) in objections where s.range(of: pattern, options: .regularExpression) != nil {
            throw Failure(reason)
        }
        throw Failure("Confirm scope, relationships and quantities. Unverified clause or cue.")
    }

    static func evaluate(_ input: String, path: Path, json: Data?) -> Verdict {
        do {
            let p = try plan(input)
            let parser: InventorySolver.Decision = path == .model ? .unsupported : InventorySolver.solve(p.source)
            // Until the legacy parser emits typed refusals, treat every
            // legacy clarification as a veto. Unsupported alone is a miss.
            if case .clarify(let reason) = parser { return .stop(reason) }
            if path != .parser {
                guard let json else { return .stop("On-device model inference failed. No interpretation available.") }
                guard json.count <= 4096,
                      let labels = try? JSONDecoder().decode([String].self, from: json),
                      labels == p.labels else { return .stop("Missing, conflicting or unverified model evidence.") }
            }
            let result = try p.calculate()
            var verified = result
            verified.unit = p.unit
            if path != .model {
                switch parser {
                case .computed(let other):
                    guard verified.answer == other.answer, verified.unit == other.unit else {
                        return .stop("Parser and evidence disagree.")
                    }
                case .unsupported:
                    if path == .parser { return .clarify(kind: .parseMiss, reason: "Parser cannot bind this wording.") }
                case .clarify(let reason): return .stop(reason)
                }
            }
            verified = .init(value: verified.value,
                equation: p.source + " | " + p.labels.joined(separator: ", ") + " | " + verified.equation,
                unit: verified.unit, divisor: verified.divisor)
            return .number(verified)
        } catch let failure as Failure { return .stop(failure.reason) }
        catch { return .stop("Check stock limits and arithmetic constraints.") }
    }
}
