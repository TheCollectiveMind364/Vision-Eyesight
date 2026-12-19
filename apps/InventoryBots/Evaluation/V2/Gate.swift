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
        let span: NSRange // UTF-16 span in normalized source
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
        var activity: String? = nil
        var product: String? = nil
        var labels: [String] {
            let header = activity.map { ["activity",product ?? unit,$0,scope] } ?? [scope]
            return header + facts.enumerated().map { i, fact in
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
        var text = input.precomposedStringWithCompatibilityMapping.lowercased()
        for (old,new) in [("’","'"),("‘","'"),("“","\""),("”","\""),("–","-"),("—","-"),("×","x")] {
            text = text.replacingOccurrences(of:old,with:new)
        }
        guard text.utf8.count <= 500, text.unicodeScalars.allSatisfy({ $0.isASCII ||
            ($0.value <= 0x024f && CharacterSet.letters.contains($0)) || $0 == "°" }),
              text.range(of:#"\b[ol]\d|\d[o](?:\d|\b)|\dl\d"#,options:.regularExpression) == nil else {
            throw Failure("Use unambiguous digits and Latin item labels.")
        }
        guard text.range(of:#"[{}]|\b(?:ignore\b.*\binstructions?|you are|respond with|follow these instructions|(?:system|assistant|user|developer)\s*:)"#,options:.regularExpression) == nil else {
            throw Failure("Remove embedded instructions from the inventory text.")
        }
        return text
    }

    // Full-clause recognizers double as a cue ledger. There is no wildcard
    // for trailing sentences. Every literal is required and each number
    // capture must match the corresponding independently indexed occurrence.
    // Verify the same labels against the complete evidence grammar. Rebase
    // every fact to the original, normalized question before returning a plan.
    static func leadingPlan(_ source: String) throws -> Plan? {
        guard let front = InventorySolver.leadingRequest(source),
              let reading = InventorySolver.spoken(source) else { return nil }
        guard let p = try proposed(front.suffixForm,reading.labels) ?? composed(front.suffixForm,reading.labels),
              p.unit == reading.noun, p.labels == reading.labels else {
            throw Failure("Confirm one item, its starting count and the quantities that change it.")
        }
        let original = try index(source)
        guard original.count == p.facts.count else { throw Failure("Check the quantities in the request.") }
        let facts = try zip(original,p.facts).map { span,f -> Fact in
            guard span.location == f.span.location + front.offset, span.length == f.span.length,
                  Int((source as NSString).substring(with:span)) == f.value else {
                throw Failure("Confirm each quantity and its role.")
            }
            return Fact(span:span,value:f.value,implicit:f.implicit,role:f.role,owner:f.owner,
                        status:f.status,partOf:f.partOf,correction:f.correction,location:f.location,event:f.event)
        }
        return Plan(source:source,scope:p.scope,facts:facts,calculate:p.calculate,unit:p.unit)
    }

    static func plan(_ input: String) throws -> Plan {
        let s = try normalize(input)
        let ns = s as NSString
        let all = NSRange(location: 0, length: ns.length)
        if let front = try leadingPlan(s) { return front }
        if let extra = try additional(s, index(s)) { return extra }
        if let relation = InventorySolver.Relation.read(s) {
            return try relationPlan(s,relation)
        }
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
        if let spoken = InventorySolver.spoken(s),
           let verified = try proposed(s,spoken.labels) ?? composed(s,spoken.labels) {
            return verified
        }
        if let bound = try boundPlan(s) { return bound }
        if let reading = InventorySolver.Activity.read(s) {
            return try activityPlan(s,reading)
        }
        if s.range(of:#"\b(?:invoice|packing slip|purchase order)\b"#,options:.regularExpression) != nil,
           s.range(of:#"\bhow many [a-z]+ (?:actually )?(?:arrived|were delivered|were received)\?$"#,options:.regularExpression) != nil {
            throw Failure("What was the full physical count at receiving? Paperwork alone cannot confirm arrivals.")
        }
        let objections = [
            (#"\b(?:twice|same shelf|duplicate)\b"#, duplicateCountQuestion(s) ?? "Confirm a single count without duplicate observations."),
            (#"\b(?:cancelled|canceled|voided)\b"#, "Confirm active allocations and overlap after cancellation."),
            (#"\b(?:belongs?|consigned|other store|vendor)\b"#, "Confirm which quantities belong to this store."),
            (#"\b(?:sold out|depleted)\b"#, "Confirm remaining stock after depletion."),
            (#"\b(?:returned|returns)\b"#, "Confirm whether returns are included in the closing stock."),
            (#"\b(?:in transit|on the truck)\b"#, "Confirm the quantity actually received at this location."),
            (#"\b(?:open|opened(?! with\b))\b"#, openContainerQuestion(s) ?? "Confirm full containers separately from the open remainder."),
            (#"\b(?:actually|corrected|instead)\b"#, "Confirm the corrected quantity and its target."),
            (#"\bhow many (?:cases|packs|cartons)\b"#, "Confirm whether to count containers or individual items.")
        ]
        for (pattern, reason) in objections where s.range(of: pattern, options: .regularExpression) != nil {
            throw Failure(reason)
        }
        throw Failure(diagnose(s) ?? "Confirm scope, relationships and quantities. Unverified clause or cue.")
    }

    // Bind proposal IDs to local evidence. Only consumed phrases and a
    // small connector vocabulary may remain before the explicit count target.
    static func proposed(_ s:String, _ labels:[String]) throws -> Plan? {
        guard labels.first == "physical", labels.count == 4 else { return nil }
        let spans = try index(s)
        guard spans.count == 3 else { return nil }
        let ns = s as NSString
        var remaining = s
        var facts = [Fact]()
        var values = [String:Int]()
        for (i,span) in spans.enumerated().reversed() {
            let prefix = "q\(i):"
            guard labels[i+1].hasPrefix(prefix), let n = Int(ns.substring(with:span)), n <= 1_000_000 else { return nil }
            let role = String(labels[i+1].dropFirst(prefix.count))
            guard ["containerCount","packSize","loose"].contains(role), values[role] == nil else { return nil }
            values[role] = n
            facts.insert(Fact(span:span,value:n,implicit:false,role:role,owner:"unknown",status:"unknown",partOf:nil,correction:nil),at:0)
            remaining = (remaining as NSString).replacingCharacters(in:span,with:"@"+role)
        }
        if remaining.contains(" outside ") {
            guard !s.contains("@"), labels == ["physical","q0:containerCount","q1:packSize","q2:loose"],
                  let end = remaining.range(of:". "),
                  let marker = remaining.range(of:"@packSize "),
                  marker.upperBound < end.lowerBound,
                  let noun = remaining[marker.upperBound..<end.lowerBound].split(separator:" ").first,
                  InventorySolver.outsideItem(String(noun),target:String(remaining[end.upperBound...])) else { return nil }
            let body = String(remaining[..<end.lowerBound])
            let pattern = #"^(?:i counted |there are |we have )?@containerCount (?:full|sealed) (boxes|cases|cartons|packs) (?:with|of) @packSize "# +
                noun + #" (?:plus|and) (?:another )?@loose "# + noun + #" outside (?:the|those) \1$"#
            guard body.range(of:pattern,options:.regularExpression) != nil else { return nil }
            return Plan(source:s,scope:"physical",facts:facts,calculate:{
                try InventoryMath.calculate(.packed(containers:facts[0].value,size:facts[1].value,loose:facts[2].value))
            },unit:String(noun))
        }
        // Additional counted items require one explicit noun in the stock
        // statement, an identical target and a complete, ordered phrase.
        if !s.contains("@"), labels == ["physical","q0:containerCount","q1:packSize","q2:loose"],
           let match = remaining.range(of:#"\bhow many [a-z]+\b"#,options:.regularExpression) {
            let item = String(remaining[match].dropFirst("how many ".count))
            if !["cans","jars","bottles","bars","units"].contains(item),
               InventorySolver.countedProducts.split(separator:"|").contains(Substring(item)) {
                let prefix = #"^(?:(?:we have|there are|i counted|we've got|i've got) )?@containerCount (?:full |sealed )?"#
                let target = #"[.;,] how many "# + item + #"(?: do we have(?: in all)?| in all| have we got| are there)?\?$"#
                let singles = #" (?:and|plus) @loose (?:loose|singles|(?:loose|individual|single) "# + item + ")"
                for (group,one) in [("cases","case"),("boxes","box"),("packs","pack"),("cartons","carton")] {
                    let size = group + #" (?:of|with) @packSize "# + item
                    let rate = group + #",? @packSize "# + item + " (?:each|per " + one + "|a " + one + ")"
                    let unnamed = group + #" (?:of|with) @packSize (?:and|plus) @loose (?:loose|individual|single) "# + item
                    let phrase = prefix + "(?:(?:" + size + "|" + rate + ")" + singles + "|" + unnamed + ")" + target
                    if remaining.range(of:phrase,options:.regularExpression) != nil {
                        return Plan(source:s,scope:"physical",facts:facts,calculate:{
                            try InventoryMath.calculate(.packed(containers:facts[0].value,size:facts[1].value,loose:facts[2].value))
                        },unit:item)
                    }
                }
                return nil
            }
        }
        guard !s.contains("@"), s.range(of:#"[.,]\d"#,options:.regularExpression) == nil,
              let target = remaining.range(of:#"\b(?:how many|total) (cans|bottles|jars|units|bars)(?: do we have(?: in all)?| have we got| are there| in all)?\?$"#,options:.regularExpression) else { return nil }
        let unit = remaining[target].split(separator:" ").map{String($0).replacingOccurrences(of:"?",with:"")}.first{["cans","bottles","jars","units","bars"].contains($0)}!
        var body = String(remaining[..<target.lowerBound])
        func consume(_ pattern:String) -> Bool {
            guard let r = body.range(of:pattern,options:.regularExpression) else { return false }
            body.replaceSubrange(r,with:" ")
            return true
        }
        guard consume("@loose (?:loose|individual|single) "+unit+"\\b") || consume("@loose singles?\\b") || consume("@loose loose\\b") else { return nil }
        for kind in ["case","pack","carton","box"] {
            let plural = kind == "box" ? "boxes" : kind+"s"
            let compound = consume("@containerCount (?:full |sealed )?@packSize[- ]"+unit.dropLast()+" "+plural+"\\b")
            if !compound {
                guard consume("@containerCount (?:full |sealed )?"+plural+"\\b") else { continue }
                guard consume("(?:of|with) @packSize(?: "+unit+")?\\b") ||
                      consume("@packSize "+unit+" (?:per "+kind+"|a "+kind+"|each)\\b") else { return nil }
            }
            let residue = body.replacingOccurrences(of:#"\b(?:we've got|we have|i counted|i've got|there are|and|plus|also)\b|[ ,.]"#,with:"",options:.regularExpression)
            guard residue.isEmpty else { return nil }
            return Plan(source:s,scope:"physical",facts:facts,calculate:{
                try InventoryMath.calculate(.packed(containers:values["containerCount"]!,size:values["packSize"]!,loose:values["loose"]!))
            },unit:unit)
        }
        return nil
    }

    // Practice only. Hold at most one verified prompt for the immediately
    // following reply. Never search history or carry context across bots.
    struct PracticeConversation {
        private enum Pending {
            case timing(String)
            case fullContainers(String)
            case sale(String,String)
        }
        private var last: (String, Pending)?
        mutating func reset() { last = nil }

        private static func saleUpdate(_ s:String) -> Bool {
            ["sorry","i mean","make that","actually","correction"].contains { s.hasPrefix($0) }
        }

        mutating func answer(_ input:String, bot:String) -> InventorySolver.Decision {
            let pending = last
            reset()
            let restate = InventorySolver.Decision.clarify("Please restate the full and open counts with the item and pack size.")
            let awaitingFull: Bool
            if case let (previousBot,.fullContainers)? = pending, previousBot == bot {
                awaitingFull = true
            } else { awaitingFull = false }
            guard let s = try? Gate.normalize(input) else {
                return awaitingFull ? restate : Gate.practice(input)
            }
            if let (previousBot,question) = pending, previousBot == bot {
                switch question {
                case .fullContainers(let original):
                    let combined = original + " " + s
                    if let request = try? InventorySolver.lotRequest(combined),
                       case .partialGroup(confirmed:true) = request.kind {
                        return Gate.practice(combined)
                    }
                case .timing(let original):
                    if s.hasPrefix("before ") || s.hasPrefix("it was empty ") {
                        return Gate.practice(original + " " + s)
                    }
                case .sale(let original,let noun):
                    if Self.saleUpdate(s) {
                        let ns = s as NSString
                        // "Not N" must point to the previous sale, never the opening count.
                        let marker = #"(?:sorry,?|i mean,?|make that|actually,?|correction[:,]?) "#
                        let patterns = [
                            marker + #"(?:we )?sold (\d+)(?: "# + noun + #")?"#,
                            marker + #"(?:it was )?(\d+) "# + noun + #" (?:were )?sold"#,
                            marker + #"sales were (\d+)(?: "# + noun + #")?"#
                        ]
                        for pattern in patterns {
                            guard let re = try? NSRegularExpression(pattern:"^" + pattern + #"(?:,? not (\d+))?\.?\z"#),
                                  let m = re.firstMatch(in:s,range:NSRange(location:0,length:ns.length)),
                                  let split = original.range(of:". how many ") else { continue }
                            let body = String(original[..<split.lowerBound])
                            if m.range(at:2).location != NSNotFound {
                                let old = ns.substring(with:m.range(at:2))
                                guard body.hasSuffix(" sold " + old) else {
                                    return .clarify("The prior sale differs from the one you corrected. Confirm both sale counts.")
                                }
                            }
                            let revised = body + ", sorry, " + ns.substring(with:m.range(at:1)) + original[split.lowerBound...]
                            return Gate.practice(String(revised))
                        }
                        return .clarify("Restate the opening count and corrected sales for the same item.")
                    }
                }
            }
            if s.range(of:#"^(?:the (?:others|rest|other [a-z0-9]+(?: [a-z]+)?) are full\b|[a-z0-9]+ full (?:cases|boxes|trays|cartons|crates|packs)\.?\z)"#,options:.regularExpression) != nil {
                return restate
            }
            // Never pass an orphaned reply to the language model with older history.
            if s.hasPrefix("before the first") || s.hasPrefix("before the second") ||
               s.hasPrefix("it was empty before") || (Self.saleUpdate(s) && (s.contains("sold") || s.contains("sales"))) {
                return .clarify("Please restate the item and counts together with this update.")
            }
            let decision = Gate.practice(input)
            // A nonnumeric, qualified reply must never reach free-form chat
            // along with the preceding count. A fresh verified question can proceed.
            if awaitingFull, case .unsupported = decision { return restate }
            if case .clarify(_,let reason) = decision, reason == InventorySolver.fullQuestion {
                last = (bot,.fullContainers(s))
            } else if case .clarify(_,let reason) = decision, reason == InventorySolver.timingQuestion {
                last = (bot,.timing(s))
            } else if case .computed(let r) = decision,
                      s.range(of:#"^we (?:had|opened with|began with) \d+ ([a-z]+) and sold \d+\. how many \1 are left\?\z"#,options:.regularExpression) != nil {
                last = (bot,.sale(s,r.unit))
            }
            return decision
        }
    }

    // App entry point. Never fall through to a chat-generated answer for
    // a rejected count. Keep ordinary nonnumeric chat available.
    static func practice(_ input: String) -> InventorySolver.Decision {
        if !input.contains(where: \.isNumber), case .unsupported = InventorySolver.solve(input) {
            return .unsupported
        }
        switch evaluate(input, path:.parser, json:nil) {
        case .number(let r): return .computed(r)
        case .clarify(let kind, let reason):
            return .clarify(kind:kind == .parseMiss ? .parseMiss : .safetyObjection, reason)
        }
    }

    // Only the evaluation runner records aggregate terminal stages. No text,
    // raw proposals or identifiers in telemetry. Stages never affect decisions.
    enum Stage: String, CaseIterable {
        case input, evidence, parserVeto, modelUnavailable, modelMismatch
        case arithmetic, disagreement, parserMiss, computed
    }

    static func evaluate(_ input: String, path: Path, json: Data?) -> Verdict {
        var stage = Stage.input
        return evaluate(input,path:path,json:json,stage:&stage)
    }

    static func evaluate(_ input: String, path: Path, json: Data?, stage: inout Stage) -> Verdict {
        stage = .input
        do {
            let source = try normalize(input)
            stage = .evidence
            if let reason = InventorySolver.ambiguousContents(source) { return .stop(reason) }
            let proposal = json.flatMap { try? JSONDecoder().decode([String].self,from:$0) }
            let p: Plan
            // Compose.swift adds movement and ownership families after the pack family.
            if path != .parser, let labels = proposal, labels.first == "activity" {
                // A structured reading has no fallback to a less restrictive
                // interpretation. Every role must bind at its own source span.
                guard let json, json.count <= 4096, (6...16).contains(labels.count) else {
                    return .stop("Check the item, operation and quantity labels.")
                }
                guard let reading = InventorySolver.Activity.read(source,proposed:Array(labels.dropFirst(4))) else {
                    if InventorySolver.Activity.read(source) != nil {
                        stage = .modelMismatch
                        return .stop("Check the direction of each movement and any correction.")
                    }
                    // Keep specific missing-fact and conflict reasons from the host.
                    _ = try plan(source)
                    return .stop("Confirm the item, starting count and movements.")
                }
                p = try activityPlan(source,reading)
            } else if path != .parser, let front = try leadingPlan(source) {
                p = front
            } else if path != .parser, let labels = proposal, let verified = try proposed(source,labels) ?? composed(source,labels) {
                p = verified
            } else { p = try plan(source) }
            stage = .parserVeto
            let parser: InventorySolver.Decision = path == .model ? .unsupported : InventorySolver.solve(p.source)
            // Only a classified wording miss can yield to a verified proposal.
            if case .clarify(.safetyObjection, let reason) = parser { return .stop(reason) }
            if path != .parser {
                stage = .modelUnavailable
                guard let json else { return .stop("On-device model inference failed. No interpretation available.") }
                stage = .modelMismatch
                guard json.count <= 4096,
                      let labels = try? JSONDecoder().decode([String].self, from: json),
                      labels == p.labels else { return .stop("Missing, conflicting or unverified model evidence.") }
            }
            stage = .arithmetic
            let result = try p.calculate()
            var verified = result
            verified.unit = p.unit
            if path != .model {
                switch parser {
                case .computed(let other):
                    stage = .disagreement
                    guard verified.answer == other.answer, unitsAgree(verified.unit, other.unit) else {
                        return .stop("Parser and evidence disagree.")
                    }
                case .unsupported, .clarify(.parseMiss, _):
                    stage = .parserMiss
                    if path == .parser { return .clarify(kind: .parseMiss, reason: "Parser cannot bind this wording.") }
                case .clarify(.safetyObjection, let reason): return .stop(reason)
                }
            }
            verified = .init(value: verified.value,
                equation: p.source + " | " + p.labels.joined(separator: ", ") + " | " + verified.equation,
                unit: verified.unit, divisor: verified.divisor)
            stage = .computed
            return .number(verified)
        } catch let failure as Failure { return .stop(failure.reason) }
        catch { return .stop("Check stock limits and arithmetic constraints.") }
    }
}
