import Foundation

/// Transient evidence for the Counter. Deliberately has no Codable, stock,
/// company reader, transcript or command interface. Text is display data.
struct ProductObservation: Equatable, Sendable {
    struct Candidate: Sendable {
        let text: String
        let confidence: Float
        init(_ text: String, _ confidence: Float) {
            self.text = text
            self.confidence = confidence
        }
    }

    let label: [String]
    let codes: [String]
    let kind: String?

    init(lines: [Candidate], barcodes: [String], categories: [Candidate]) {
        var seen = Set<String>()
        label = Array(lines.compactMap { candidate -> String? in
            guard candidate.confidence >= 0.65, candidate.confidence <= 1 else { return nil }
            let s = candidate.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard (2...64).contains(s.count), s.contains(where: \.isLetter),
                  !s.unicodeScalars.contains(where: { $0.properties.isDefaultIgnorableCodePoint ||
                      CharacterSet.controlCharacters.contains($0) }),
                  s.range(of: #"@|://|[0-9]{7,}|\b(?:www\.|https?\b|ignore|instructions?|assistant|system|developer|password|account|overwrite|delete|customer)\b"#,
                          options: [.regularExpression,.caseInsensitive]) == nil,
                  seen.insert(s.lowercased()).inserted else { return nil }
            return s
        }.prefix(5))
        codes = Array(Set(barcodes.filter(Self.validCode))).sorted()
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

    // Preserve leading zeroes. QR payloads, URLs and invalid check digits are not product codes.
    private static func validCode(_ value: String) -> Bool {
        let bytes = Array(value.utf8)
        guard [8,12,13,14].contains(bytes.count), bytes.allSatisfy({ (48...57).contains($0) }),
              bytes.contains(where: { $0 != 48 }) else { return false }
        return bytes.reversed().enumerated().reduce(0) {
            $0 + Int($1.element - 48) * ($1.offset.isMultiple(of: 2) ? 1 : 3)
        }.isMultiple(of: 10)
    }

    private var sizes: [String] {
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
            } else if ["read label","read the label","what does the label say","what s on the label","what does it say","read this"].contains(phrase) {
                self = .label
            } else if ["what size","what size is it","what size is this","what s the size","what is the size","how big is it"].contains(phrase) {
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
        switch question {
        case .describe:
            var facts = [String]()
            if let kind { facts.append("Possible match · " + kind) }
            if !label.isEmpty { facts.append("Visible text · " + label.prefix(3).joined(separator: " / ")) }
            if let code = codes.first { facts.append("Barcode · " + code) }
            if facts.isEmpty { return "I can’t read this product yet. Try better light and move closer to the front label." }
            if kind == nil && label.isEmpty { facts.append("Show the front label for a name.") }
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

/// A token is valid for one uninterrupted preview or one frozen question.
/// Stop, replacement and session changes discard both evidence and late callbacks.
struct CameraConversation: Sendable {
    enum Phase: Equatable, Sendable { case off, preview, reading, review }
    private(set) var phase = Phase.off
    private(set) var token = UUID()
    private(set) var answer: String?
    private(set) var evidence: ProductObservation?
    private var question = ""

    mutating func stop() {
        self = CameraConversation()
    }
    mutating func start() -> UUID {
        stop()
        phase = .preview
        return token
    }
    mutating func ask(_ input: String) -> UUID? {
        if phase == .review {
            answer = evidence?.answer(input)
            return nil
        }
        guard phase == .preview, !input.isEmpty else { return nil }
        token = UUID()
        question = input
        phase = .reading
        return token
    }
    mutating func receive(_ observation: ProductObservation, for request: UUID) {
        guard request == token, phase == .reading else { return }
        phase = .review
        evidence = observation
        answer = observation.answer(question)
        question = ""
    }
}
