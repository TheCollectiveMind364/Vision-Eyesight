import Foundation

// Compositional validators for model proposals. Evaluation-only, synthetic data.
//
// The model proposes one role per host-indexed number. The host then:
//  1. binds every role to a cue phrase touching that number's own span,
//  2. consumes every word of the question: anything left over (a scope cue,
//     a time word, an unknown phrase) refuses the whole question,
//  3. enforces subset (partOf) and correction (replaceValue) identities,
//  4. keeps every value host-owned and computes only through InventoryMath.
//
// A proposal from another family returns nil. A proposal from this family
// that fails an identity check throws, which Gate.evaluate reports as a
// safety objection.
extension Gate {
    static let movementRoles: Set<String> = ["opening", "received", "sold", "issued", "discarded", "transferredOut"]
    static let decrementRoles: Set<String> = ["sold", "issued", "discarded", "transferredOut"]

    struct Proposal: Equatable {
        let role: String
        var other = false
        var void = false
        var partOf: Int?
        var replaces: Int?
    }

    /// Parse "q<i>:<role>[:other][:void][:partOf=q<j>][:replaceValue=q<j>]".
    /// Returns nil when a label is outside this vocabulary.
    /// A reference index: ASCII digits only, so "+3", "-1" and "03x" are rejected.
    static func referenceIndex(_ text: Substring) -> Int? {
        guard !text.isEmpty, text.count <= 3, text.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
        return Int(text)
    }

    static func parseProposal(_ labels: [String], count: Int) -> [Proposal]? {
        guard labels.count == count + 1 else { return nil }
        var result = [Proposal]()
        for i in 0..<count {
            let prefix = "q\(i):"
            guard labels[i + 1].hasPrefix(prefix) else { return nil }
            let parts = labels[i + 1].dropFirst(prefix.count).split(separator: ":", omittingEmptySubsequences: false).map(String.init)
            guard let role = parts.first, !role.isEmpty else { return nil }
            var p = Proposal(role: role)
            for attribute in parts.dropFirst() {
                if attribute == "other", !p.other { p.other = true }
                else if attribute == "void", !p.void { p.void = true }
                else if attribute.hasPrefix("partOf=q"), p.partOf == nil, let j = referenceIndex(attribute.dropFirst(8)) { p.partOf = j }
                else if attribute.hasPrefix("replaceValue=q"), p.replaces == nil, let j = referenceIndex(attribute.dropFirst(14)) { p.replaces = j }
                else { return nil }
            }
            // References must point strictly backwards inside the question, checked
            // before any proposal is indexed (q99, negative or self references fail).
            for j in [p.partOf, p.replaces].compactMap({ $0 }) where !(0..<i).contains(j) { return nil }
            result.append(p)
        }
        return result
    }

    static func composed(_ s: String, _ labels: [String]) throws -> Plan? {
        guard let scope = labels.first, scope == "physical" || scope == "owned", !s.contains("@") else { return nil }
        let spans = try index(s)
        guard (1...8).contains(spans.count), let props = parseProposal(labels, count: spans.count) else { return nil }
        let ns = s as NSString
        var values = [Int]()
        for span in spans {
            // Only plain integers. Labels, articles and dozens stay with other families.
            let literal = ns.substring(with: span)
            guard literal.allSatisfy({ $0.isASCII && $0.isNumber }), let n = Int(literal), n <= 1_000_000 else { return nil }
            values.append(n)
        }
        let roles = Set(props.map(\.role))
        // A leading request and an explicitly included client lot have
        // complete grammars distinct from the trailing movement target.
        if spans.count == 2, s.hasPrefix("how many ") || s.contains("including ") || s.contains("sold ") || s.contains("restocked "),
           let request = try InventorySolver.lotRequest(s) {
            switch request.kind {
            case .sale, .soldFirst, .owned, .restock:
                guard let verified = try additional(s,spans), verified.labels == labels else {
                    throw Failure("Verify target, ownership and quantity roles.")
                }
                return verified
            default: break
            }
        }
        if scope == "physical", roles.isSubset(of: movementRoles), roles.contains("opening") {
            // Mass operations require measured evidence, never a unitless shift.
            if s.contains("raw inventory") { return nil }
            return try movement(s, spans, values, props)
        }
        // A location-first subset uses the full-sentence evidence rule.
        // Gate still checks the proposed scope and every label against that plan.
        if roles == ["physical"], s.hasPrefix("of "), spans.count == 2,
           s.contains("belong to") || s.contains("are owned by"),
           let verified = try additional(s, spans),
           verified.facts.last?.owner == "other", verified.facts.last?.partOf == 0 {
            guard verified.labels == labels else { throw Failure("Confirm the owner and requested scope.") }
            return verified
        }
        if roles == ["physical"] { return try ownership(s, scope, spans, values, props) }
        return nil
    }

    /// Positive list: only these plain item nouns may match the legacy parser's
    /// generic "units". Unknown words never match, so an unrecognised measurement
    /// (drams, cl, bushels…) can't pass as a count.
    static let countNouns: Set<String> = ["units", "items", "pieces", "eaches", "cans", "bottles", "jars", "bars",
        "widgets", "lids", "loaves", "pies", "muffins", "doughnuts", "bagels", "eggs", "apples", "lemons", "limes",
        "avocados", "steaks", "orders", "plates", "filters", "gaskets", "valves", "spools", "tiles",
        "hoses", "cartridges", "reels", "sprockets", "sodas", "candles", "lighters", "chargers", "batteries"]

    static func unitsAgree(_ a: String?, _ b: String?) -> Bool {
        guard let a, let b, !a.isEmpty, !b.isEmpty else { return false }
        if a == b { return true }
        if a == "units" { return countNouns.contains(b.lowercased()) }
        if b == "units" { return countNouns.contains(a.lowercased()) }
        return false
    }

    // MARK: - Shared text ledger

    struct Ledger {
        var text: String
        let noun: String

        /// Count noun allowed right after a number: generic count words or the
        /// item noun named by the question's own target.
        var n: String { "(?: (?:units|items|pieces" + (noun.isEmpty ? "" : "|" + noun) + "))?" }

        func token(_ i: Int) -> String { "@\(i)@" }

        func occurrences(_ pattern: String) -> Int {
            guard let re = try? NSRegularExpression(pattern: pattern) else { return 0 }
            return re.numberOfMatches(in: text, range: NSRange(text.startIndex..., in: text))
        }

        /// Replace exactly one match with a space. Fails if absent or repeated.
        mutating func consumeOnce(_ pattern: String) -> Bool {
            guard occurrences(pattern) == 1, let r = text.range(of: pattern, options: .regularExpression) else { return false }
            text.replaceSubrange(r, with: " ")
            return true
        }

        mutating func rewriteOnce(_ pattern: String, _ template: String) -> Bool {
            guard occurrences(pattern) == 1, let re = try? NSRegularExpression(pattern: pattern) else { return false }
            text = re.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: template)
            return true
        }

        /// Words allowed to remain: plain connectors only. Time words, scope
        /// words and anything unrecognised refuse the question.
        var residue: String {
            text.replacingOccurrences(of: #"\b(?:and|plus|then|also|we)\b|[ ,.;:]"#, with: "", options: .regularExpression)
        }
    }

    static func tokenized(_ s: String, _ spans: [NSRange]) -> String {
        var t = s
        for (i, span) in spans.enumerated().reversed() {
            t = (t as NSString).replacingCharacters(in: span, with: "@\(i)@")
        }
        return t
    }

    /// Ask for a single target at the end and capture its optional item noun
    /// (group 1) and optional storage place (group 2).
    static func target(_ t: String, _ patterns: [String]) -> (body: String, noun: String, place: String)? {
        for p in patterns {
            guard let re = try? NSRegularExpression(pattern: p),
                  let m = re.firstMatch(in: t, range: NSRange(t.startIndex..., in: t)),
                  let whole = Range(m.range, in: t) else { continue }
            func group(_ i: Int) -> String {
                m.numberOfRanges > i && m.range(at: i).location != NSNotFound ? String(t[Range(m.range(at: i), in: t)!]) : ""
            }
            return (String(t[..<whole.lowerBound]), group(1), group(2))
        }
        return nil
    }

    /// Storage places an opening count may name ("the cooler had 40").
    static let place = "(?:freezer|cooler|fridge|walk-in|shelf|rack|bin|display|endcap|cage|bay|stockroom|backroom|pantry|counter|hot case|bakery case|table|tray|bar|kitchen|tote|drawer)"

    // MARK: - Movement balance

    static let cueBefore: [String: String] = [
        "opening": "(?:(?:the |our )?PLACE (?:had|held|started with)|shift opening(?: balance)?|opening stock|opening balance|opening count|opening|we had|had|kicked off with|opened with|began with|started the shift with|started with|started the day with|at open we had)(?: was| of| at)? T(?: this morning| at open| to start)?",
        "received": "(?:received|took delivery of|got in|took in|unloaded|a delivery of|(?:the |a )?(?:[a-z]+ )?truck (?:dropped off|dropped|delivered|brought)) T",
        "sold": "(?:sold|rang up|sold off) T",
        "issued": "(?:comped|issued|used|gave away|sampled) T",
        "discarded": "(?:binned|chucked|tossed|threw out|discarded|wrote off|dumped|scrapped|donated|lost) T",
        "transferredOut": "(?:sent|transferred|moved|shipped) T to (?:the |our )?(?:[a-z]+ )?(?:store|location|shop|site|branch|warehouse|kitchen)",
    ]
    static let cueAfter: [String: String] = [
        "opening": "T (?:at opening|when we opened|at open|to start|on hand at open)",
        "received": "T (?:came in|showed up|arrived|were delivered|were received|got delivered)",
        "sold": "T (?:went through the register|sold|were sold|got sold)",
        "issued": "(?:the last |the other )?T (?:were comped|got comped|went to staff meal|were used|were issued|were sampled)",
        "discarded": "(?:the last |the other )?T (?:were |got )?(?:(?:split open|broken|crushed|spoiled|damaged) and )?(?:binned|chucked|tossed|thrown out|thrown away|discarded|written off|dumped|scrapped|donated|spoiled|lost)(?: at close| at closing| after close)?",
        "transferredOut": "T (?:were |got )?(?:sent|transferred|moved|shipped) to (?:the |our )?(?:[a-z]+ )?(?:store|location|shop|site|branch|warehouse|kitchen)",
    ]
    static let subsetCue = "of (?:those|them|these)"
    static let correctionCue = "(?:no,? (?:wait,? )?|wait,? |sorry,? |actually,? |make that |i mean |correction:? )+"
    static let voidCue = "(?:(?:void|cancel|reverse) (?:that|the) (?:receipt|delivery)|(?:that|the) (?:receipt|delivery) (?:was|got) (?:voided|cancelled|canceled|reversed))"

    static func movement(_ s: String, _ spans: [NSRange], _ values: [Int], _ props: [Proposal]) throws -> Plan {
        let count = props.count
        guard props.filter({ $0.role == "opening" && $0.replaces == nil }).count == 1 else {
            throw Failure("A balance needs exactly one opening quantity.")
        }
        guard !props.contains(where: \.other) else { throw Failure("Ownership does not apply to a movement balance.") }
        guard let (body, noun, targetPlace) = target(tokenized(s, spans), [
            #"\bhow many (?:of the )?([a-z]+) (?:do we have|have we got|should we have) (?:left|on hand|in stock)(?: now)?\?$"#,
            #"\bhow many (?:do we have|have we got|should we have) left(?: now)?\?$"#,
            #"\bhow many(?: (?!are\b)([a-z]+))? (?:are )?(?:left|remaining|on hand|in stock)(?: now)?\?$"#,
            #"\bhow many(?: (?!are\b)([a-z]+))? (?:are|is) (?:left |still )?(?:in|on) the ("# + place + #")\?$"#,
            #"\b(?:what(?:'s| is) (?:the )?)?(?:closing balance|closing count|ending balance|shift close)(?: (?:of|for) ([a-z]+))?\?$"#,
        ]) else { throw Failure("Ask for one remaining balance at the end.") }
        // A place in the target must be the place the opening count was taken.
        if !targetPlace.isEmpty, body.range(of: "\\b" + targetPlace + " (?:had|held|started with) @", options: .regularExpression) == nil {
            throw Failure("The asked place must match the place of the opening count.")
        }
        var ledger = Ledger(text: body, noun: noun)
        // Extra contextual cues require a complete, independently parsed
        // single-item balance. Each cue stays local to its original token.
        let contextCue = s.contains(":") || s.contains(" more") || s.contains(" on ") ||
            s.contains("at midday") || s.contains("at noon") || s.contains("at lunchtime")
        let scoped = contextCue ? InventorySolver.spoken(s) : nil
        let verifiedContext = scoped?.noun == noun && scoped?.roles == props.map(\.role)
        if verifiedContext {
            _ = ledger.consumeOnce("^(?:" + InventorySolver.countStation + "|" + noun + "): ")
            let first = ledger.token(0) + " " + noun
            _ = ledger.rewriteOnce(first + " (?:clipped|hanging|stacked|placed) on (?:the )?(?:" + InventorySolver.countStation + ")\\b", first)
        }
        var effective = values
        var dropped = Set<Int>()

        // Corrections: the replacement must directly follow the value it replaces,
        // keep its role and attributes, and never chain.
        for i in 0..<count {
            guard let j = props[i].replaces else { continue }
            let parent = props[j]
            guard j == i - 1, parent.replaces == nil, !dropped.contains(j),
                  props[i] == Proposal(role: parent.role, other: parent.other, void: parent.void, partOf: parent.partOf, replaces: j)
            else { throw Failure("A correction must replace the value just before it and keep its role.") }
            guard ledger.rewriteOnce(ledger.token(j) + ledger.n + ",? " + correctionCue + ledger.token(i) + ledger.n, ledger.token(j)) else {
                throw Failure("A correction needs an explicit cue directly after the value it replaces.")
            }
            effective[j] = values[i]
            dropped.insert(i)
        }

        // Subsets: an explicit "of those" naming the nearest earlier outflow.
        var childTotals = [Int: Int]()
        for i in 0..<count where props[i].partOf != nil && !dropped.contains(i) {
            let j = props[i].partOf!
            let nearest = (0..<i).last { !dropped.contains($0) && props[$0].partOf == nil }
            guard j == nearest, decrementRoles.contains(props[j].role), decrementRoles.contains(props[i].role),
                  props[i].replaces == nil, !props[i].void else {
                throw Failure("A subset must name the nearest earlier outflow it belongs to.")
            }
            _ = ledger.rewriteOnce("of (?:those|them|these|which),? " + ledger.token(i), ledger.token(i) + " of those")
            guard ledger.rewriteOnce(ledger.token(i) + ledger.n + " " + subsetCue, ledger.token(i)) else {
                throw Failure("A subset needs an explicit reference such as 'of those'.")
            }
            childTotals[j, default: 0] += effective[i]
            guard childTotals[j]! <= effective[j] else { throw Failure("Subset exceeds the quantity it belongs to.") }
        }

        // Voids: one unambiguous receipt and one explicit numberless cue.
        let voided = (0..<count).filter { props[$0].void }
        if !voided.isEmpty {
            guard voided.count == 1, props[voided[0]].role == "received", props[voided[0]].partOf == nil,
                  props.enumerated().filter({ $0.element.role == "received" && !dropped.contains($0.offset) }).count == 1,
                  ledger.consumeOnce(voidCue) else {
                throw Failure("A void must reference exactly one receipt with an explicit cue.")
            }
        }

        // Every remaining quantity needs its own local role cue.
        for i in 0..<count where !dropped.contains(i) {
            let t = ledger.token(i) + ledger.n
            let before = cueBefore[props[i].role]!.replacingOccurrences(of: "PLACE", with: place).replacingOccurrences(of: "T", with: t)
            let after = cueAfter[props[i].role]!.replacingOccurrences(of: "T", with: t)
            if i > 0, verifiedContext {
                let extra = props[i].role == "received" ? "|(?:added|put on|put out|stocked) " + ledger.token(i) + " more(?: " + noun + ")?" : ""
                let event = "(?:" + before + "|" + after + extra + ")"
                let time = "at (?:noon|midday|lunchtime)"
                if ledger.consumeOnce("(?:" + time + ",? (?:we )?)?" + event + "(?: " + time + ")?") { continue }
            }
            guard ledger.consumeOnce(before) || ledger.consumeOnce(after) else {
                throw Failure("No local cue supports \(props[i].role) for q\(i).")
            }
        }
        guard ledger.residue.isEmpty else { throw Failure("Unverified words remain: " + ledger.residue.prefix(40)) }

        func sum(_ roles: Set<String>) -> Int {
            (0..<count).filter { !dropped.contains($0) && props[$0].partOf == nil && !props[$0].void && roles.contains(props[$0].role) }
                .reduce(0) { $0 + effective[$1] }
        }
        let opening = sum(["opening"]), receipts = sum(["received"]), sales = sum(["sold"])
        let losses = sum(["issued", "discarded", "transferredOut"])
        let facts = (0..<count).map { i in
            Fact(span: spans[i], value: values[i], implicit: false, role: props[i].role, owner: "unknown", status: "unknown",
                 partOf: props[i].partOf, correction: props[i].replaces == nil ? nil : "replaceValue",
                 location: nil, event: props[i].void ? "void" : nil)
        }
        return Plan(source: s, scope: "physical", facts: facts, calculate: {
            try InventoryMath.calculate(.shift(opening: opening, receipts: receipts, sales: sales, losses: losses))
        }, unit: noun.isEmpty ? "units" : noun)
    }

    // MARK: - Ownership

    static let thirdParty = "(?:the |a |our )?(?:vendor|supplier|distributor|consignor|brewery|bakery|florist|tenant|neighbor|landlord|(?:client|customer)(?: [a-z]+)?)(?:'s)?"

    static func ownership(_ s: String, _ scope: String, _ spans: [NSRange], _ values: [Int], _ props: [Proposal]) throws -> Plan {
        guard props[0] == Proposal(role: "physical") else { throw Failure("Ownership needs one total count first.") }
        for p in props.dropFirst() {
            guard p == Proposal(role: "physical", other: true, partOf: 0) else {
                throw Failure("Each excluded quantity must be another owner's share of the total.")
            }
        }
        let owned = #"\bhow many(?: (?!do\b|are\b|does\b)([a-z]+))? (?:do we own|are ours|are our own|does the store own)\?$"#
        let physical = #"\bhow many(?: (?!do\b|are\b)([a-z]+))? (?:are there|do we have|are on hand)(?: in total)?\?$"#
        guard let (body, noun, _) = target(tokenized(s, spans), [scope == "owned" ? owned : physical]) else {
            throw Failure("The question must ask for the proposed scope.")
        }
        var ledger = Ledger(text: body, noun: noun)
        guard ledger.consumeOnce("^(?:physical stock(?: is)?|we have|there are|we counted|on hand(?: is)?)? ?" + ledger.token(0) + ledger.n + "(?: on hand| in stock| on the shelf)?") else {
            throw Failure("The total must open the question.")
        }
        var excluded = 0
        for i in props.indices.dropFirst() {
            _ = ledger.rewriteOnce("of (?:those|them|these|which),? " + ledger.token(i), ledger.token(i) + " of those")
            guard ledger.consumeOnce(ledger.token(i) + ledger.n + " " + subsetCue + " (?:belong to|are owned by|are consigned from|are on consignment from|are) " + thirdParty) else {
                throw Failure("An exclusion needs a local third-party ownership cue and 'of those'.")
            }
            excluded += values[i]
        }
        guard excluded <= values[0] else { throw Failure("Excluded stock exceeds the total.") }
        guard ledger.residue.isEmpty else { throw Failure("Unverified words remain: " + ledger.residue.prefix(40)) }
        let facts = (0..<props.count).map { i in
            Fact(span: spans[i], value: values[i], implicit: false, role: "physical", owner: i == 0 ? "unknown" : "other",
                 status: "unknown", partOf: i == 0 ? nil : 0, correction: nil)
        }
        let total = values[0], out = scope == "owned" ? excluded : 0
        return Plan(source: s, scope: scope, facts: facts, calculate: {
            try InventoryMath.calculate(.exclude(total: total, excluded: out))
        }, unit: noun.isEmpty ? "units" : noun)
    }
}
