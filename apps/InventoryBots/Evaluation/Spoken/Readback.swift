import Foundation

/// An offline follow-up to a refusal. No first-turn answer, stock mutation,
/// conversation archive or automatic acceptance. The original Gate stays intact.
enum Readback {
    struct Proposal: Encodable {
        let task: String
        let item: String
        let roles: [String]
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
            guard proposal.item == item, proposal.roles == roles,
                  proposal.task == (roles.first == "containerCount" ? "packs" : "balance") else { return nil }
            let header = proposal.task == "packs" ? ["packs"] : ["activity",proposal.item,proposal.task,"physical"]
            let fields = proposal.roles.enumerated().map { "q\($0.offset):" + $0.element }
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
        guard let reading = packs(body,target) ?? balance(body,target),
              let plan = try? Gate.plan(reading.question), plan.unit == reading.item,
              plan.facts.map(\.value) == values, plan.facts.map(\.role) == reading.roles,
              plan.facts.allSatisfy({ !$0.implicit && $0.partOf == nil && $0.correction == nil }),
              case .computed(let checked) = Gate.practice(reading.question), checked.unit == reading.item,
              !reading.requiresEmpty || checked.value == 0 else { return nil }
        return Draft(marked:marked,question:reading.question,requiresEmpty:reading.requiresEmpty,
                     roles:reading.roles,item:reading.item)
    }
}
