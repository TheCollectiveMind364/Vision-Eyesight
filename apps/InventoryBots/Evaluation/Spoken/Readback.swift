import Foundation

/// An offline follow-up to a refusal. No first-turn answer, stock mutation,
/// conversation archive or automatic acceptance. The original Gate stays intact.
enum Readback {
    struct Proposal: Encodable {
        let task: String
        let item: String
        let roles: [String]
    }

    // Only independent package groups can change order in the review.
    // Movement order is chronological. Bind by source position, never by
    // value (the loose and group counts may have the same value).
    private static func order(_ roles:[String]) -> [Int] {
        roles == ["loose","containerCount","packSize"] ? [1,2,0] : Array(roles.indices)
    }

    struct Draft {
        let marked: String // only insert occurrence markers, preserve number words
        let question: String
        let requiresEmpty: Bool
        let roles: [String]
        let item: String

        var prompt: String {
            let statement = question.components(separatedBy:". How many ")[0]
            return statement + "." + (requiresEmpty ? " The last removal cleared the stock." : "") + " Is that right?"
        }

        fileprivate func validate(_ proposal: Proposal) -> InventoryMath.Result? {
            // Equal totals are insufficient. A donation is not a discard.
            let task = roles.contains("stock") ? "portions" : roles.contains("containerCount") ? "packs" : "balance"
            guard proposal.item == item, proposal.roles == roles, proposal.task == task else { return nil }
            let header = task == "balance" ? ["activity",proposal.item,proposal.task,"physical"] : [task]
            let fields = Readback.order(roles).map { proposal.roles[$0] }.enumerated().map { "q\($0.offset):" + $0.element }
            guard let json = try? JSONEncoder().encode(header + fields),
                  case .number(let checked) = Gate.evaluate(question,path:.both,json:json),
                  case .computed(let independent) = Gate.practice(question),
                  checked.unit == item, independent.unit == item,
                  checked.answer == independent.answer,
                  !requiresEmpty || checked.value == 0 else { return nil }
            return checked
        }
    }

    // Each instance belongs to one practice session. Require the caller to
    // supply its context generation, including on A -> B -> A transitions.
    final class Session {
        struct Review {
            let id: UUID
            let prompt: String
        }
        private var pending: (UUID, Review, InventoryMath.Result)?

        func reset() { pending = nil }

        func offer(_ original: String, labels: Proposal?, generation: UUID) -> Review? {
            reset()
            guard let draft = prepare(original), let labels, let verified = draft.validate(labels) else { return nil }
            let review = Review(id: UUID(), prompt: draft.prompt)
            pending = (generation,review,verified)
            return review
        }

        func reply(_ review: Review, generation: UUID, confirmed: Bool) -> InventoryMath.Result? {
            defer { reset() }
            guard confirmed, let (owner,asked,result) = pending, generation == owner,
                  asked.id == review.id, asked.prompt == review.prompt else { return nil }
            return result
        }
    }

    // Replace only entire amounts. No fuzzy edits, mixed fractions, signs,
    // thousands, decimals or numbers embedded in product names.
    private static func transcript(_ source: String) -> (String,String,[Int])? {
        let number = "(?:[0-9]+|" + InventorySolver.Activity.numberPattern + ")"
        let pattern = #"\b(?:half a dozen|a half[- ]dozen|half-dozen|a dozen|"# + number + #"(?: dozen)?)\b"#
        guard let re = try? NSRegularExpression(pattern:pattern) else { return nil }
        let text = source as NSString
        var values = [Int](), digits = "", marked = "", start = 0
        for match in re.matches(in:source,range:NSRange(location:0,length:text.length)) {
            let part = text.substring(with:match.range)
            let value: Int
            switch part {
            case "a dozen": value = 12
            case "half a dozen", "a half dozen", "a half-dozen", "half-dozen": value = 6
            default:
                let dozen = part.hasSuffix(" dozen")
                let raw = dozen ? String(part.dropLast(6)) : part
                guard !(raw.hasPrefix("0") && raw.count > 1),
                      let n = InventorySolver.Activity.integer(raw), n <= 1_000_000 else { return nil }
                value = n * (dozen ? 12 : 1)
            }
            guard value <= 1_000_000 else { return nil }
            let gap = text.substring(with:NSRange(location:start,length:match.range.location-start))
            digits += gap + String(value)
            marked += gap + "[q\(values.count):" + part + "]"
            values.append(value)
            start = NSMaxRange(match.range)
        }
        digits += text.substring(from:start)
        guard (2...6).contains(values.count), let spans = try? Gate.index(digits),
              spans.map({ (digits as NSString).substring(with:$0) }) == values.map(String.init),
              InventorySolver.ambiguousContents(digits) == nil else { return nil }
        return (digits,marked + text.substring(from:start),values)
    }

    // An anchored match must consume the entire clause. An absent optional
    // capture is empty. Callers never accept an arbitrary tail.
    private static func match(_ pattern: String, _ text: String) -> [String]? {
        guard let re = try? NSRegularExpression(pattern:"^(?:" + pattern + #")\z"#),
              let m = re.firstMatch(in:text,range:NSRange(text.startIndex...,in:text)) else { return nil }
        return (1..<m.numberOfRanges).map {
            let r = m.range(at:$0)
            return r.location == NSNotFound ? "" : (text as NSString).substring(with:r)
        }
    }

    private struct Reading {
        let question: String
        let item: String
        let roles: [String]
        var requiresEmpty = false
    }

    private static func packs(_ body: String, _ target: String) -> Reading? {
        let start = #"(?:i've got |we've got |i have |we have |i counted |i found )?(\d+) (?:full |unopened )?(cases|boxes|cartons|crates|trays|packs) "#
        let size = #"(?:of (\d+)(?: ([a-z]+))?|with (\d+) ([a-z]+) (?:each|apiece))"#
        let loose = #" (?:and|plus) (\d+) loose ([a-z]+)"#
        guard let m = match(start + size + loose,body),
              InventorySolver.Activity.words.contains(m[7]),
              (m[3].isEmpty || m[3] == m[7]), (m[5].isEmpty || m[5] == m[7]),
              match("how many " + m[7] + "(?: in all| total| do (?:we|i) have)?",target) != nil else { return nil }
        let capacity = m[2].isEmpty ? m[4] : m[2]
        guard capacity != "0", m[0] != "0" else { return nil }
        return Reading(question:"\(m[0]) \(m[1]) of \(capacity) plus \(m[6]) loose \(m[7]). How many \(m[7])?",
                       item:m[7],roles:["containerCount","packSize","loose"])
    }

    private static let verbs: [String:(String,String)] = [
        "sold":("sold","sold"), "received":("received","received"), "got":("received","received"),
        "used":("issued","used"), "shipped":("transferredOut","shipped"), "donated":("donated","donated"),
        "tossed":("discarded","tossed"), "binned":("discarded","tossed"),
        "broke":("discarded","tossed"), "discarded":("discarded","tossed"),
        "threw away":("discarded","tossed")
    ]

    private static func balance(_ body: String, _ target: String) -> Reading? {
        guard let separator = try? NSRegularExpression(pattern:#"(?:[.,;] (?:(?:and |then )?)| (?:and |then ))"#) else { return nil }
        let pieces = separator.stringByReplacingMatches(in:body,range:NSRange(body.startIndex...,in:body),
                                                        withTemplate:"|").components(separatedBy:"|")
        guard !body.contains("|"), (2...6).contains(pieces.count) else { return nil }
        let initial = #"(?:(?:we |i )?(?:started with|opened with|made|prepped|baked|counted) )(\d+) ([a-z]+)"#
        let timed = #"(?:(?:we had|i had|there were) )?(\d+) ([a-z]+) (?:at open|to start|at the start|when i got here)"#
        guard let first = match(initial,pieces[0]) ?? match(timed,pieces[0]),
              InventorySolver.Activity.words.contains(first[1]) else { return nil }
        let item = first[1]
        guard ["what's left","what is left","anything left","any left","what remains"].contains(target) ||
                match("how many " + item + " (?:are left|remain|do (?:we|i) have left)",target) != nil else { return nil }
        var text = "We started with \(first[0]) \(item)"
        var roles = ["opening"]
        var empty = false
        for clause in pieces.dropFirst() {
            guard !empty, let m = match(#"(?:(?:we|i) )?([a-z]+|threw away) (the last |the remaining )?(\d+)(?: ([a-z]+))?"#,clause),
                  let (role,verb) = verbs[m[0]], !roles.contains(role),
                  m[3].isEmpty || m[3] == item || (m[0] == "got" && m[3] == "more") else { return nil }
            empty = !m[1].isEmpty
            guard !(empty && (role == "received" || m[2] == "0")), m[0] != "got" || m[3] == "more" else { return nil }
            text += ", \(verb) \(m[2])"
            roles.append(role)
        }
        return Reading(question:text + ". How many \(item) are left?",item:item,roles:roles,requiresEmpty:empty)
    }

    private static func amountsAgree(_ plan:Gate.Plan, reading:Reading, values:[Int], source:String) -> Bool {
        if reading.roles.contains("stock") {
            // Measured facts hold scaled integers. Check the unscaled literals
            // at their verified spans, before the calculator's conversions.
            guard plan.scope == "portions", !source.contains("dozen") else { return false }
            return plan.facts.map { (plan.source as NSString).substring(with:$0.span) } == values.map(String.init)
        }
        return plan.facts.map(\.value) == order(reading.roles).map { values[$0] }
    }

    static func prepare(_ input: String) -> Draft? {
        // Do not second-guess an existing plan, parser disagreement or a
        // model failure. A new reading is only a proposed follow-up.
        guard let source = try? Gate.normalize(input), InventorySolver.ambiguousContents(source) == nil,
              (try? Gate.plan(source)) == nil, let (digits,marked,values) = transcript(source) else { return nil }
        if case .computed = InventorySolver.solve(source) { return nil }
        let halves = digits.components(separatedBy:"?")
        guard halves.count == 2 else { return nil }
        let body: String, target: String
        if halves[1].isEmpty, let split = halves[0].range(of:". ",options:.backwards) {
            body = String(halves[0][..<split.lowerBound])
            target = String(halves[0][split.upperBound...])
        } else if halves[1].hasPrefix(" "), halves[1].hasSuffix(".") {
            target = halves[0]
            body = String(halves[1].dropFirst().dropLast())
        } else { return nil }
        guard let reading = packs(body,target) ?? balance(body,target) ?? compose(body,target),
              let plan = try? Gate.plan(reading.question), plan.unit == reading.item,
              reading.roles.count == values.count,
              amountsAgree(plan,reading:reading,values:values,source:source),
              plan.facts.map(\.role) == order(reading.roles).map({ reading.roles[$0] }),
              plan.facts.allSatisfy({ !$0.implicit && $0.partOf == nil && $0.correction == nil }),
              case .computed(let checked) = Gate.practice(reading.question), checked.unit == reading.item,
              !reading.requiresEmpty || checked.value == 0 else { return nil }
        return Draft(marked:marked,question:reading.question,requiresEmpty:reading.requiresEmpty,
                     roles:reading.roles,item:reading.item)
    }
}

// Compose a count from local evidence. Recognize a target, then one
// predicate per movement or a pair of independent stock groups. Every
// consumed word belongs to one typed fragment. No free text or stop list.
private extension Readback {
    struct Piece {
        var words: ArraySlice<String>
        init(_ text: String) { words = text.split(separator:" ").map(String.init)[...] }

        var done: Bool { words.isEmpty }
        @discardableResult
        mutating func consume(_ options: [String]) -> Bool {
            for phrase in options {
                let parts = phrase.split(separator:" ").map(String.init)
                guard !parts.isEmpty, words.starts(with:parts) else { continue }
                words = words.dropFirst(parts.count)
                return true
            }
            return false
        }
        mutating func number() -> String? {
            guard let n = words.first, n.allSatisfy(\.isNumber) else { return nil }
            words = words.dropFirst()
            return n
        }
        mutating func noun() -> String? {
            guard let word = words.first, InventorySolver.Activity.words.contains(word) else { return nil }
            words = words.dropFirst()
            return word
        }
    }

    // Reuse the app's lexicon for both active and passive descriptions.
    // Nothing in this dictionary is an entire question.
    static let actions: [(String,[String],[String])] = InventorySolver.Activity.actions.map { action in
        func terms(_ text:String) -> [String] {
            text.components(separatedBy:"|").sorted { $0.count > $1.count }
        }
        let prefix = terms(action.1) + (action.0 == .opening ? ["counted"] : [])
        return (action.0.rawValue,prefix,terms(action.2))
    }
    static let canonical = ["sold":"sold","received":"received","issued":"used",
                            "discarded":"tossed","donated":"donated","transferredOut":"shipped"]

    struct Event {
        let role: String
        let count: String
        let noun: String?
        let last: Bool
    }

    static func event(_ fragment:Piece, first:Bool) -> Event? {
        var start = fragment
        if first { start.consume(["this morning","at the start","at opening","at open"]) }
        var candidates = [Event]()
        for (role,before,after) in actions where (role == "opening") == first {
            for active in [true,false] {
                var piece = start
                if active {
                    piece.consume(["i","we"])
                    guard piece.consume(before) else { continue }
                }
                let last = piece.consume(["the last","the remaining"])
                guard let value = piece.number(),
                      !last || (!first && role != "received" && value != "0") else { continue }
                let item = piece.noun()
                if !active {
                    let passive = after + after.filter { $0.hasPrefix("were ") }.map { "got " + $0.dropFirst(5) }
                    guard piece.consume(passive) else { continue }
                }
                if first { piece.consume(["this morning"]) }
                guard piece.done else { continue }
                candidates.append(.init(role:role,count:value,noun:item,last:last))
            }
        }
        return candidates.count == 1 ? candidates[0] : nil
    }

    static func requested(_ target:String, item:String, grouped:Bool) -> Bool {
        var ask = Piece(target)
        if !grouped && ask.consume(["what's left","what is left","what remains","anything left","any left",
                                    "what's the balance","what is the balance"]) { return ask.done }
        guard ask.consume(["how many"]) else { return false }
        let named = ask.consume([item])
        if grouped {
            guard named else { return false }
            ask.consume(["is that","in total","in all","altogether","total","do we have","do i have","are there"])
        } else if !ask.consume(["do we have left","do i have left","are left","remain","are remaining",
                                "do we have now","do i have now"]) { return false }
        return ask.done
    }

    private static func groups(_ pieces:[Piece], heading:String?, target:String) -> Reading? {
        guard pieces.count == 2 else { return nil }
        let containers = ["cases","boxes","cartons","crates","trays","packs"]
        for packed in [0,1] {
            var group = pieces[packed], individual = pieces[1-packed]
            let observations = ["i counted","we counted","we have","i have","we've got","i've got","i found","we found"]
            group.consume(observations)
            individual.consume(observations)
            guard let count = group.number(), count != "0" else { continue }
            group.consume(["full","sealed","unopened"])
            guard let unit = group.words.first, containers.contains(unit), group.consume([unit]) else { continue }
            let of = group.consume(["of"])
            guard of || group.consume(["with","containing","holding"]),
                  let size = group.number(), size != "0" else { continue }
            let contents = group.noun()
            if !of && !group.consume(["each","apiece","in each"]) { continue }
            guard group.done else { continue }
            individual.consume(["another"])
            guard let extra = individual.number() else { continue }
            let looseItem: String?
            if individual.consume(["singles"]) { looseItem = nil }
            else if individual.consume(["loose","single","extra","individual"]) { looseItem = individual.noun() }
            else {
                guard let noun = individual.noun(), individual.consume(["loose"]) else { continue }
                looseItem = noun
            }
            let names = Set([heading,contents,looseItem].compactMap { $0 })
            guard individual.done, names.count == 1, let item = names.first,
                  requested(target,item:item,grouped:true) else { continue }
            let roles = packed == 0 ? ["containerCount","packSize","loose"] : ["loose","containerCount","packSize"]
            return Reading(question:"\(count) \(unit) of \(size) plus \(extra) loose \(item). How many \(item)?",
                           item:item,roles:roles)
        }
        return nil
    }

    private static func compose(_ raw:String, _ target:String) -> Reading? {
        // Never absorb decimal points, number separators, or unrecognized punctuation.
        guard !raw.contains("|"), let re = try? NSRegularExpression(
            pattern:#"(?:[.,;] (?:(?:and then|and|then|plus) )?| (?:and then|and|then|plus) )"#) else { return nil }
        var body = raw, heading:String?
        if let colon = raw.range(of:": ") {
            let name = String(raw[..<colon.lowerBound])
            guard InventorySolver.Activity.words.contains(name) else { return nil }
            heading = name
            body = String(raw[colon.upperBound...])
        }
        let pieces = re.stringByReplacingMatches(in:body,range:NSRange(body.startIndex...,in:body),
                                                    withTemplate:"|").components(separatedBy:"|").map(Piece.init)
        guard (2...6).contains(pieces.count), !pieces.contains(where:\.done) else { return nil }
        if heading == nil, let measured = portions(pieces,target:target) { return measured }
        if let reading = groups(pieces,heading:heading,target:target) { return reading }
        guard let opening = event(pieces[0],first:true), let item = opening.noun ?? heading,
              heading == nil || heading == item, requested(target,item:item,grouped:false) else { return nil }
        var question = "We started with \(opening.count) \(item)"
        var roles = [opening.role], empty = false
        for part in pieces.dropFirst() {
            guard !empty, let movement = event(part,first:false),
                  movement.noun == nil || movement.noun == item,
                  !roles.contains(movement.role), let verb = canonical[movement.role] else { return nil }
            roles.append(movement.role)
            question += ", \(verb) \(movement.count)"
            empty = movement.last
        }
        if roles.contains("sold") && (roles.contains("transferredOut") || body.contains("served")) { return nil }
        return Reading(question:question + ". How many \(item) are left?",item:item,roles:roles,requiresEmpty:empty)
    }

    // A measured supply and the rate for one serving can appear in either
    // order. Preserve the material on BOTH facts. InventoryMath and Gate
    // own conversion, limits, supported materials and rounding.
    struct Measure {
        let value: String
        let unit: String
        let material: String
        let per: String?
    }

    static let units = ["kg":"kg","kilograms":"kg","kilogram":"kg",
                        "g":"g","grams":"g","gram":"g",
                        "lb":"lb","lbs":"lb","pounds":"lb","pound":"lb",
                        "ml":"ml","milliliters":"ml","milliliter":"ml"]

    static func measure(_ fragment: Piece, item:String) -> Measure? {
        var part = fragment
        let each = "each " + item
        var per = false
        if part.consume([each,"every " + item]) {
            guard part.consume(["takes","requires","uses","needs"]) else { return nil }
            per = true
        } else if part.consume(["for " + each,"for every " + item]) {
            guard part.consume(["i need","we need","i use","we use","it takes"]) else { return nil }
            per = true
        }
        let rateVerb = !per && part.consume(["i use","we use","it takes","i need","we need"])
        let stockVerb = !per && !rateVerb && part.consume(["we have","i have","i've got","we've got","there is","there's"])
        guard let n = part.number(), let raw = part.words.first, let unit = units[raw] else { return nil }
        part.words = part.words.dropFirst()
        part.consume(["of"])
        guard let material = part.words.first, material.allSatisfy(\.isLetter) else { return nil }
        part.words = part.words.dropFirst()
        if !per {
            if !stockVerb && part.consume(["per " + item,"for " + each,"for every " + item]) {
                per = true
            } else {
                guard !rateVerb else { return nil }
                let inStock = part.consume(["in stock","on hand","available"])
                guard stockVerb || inStock else { return nil }
            }
        }
        guard part.done else { return nil }
        return .init(value:n,unit:unit,material:material,per:per ? item : nil)
    }

    private static func portions(_ pieces:[Piece], target:String) -> Reading? {
        var request = Piece(target)
        guard pieces.count == 2, request.consume(["how many"]),
              request.consume(["full","whole","complete"]), let plural = request.noun(),
              ["plates","cups","bowls","portions","servings","tubs","bags"].contains(plural) else { return nil }
        if !request.done {
            guard request.consume(["can we","can i","will that","does that"]),
                  request.consume(["serve","make","get","fill","pack","yield"]), request.done else { return nil }
        }
        let name = String(plural.dropLast())
        guard let a = measure(pieces[0],item:name), let b = measure(pieces[1],item:name),
              a.material == b.material, (a.per == nil) != (b.per == nil) else { return nil }
        let facts = [a,b].map { fact in
            let clause = fact.per.map { "Each \($0) uses" } ?? "We have"
            return "\(clause) \(fact.value) \(fact.unit) of \(fact.material)"
        }
        let order = [a,b].map { $0.per == nil ? "stock" : "portion" }
        return Reading(question:facts.joined(separator:". ") + ". How many full \(plural)?",item:plural,roles:order)
    }
}
