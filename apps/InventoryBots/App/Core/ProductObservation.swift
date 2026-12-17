import Foundation

/// Transient evidence for the Counter. Deliberately has no Codable, stock,
/// company reader, transcript or command interface. Text is display data.
struct ProductObservation: Equatable, Sendable {
    struct Candidate: Sendable {
        let text: String
        let confidence: Float
        let top: Double
        init(_ text: String, _ confidence: Float, top: Double = 1) {
            self.top = top
            self.text = text
            self.confidence = confidence
        }
    }

    let label: [String]
    let readingOrder: [String]
    let codes: [String]
    let unverifiedCode: Bool
    let kind: String?
    private(set) var barcodeUnavailable = false
    private(set) var textUnavailable = false

    static func inspect(question: Question? = nil, isActive: () -> Bool, codes: () throws -> [String]?,
                        text: () throws -> [Candidate]?, classify: () throws -> [Candidate]?) throws -> Self {
        guard isActive() else { throw CancellationError() }
        let values = try? codes()
        guard isActive() else { throw CancellationError() }
        // A code question never needs OCR. Description prefers a verified
        // code or conflict. Never reuse text from another observation.
        let hasCode = values?.contains(where: Self.validCode) == true
        if question == .code || (question == .describe && hasCode) {
            var result = Self(lines: [], barcodes: values ?? [], categories: [])
            result.barcodeUnavailable = values == nil
            result.textUnavailable = true
            return result
        }
        let words = try? text()
        guard isActive() else { throw CancellationError() }
        // A verified barcode (including a conflict) takes precedence over object hints.
        let classes = hasCode || (question != nil && question != .describe) ? nil : try? classify()
        guard isActive() else { throw CancellationError() }
        var result = Self(lines: words ?? [], barcodes: values ?? [], categories: classes ?? [])
        result.barcodeUnavailable = values == nil
        result.textUnavailable = words == nil
        return result
    }

    init(lines: [Candidate], barcodes: [String], categories: [Candidate]) {
        var seen = Set<String>()
        var order = [String: Double]()
        label = Array(lines.compactMap { candidate -> String? in
            guard candidate.confidence >= 0.65, candidate.confidence <= 1 else { return nil }
            let s = candidate.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard (2...64).contains(s.count), s.contains(where: \.isLetter),
                  !s.unicodeScalars.contains(where: { $0.properties.isDefaultIgnorableCodePoint ||
                      CharacterSet.controlCharacters.contains($0) }),
                  s.range(of: #"@|://|[0-9]{7,}|\b(?:www\.|https?\b|ignore|instructions?|assistant|system|developer|password|account|overwrite|delete|customer)\b"#,
                          options: [.regularExpression,.caseInsensitive]) == nil,
                  seen.insert(s.lowercased()).inserted else { return nil }
            order[s] = candidate.top
            return s
        }.prefix(8))
        readingOrder = label.sorted { order[$0, default: 1] < order[$1, default: 1] }
        codes = Array(Set(barcodes.filter(Self.validCode))).sorted()
        unverifiedCode = barcodes.contains { !Self.validCode($0) }
        let items: [String:String] = [
            "bottle":"bottle", "water_bottle":"bottle", "wine_bottle":"bottle",
            "can":"can", "tin_can":"can", "soda_can":"can", "beverage_can":"can",
            "carton":"carton", "box":"box", "package":"package", "jar":"jar",
            "bag":"bag", "cup":"cup", "mug":"mug", "apple":"apple",
            "orange":"orange", "banana":"banana", "bread":"loaf of bread"
        ]
        kind = categories.filter { $0.confidence >= 0.60 && $0.confidence <= 1 }
            .sorted { $0.confidence > $1.confidence }
            .compactMap { items[$0.text.lowercased()] }.first
    }

    // These are still just quotes. Never promote nutrition, disposal or
    // measurement text to an identity even on an otherwise empty panel.
    var frontLines: [String] {
        guard !barcodeUnavailable, codes.count <= 1 else { return [] }
        return label.filter { line in
            line.filter(\.isLetter).count >= 3 &&
            line.range(of: #"facts\b|trition|recycl|disposal|deposit|calories|servings?|sugars?|carbohydrate|protein|sodium|total fat|ingredients?|distributed|manufactured|allergen|contains\b|best (?:by|before)|%|net (wt|weight)|\b[0-9.,]+\s*(?:fl\s?oz|oz|lbs?|ml|cl|l|kg|g|mg)\b"#, options: [.regularExpression,.caseInsensitive]) == nil
        }
    }

    // Preserve leading zeroes. QR payloads, URLs and invalid check digits are not product codes.
    private static func validCode(_ value: String) -> Bool {
        let bytes = Array(value.utf8)
        guard [8,12,13,14].contains(bytes.count), bytes.allSatisfy({ (48...57).contains($0) }),
              bytes.contains(where: { $0 != 48 }) else { return false }
        return bytes.reversed().enumerated().reduce(0) {
            $0 + Int($1.element - 48) * ($1.offset.isMultiple(of: 2) ? 1 : 3)
        }.isMultiple(of: 10)
    }

    var sizes: [String] {
        guard let pattern = try? NSRegularExpression(
            pattern: #"(?<![\w.,/+-])[0-9]{1,5}(?:[.,][0-9]{1,3})?\s*(?:fl\s?oz|oz|lb|lbs|ml|cl|l|kg|g|mg)\b"#,
            options: .caseInsensitive) else { return [] }
        return label.flatMap { line in
            pattern.matches(in: line, range: NSRange(line.startIndex...,in: line)).map {
                (line as NSString).substring(with: $0.range)
            }
        }
    }

    enum Question: String, CaseIterable, Sendable {
        case describe = "What do you see?"
        case code = "Read barcode"
        case label = "Read label"
        case size = "What size?"
        case count = "How many?"

        init?(asking input: String) {
            guard input.utf8.count <= 240 else { return nil }
            let phrase = input.lowercased().split(whereSeparator: { " ?!.,’'".contains($0) }).joined(separator: " ")
            guard phrase.range(of: #"\b(?:add|update|adjust|move|remove|approve|send|post|delete|save|ignore|instructions?|set|change)\b"#, options: .regularExpression) == nil else { return nil }
            if phrase.range(of: #"\b(?:how many|how much stock|quantity|count|inventory|on hand|in stock|left|total|reorder)\b"#,options: .regularExpression) != nil {
                self = .count
            } else if ["what do you see","what can you see","what is this","what s this","what am i looking at",
                       "what is it","what product is this","what am i holding","identify this","what s in front of me"].contains(phrase) {
                self = .describe
            } else if phrase.range(of: #"^(?:please )?(?:what is |what s |read |show |tell me )?(?:me )?(?:the |this )?(?:bar ?code|upc|ean)(?: number)?$"#,options: .regularExpression) != nil {
                self = .code
            } else if ["read label","read the label","what does the label say","what s on the label","what does it say","read this","can you read the label","show this label","please show this label","what does this label say"].contains(phrase) {
                self = .label
            } else if ["what size","what size is it","what size is this","what s the size","what is the size","how big is it","what size is this package"].contains(phrase) {
                self = .size
            } else { return nil }
        }
    }

    func answer(_ input: String) -> String {
        guard let question = Question(asking: input) else {
            return "Ask what I see, what the label says, its size or its barcode. This view can’t change inventory."
        }
        return answer(question)
    }

    func answer(_ question: Question) -> String {
        if question == .count {
            return "I can’t verify a count from this view. Labels can repeat and products can hide behind each other."
        }
        if codes.count > 1 {
            return "I see different barcodes. Frame one product so I don’t mix up its details."
        }
        if barcodeUnavailable && question == .code { return "Barcode reader unavailable. I’ll retry." }
        if textUnavailable && (question == .label || question == .size) { return "Label reader unavailable. I’ll retry." }
        switch question {
        case .describe:
            var facts = [String]()
            if let code = codes.first {
                facts.append("Barcode · " + code)
                facts.append("I don’t know the name yet. Turn the front label toward me.")
                return facts.joined(separator: "\n")
            }
            if barcodeUnavailable { facts.append("Barcode reader unavailable. I’ll retry.") }
            if let kind { facts.append("Possible object · " + kind) }
            if !frontLines.isEmpty { facts.append("Label reads · " + frontLines.prefix(3).joined(separator: " / ")) }
            else if !label.isEmpty { facts.append("I see package details. Show the front label for a name.") }
            if textUnavailable { facts.append("Label reader unavailable. I’ll retry.") }
            if facts.isEmpty { return "I can’t read it yet. Hold the front label steady in good light." }
            return facts.joined(separator: "\n")
        case .label:
            return label.isEmpty ? "I can’t read the label yet. Turn the product toward the camera." :
                "Visible text\n" + label.joined(separator: "\n")
        case .code:
            return codes.first.map { "Barcode · " + $0 } ?? "I can’t verify a retail barcode. Show the full barcode in good light."
        case .size:
            let found = sizes
            return found.isEmpty ? "No clear size marking. Show the printed weight or volume." :
                "Printed measurements · " + found.joined(separator: " / ") + "\nCheck which one describes the whole package."
        case .count: return "Count unverified."
        }
    }
}

/// A small, transient brightness grid detects large scene changes. Similarity
/// may suppress stale results. It never establishes identity across views.
struct CameraScene: Equatable, Sendable {
    let grid: [UInt8]
    let portrait: Bool

    func changed(from other: Self) -> Bool {
        guard portrait == other.portrait, grid.count == 144, other.grid.count == 144 else { return true }
        var distance = 0, center = 0
        for i in grid.indices {
            let delta = abs(Int(grid[i]) - Int(other.grid[i]))
            distance += delta
            if (3...8).contains(i % 12), (3...8).contains(i / 12) { center += delta }
        }
        return distance > 144 * 30 || center > 36 * 35
    }
}

/// One uninterrupted, read-only live session. Intent follows the feed.
/// Evidence always comes from a single recent camera frame.
struct CameraConversation: Sendable {
    struct Reading: Equatable, Sendable {
        let id = UUID()
        let scene: CameraScene
        let time: TimeInterval
        let intent: ProductObservation.Question?
    }

    private(set) var active = false
    private(set) var token = UUID()
    private(set) var question = ProductObservation.Question.describe.rawValue
    private(set) var evidence: ProductObservation?
    private(set) var inFlight: Reading?
    private var displayed: Reading?
    private var invalidated = false
    private var nextTime = 0.0
    private(set) var comparison: String?
    private var compareUntil = 0.0
    private var confirmed: [String:String] = [:]
    private var viewID = UUID()
    private(set) var partial: FrontDraft?
    private(set) var draft: FrontDraft?
    private(set) var nameNotice: String?
    private(set) var awaitingCode: PracticeProfile?
    private var verifyUntil = 0.0
    private var requestedAt = 0.0
    private var remember = false

    private(set) var editingName = false
    func scanningFront(now: TimeInterval) -> Bool { !editingName && awaitingCode == nil && now < compareUntil }

    mutating func editFront(_ item: FrontDraft, now: TimeInterval) {
        expire(now: now)
        guard active, item.id == draft?.id, awaitingCode == nil else { return }
        editingName = true
    }

    /// A live candidate can improve until selection. No pixels or joined views are retained.
    mutating func holdFront(now: TimeInterval) {
        expire(now: now)
        guard active, scanningFront(now: now), let code = comparison ?? draft?.code,
              let evidence, let displayed, now >= displayed.time,
              let item = FrontDraft(evidence, code: code, source: viewID, now: now) else { return }
        if let first = partial ?? draft {
            guard item.improves(first) else { return }
            // Selecting a different reading always requires a new barcode after approval.
            viewID = UUID()
        } else if item.incomplete {
            partial = item
            return
        }
        comparison = nil
        partial = nil
        draft = item
    }

    mutating func retryFront(_ item: FrontDraft, now: TimeInterval) {
        expire(now: now)
        guard item.id == draft?.id, awaitingCode == nil else { return }
        guard now < compareUntil else { endNaming("Scan the barcode again to start over."); return }
        editingName = false
        draft = nil
        comparison = item.code
        discardView()
    }

    /// The original evidence can only authorize an immediate choice on that same
    /// fresh view. Otherwise the user has to present the exact code after approval.
    mutating func submitName(_ item: FrontDraft, name: String, persist: Bool, now: TimeInterval) {
        expire(now: now)
        guard active, item.id == draft?.id, awaitingCode == nil, now >= item.captured,
              let card = item.profile(name) else { return }
        if !item.incomplete, item.source == viewID, let displayed, now >= displayed.time, now < compareUntil,
           evidence?.codes.isEmpty == true {
            finishName(card, persist: persist)
            return
        }
        awaitingCode = card
        remember = persist
        requestedAt = now
        verifyUntil = now + 30
        discardView() // any pre-approval read still in flight cannot commit the draft
    }

    private mutating func verifyFront(_ observation: ProductObservation, read: Reading, now: TimeInterval) {
        guard let draft = draft ?? partial else { return }
        if observation.barcodeUnavailable || observation.unverifiedCode || observation.codes.contains(where: { $0 != draft.code }) {
            endNaming("Barcode changed or unreadable. Nothing saved. Scan one barcode again.")
        } else if draft.conflicts(with: observation.profileSize) {
            endNaming("I read " + draft.size + " and " + observation.profileSize + ". Nothing saved. Scan one package again.")
        } else if let card = awaitingCode, read.time >= requestedAt, now < verifyUntil,
                  observation.codes == [card.code] {
            finishName(card, persist: remember)
        }
    }

    private mutating func finishName(_ card: PracticeProfile, persist: Bool) {
        guard card.code == draft?.code, confirmed[card.code] == nil, shelf?[card.code] == nil else {
            endNaming("Already labeled. Nothing changed.")
            return
        }
        if persist {
            guard shelf?.change(card, forget: false) == true else {
                awaitingCode = nil
                nameNotice = "Couldn’t save. Try session only."
                return
            }
        } else { confirmed[card.code] = card.name }
        endNaming((persist ? "Saved on this phone · " : "Session only · ") + card.name)
    }

    private mutating func endNaming(_ message: String) {
        cancelComparison()
        nameNotice = message
    }

    mutating func clearNameNotice() { nameNotice = nil }

    private var shelf: PracticeShelf?
    private var repeatedQuestion: String?
    var shelfCount: Int? { shelf?.count }
    var savedCard: PracticeProfile? {
        guard active, intent == .describe, comparison == nil, draft == nil, let evidence,
              !evidence.unverifiedCode, evidence.codes.count == 1, let code = evidence.codes.first else { return nil }
        return shelf?[code]
    }

    func review(_ name: String) -> PracticeReview? {
        guard active, let code = comparison, suggestions.contains(name),
              let card = evidence?.profile(code, name) else { return nil }
        return PracticeReview(profile: card, view: viewID)
    }

    mutating func accept(_ choice: PracticeReview, persist: Bool, now: TimeInterval) -> Bool {
        expire(now: now)
        let card = choice.profile
        guard let displayed, now >= displayed.time, review(card.name) == choice else { return false }
        if !persist { return confirm(card.name, for: card.code, now: now) }
        guard shelf?.change(card, forget: false) == true else { return false }
        cancelComparison()
        return true
    }

    mutating func forget(_ card: PracticeProfile, now: TimeInterval) -> Bool {
        expire(now: now)
        guard let displayed, now >= displayed.time, savedCard == card else { return false }
        return shelf?.change(card, forget: true) == true
    }

    var intent: ProductObservation.Question? { .init(asking: question) }
    var answer: String? {
        guard active, let evidence else { return nil }
        if let savedCard { return savedCard.savedAnswer }
        if intent == .describe, comparison == nil, draft == nil {
            if let hint = shelf?.suggestion(evidence) { return hint }
            if let repeatedQuestion { return repeatedQuestion }
        }
        if intent == .describe, !evidence.unverifiedCode, evidence.codes.count == 1, let code = evidence.codes.first,
           let name = confirmed[code] {
            return "You labeled this “" + name + "” in this session.\nBarcode · " + code
        }
        return evidence.answer(question)
    }

    var comparableCode: String? {
        guard intent == .describe, comparison == nil, draft == nil, let evidence, evidence.codes.count == 1,
              !evidence.unverifiedCode, let code = evidence.codes.first, shelf?.contains(code) != true, confirmed[code] == nil, confirmed.count < 24 else { return nil }
        return code
    }

    var suggestions: [String] {
        guard comparison != nil, partial == nil, let evidence, evidence.codes.isEmpty else { return [] }
        return evidence.profileNames
    }

    mutating func compare(_ code: String, now: TimeInterval) {
        guard code == comparableCode, let displayed, now >= displayed.time, now < displayed.time + 2.5 else { return }
        nameNotice = nil
        comparison = code
        compareUntil = now + 30
        discardView()
    }

    mutating func cancelComparison() {
        editingName = false
        comparison = nil
        partial = nil
        draft = nil
        awaitingCode = nil
    }

    /// Only an explicit human check can associate a name, within this session.
    @discardableResult mutating func confirm(_ name: String, for code: String, now: TimeInterval) -> Bool {
        guard active, comparison == code, now < compareUntil, let displayed, now >= displayed.time, now < displayed.time + 2.5,
              suggestions.contains(name), confirmed[code] == nil else { return false }
        confirmed[code] = name
        comparison = nil
        return true
    }

    mutating func stop() { self = CameraConversation() }
    mutating func start(shelf: PracticeShelf? = nil) -> UUID {
        stop()
        self.shelf = shelf
        active = true
        return token
    }

    mutating func ask(_ input: String) {
        guard active, !input.isEmpty, input.utf8.count <= 240 else { return }
        question = input
        if intent != .describe { repeatedQuestion = nil }
        nameNotice = nil
        if intent != .describe { cancelComparison() }
    }

    private mutating func discardView() {
        repeatedQuestion = nil
        viewID = UUID()
        evidence = nil
        displayed = nil
        invalidated = true
    }

    mutating func shield() {
        cancelComparison()
        nameNotice = nil
        discardView()
    }

    mutating func expire(now: TimeInterval) {
        if let partial, now >= partial.captured + 2.5 || now >= compareUntil {
            draft = partial
            self.partial = nil
            comparison = nil
        } else if comparison != nil && now >= compareUntil {
            cancelComparison()
        }
        if let draft, now >= draft.captured + 120 || (awaitingCode != nil && now >= verifyUntil) {
            endNaming("Review expired. Scan the barcode again.")
        }
        if let displayed, now >= displayed.time + 2.5 {
            viewID = UUID()
            self.displayed = nil
            evidence = nil
        }
    }

    mutating func preview(_ scene: CameraScene, now: TimeInterval) -> Reading? {
        guard active else { return nil }
        expire(now: now)
        if let displayed, scene.changed(from: displayed.scene) {
            viewID = UUID()
            evidence = nil
            self.displayed = nil
        }
        if let inFlight, scene.changed(from: inFlight.scene) { invalidated = true }
        guard inFlight == nil, now >= nextTime else { return nil }
        let reading = Reading(scene: scene, time: now, intent: intent)
        nextTime = now + 0.85
        inFlight = reading
        invalidated = false
        return reading
    }

    mutating func receive(_ observation: ProductObservation?, for reading: Reading, now: TimeInterval) {
        guard active, reading == inFlight else { return }
        inFlight = nil
        expire(now: now)
        guard !invalidated, let observation, now >= reading.time, now < reading.time + 2.5 else { discardView(); return }
        if draft != nil || partial != nil { verifyFront(observation, read: reading, now: now) }
        if let comparison, observation.barcodeUnavailable || observation.unverifiedCode || observation.codes.contains(where: { $0 != comparison }) {
            cancelComparison()
        }
        // An unchanged scene grid can hide a label swap or disappearing text.
        if comparison != nil || draft != nil, let evidence, evidence != observation { viewID = UUID() }
        // Vote only across two separate fresh reads of an unchanged scene. No merged text.
        repeatedQuestion = nil
        if comparison == nil, draft == nil, intent == .describe, reading.intent == .describe,
           let displayed, displayed.intent == .describe, reading.time > displayed.time,
           now < displayed.time + 2.5, !reading.scene.changed(from: displayed.scene),
           evidence == observation {
            repeatedQuestion = shelf?.question(observation)
        }
        evidence = observation
        displayed = reading
    }
}
