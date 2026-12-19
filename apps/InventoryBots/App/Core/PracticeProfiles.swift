import Foundation

/// User-reviewed practice evidence, never an inventory record or a visual fingerprint.
struct PracticeProfile: Equatable, Sendable {
    let code: String
    let name: String
    let size: String
    let package: String

    var summary: String {
        [name, size, package.isEmpty ? "" : "Possible " + package].filter { !$0.isEmpty }.joined(separator: " · ")
    }
    var savedAnswer: String { "Saved on this phone · " + summary + "\nBarcode · " + code }

    fileprivate var row: String { [code, name, size, package].joined(separator: "\t") }
    fileprivate var valid: Bool {
        let checked = ProductObservation(lines: [.init(name, 1), .init(size, 1)], barcodes: [code], categories: [])
        return checked.codes == [code] && checked.frontLines == [name] && checked.profileSize == size &&
            name.utf8.count <= 160 && !row.contains("\n") && !row.contains("\r") && !name.contains("\t") &&
            ["","can","bottle","carton","box","package","jar","bag","cup","mug"].contains(package)
    }
}

struct PracticeReview: Equatable, Sendable {
    let profile: PracticeProfile
    let view: UUID
}

extension ProductObservation {
    // Do not turn serving sizes, recipes or competing measurements into package sizes.
    var profileSize: String {
        guard sizes.count == 1, let value = sizes.first, value.utf8.count <= 24,
              value.contains(where: { $0.isNumber && $0 != "0" }),
              label.contains(where: { line in
                  let text = line.replacingOccurrences(of: #"(?i)^net (?:wt\.?|weight|vol\.?|volume)\s+"#,
                                                       with: "", options: .regularExpression)
                  return text == value
              }) else { return "" }
        return value
    }

    var profileNames: [String] {
        guard !unverifiedCode else { return [] }
        var lines = frontLines.filter { $0.utf8.count <= 160 }
        if lines.count == 2 {
            let joined = lines.joined(separator: " ")
            if joined.count <= 64, joined.utf8.count <= 160 { lines.insert(joined, at: 0) }
        }
        return Array(lines.prefix(4))
    }

    func profile(_ code: String, _ name: String) -> PracticeProfile? {
        guard codes.isEmpty, profileNames.contains(name) else { return nil }
        let hint = ["can","bottle","carton","box","package","jar","bag","cup","mug"].first { $0 == (kind ?? "") }
        let card = PracticeProfile(code: code, name: name, size: profileSize, package: hint ?? "")
        return card.valid ? card : nil
    }
}

/// A bounded, device-only demo file. Never called by a company desk or a stock lookup.
/// No image, full OCR transcript, account identifier, company key or quantity is stored.
struct PracticeShelf: Sendable {
    private static let lock = NSLock()
    private static let header = "CounterPractice/1"
    private let file: URL
    private var records: [String: PracticeProfile]
    var count: Int { records.count }
    subscript(_ code: String) -> PracticeProfile? {
        RetailCode.unique(Array(records.values), value: code, barcode: { $0.code }, sku: { _ in "" })
    }
    func contains(_ code: String) -> Bool { records.keys.contains { RetailCode.equivalent($0, code) } }

    func question(_ obs: ProductObservation) -> String? {
        guard !records.isEmpty, obs.codes.isEmpty, !obs.unverifiedCode, !obs.textUnavailable,
              !obs.barcodeUnavailable, obs.sizes.isEmpty || !obs.profileSize.isEmpty else { return nil }
        let size = obs.profileSize
        let names = records.values.filter {
            (size.isEmpty || $0.size.isEmpty || $0.size == size) &&
            ($0.package.isEmpty || obs.kind == nil || $0.package == obs.kind)
        }.map(\.name)
        return LabelCue.prompt(obs.readingOrder.filter(obs.frontLines.contains), names: names)
    }

    init(directory: URL) throws {
        file = directory.appendingPathComponent("practice-v1.tsv")
        records = try Self.load(file)
    }

    private static func load(_ url: URL) throws -> [String: PracticeProfile] {
        if !FileManager.default.fileExists(atPath: url.path) { return [:] }
        let values = try url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
        guard values.isRegularFile == true, (values.fileSize ?? Int.max) <= 32768 else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let rows = try String(contentsOf: url, encoding: .utf8).components(separatedBy: "\n")
        guard rows.first == header, rows.count <= 129 else { throw CocoaError(.fileReadCorruptFile) }
        var items = [String: PracticeProfile]()
        for row in rows.dropFirst() {
            let fields = row.components(separatedBy: "\t")
            guard fields.count == 4 else { throw CocoaError(.fileReadCorruptFile) }
            let card = PracticeProfile(code: fields[0], name: fields[1], size: fields[2], package: fields[3])
            guard card.valid, items[card.code] == nil else { throw CocoaError(.fileReadCorruptFile) }
            items[card.code] = card
        }
        return items
    }

    mutating func change(_ card: PracticeProfile, forget: Bool) -> Bool {
        Self.lock.lock()
        defer { Self.lock.unlock() }
        guard card.valid, (try? Self.load(file)) == records else { return false }
        var next = records
        if forget {
            guard next[card.code] == card else { return false }
            next.removeValue(forKey: card.code)
        } else {
            guard !contains(card.code), next.count < 128 else { return false }
            next[card.code] = card
        }
        let data = Data(([Self.header] + next.values.map(\.row).sorted()).joined(separator: "\n").utf8)
        do {
            #if os(iOS)
            try data.write(to: file, options: [.atomic, .completeFileProtection])
            #else
            try data.write(to: file, options: [.atomic])
            #endif
            records = next
            return true
        } catch { return false }
    }

    func suggestion(_ observation: ProductObservation) -> String? {
        guard !records.isEmpty, observation.codes.isEmpty, !observation.unverifiedCode,
              !observation.barcodeUnavailable else { return nil }
        let size = observation.profileSize
        // A shared brand by itself cannot stand in for a different flavor.
        let lines = observation.frontLines
        guard !size.isEmpty, (1...2).contains(lines.count) else { return nil }
        let title = lines.joined(separator: " ")
        guard !records.values.contains(where: {
            $0.name.lowercased().hasPrefix(title.lowercased() + " ")
        }) else { return nil }
        let matches = records.values.filter { card in
            card.size == size && title == card.name &&
            (card.package.isEmpty || observation.kind == nil || observation.kind == card.package)
        }
        guard matches.count == 1, let card = matches.first else { return nil }
        return "Possible match · " + card.name + " · " + size + "\nShow the barcode to check."
    }
}

/// One accepted front, kept separately from live answers. Never combine different frames.
struct FrontDraft: Sendable {
    let id = UUID()
    let code: String
    let source: UUID
    let captured: TimeInterval
    let size: String
    let package: String
    let lines: [String]
    let choices: [String]
    let incomplete: Bool
    var proposedName: String { LabelCue.display(choices[0]) }

    // Reconsider a weak read only from a whole, stronger view of the same front.
    func improves(_ first: FrontDraft) -> Bool {
        if completes(first) { return true }
        guard !incomplete, code == first.code, !first.conflicts(with: size),
              first.package.isEmpty || package.isEmpty || first.package == package,
              let anchor = first.lines.first?.lowercased(), anchor.count >= 4,
              first.lines.count == 1, lines.first?.lowercased() == anchor, lines.count > 1 else { return false }
        func supported(_ draft: FrontDraft) -> Int {
            draft.choices[0].lowercased().split(separator: " ").filter { Self.words.contains(String($0)) }.count
        }
        return supported(self) > supported(first)
    }

    private static func fragment(_ line: String) -> Bool {
        let tokens = line.lowercased().split(separator: " ")
        return tokens.count >= 3 && tokens.allSatisfy {
            $0.count <= 3 && $0.allSatisfy(\.isLetter) && !words.contains(String($0))
        }
    }

    private static let maker = #"(?i)\b(?:brewing|bottling|distilling|roasting|packing|beverages?|foods?|baking|trading)\s+(?:company|co|corporation|corp|ltd|inc|llc)\b|\b(?:brewed|packed|bottled|canned|produced|roasted|made|packaged|imported|marketed)(?: and (?:packed|bottled|canned))?\s+(?:by|for)\b|\b(?:llc|inc|ltd|corp|corporation)\.?$"#
    private static let modifiers: Set<String> = ["hard", "dry", "fresh", "organic", "original", "classic", "natural", "premium", "extra", "light", "sparkling"]

    /// Compare whole words only. A longer suggestion must stand on its own in one frame.
    func completes(_ first: FrontDraft) -> Bool {
        guard !incomplete, first.incomplete, code == first.code,
              first.package.isEmpty || package.isEmpty || first.package == package,
              !first.conflicts(with: size) else { return false }
        let original = first.lines.joined(separator: " ").lowercased().split(separator: " ")
        let next = lines.joined(separator: " ").lowercased().split(separator: " ")
        guard next.count > original.count else { return false }
        return (0...(next.count - original.count)).contains {
            next[$0..<($0 + original.count)].elementsEqual(original)
        }
    }

    func conflicts(with other: String) -> Bool {
        !size.isEmpty && !other.isEmpty &&
        size.lowercased().filter { !$0.isWhitespace } != other.lowercased().filter { !$0.isWhitespace }
    }

    init?(_ observation: ProductObservation, code: String, source: UUID, now: TimeInterval) {
        guard observation.codes.isEmpty, !observation.barcodeUnavailable, !observation.unverifiedCode else { return nil }
        // Keep maker credits in Read label but never use them to build a name.
        let printed = observation.frontLines
        let names = printed.filter { !Self.fragment($0) && $0.range(of: Self.maker, options: .regularExpression) == nil }
        let front = names.filter {
            $0.utf8.count <= 160 && $0.range(of: #"(?i)\([0-9]+\)|\b(best served|serve chilled|shake well|keep refrigerated|please drink|enjoy responsibly|return for|scan here)\b"#, options: .regularExpression) == nil
        }
        // Take the most prominent lettering first, then restore reading order.
        let prominent = Array(front.prefix(3))
        var raw = observation.readingOrder.filter { prominent.contains($0) }
        let initialCount = raw.count
        while let last = raw.last, Self.modifiers.contains(last.lowercased()) { raw.removeLast() }
        guard !raw.isEmpty else { return nil }
        self.code = code
        self.source = source
        captured = now
        size = observation.profileSize
        package = ["can","bottle","carton","box","package","jar","bag","cup","mug"].first { $0 == (observation.kind ?? "") } ?? ""
        lines = raw
        incomplete = initialCount != raw.count || (raw.count == 1 && (names.count < printed.count ||
            (!raw[0].contains(" ") && size.isEmpty)))
        let whole = raw.joined(separator: " ")
        var options = [Self.spelling(whole)]
        if raw.count == 3 { options.append(Self.spelling(raw.suffix(2).joined(separator: " "))) }
        options += [Self.spelling(raw.last!), whole] + raw
        var seen = Set<String>()
        choices = Array(options.filter { name in
            name.utf8.count <= 160 && name.count <= 64 && seen.insert(name.lowercased()).inserted &&
            PracticeProfile(code: code, name: name, size: observation.profileSize, package: "").valid
        }.prefix(3))
        guard !choices.isEmpty else { return nil }
    }

    func profile(_ name: String) -> PracticeProfile? {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard name.utf8.count <= 160, trimmed.utf16.count <= 64 else { return nil }
        let card = PracticeProfile(code: code, name: trimmed, size: size, package: package)
        return card.valid ? card : nil
    }

    // Conservative, offline spelling hints. Only one unambiguous extra or missing
    // letter in a common word. Preserve the original on screen, including brands.
    private static let words = Set("ice tea mix bar oil sea pie bbq ipa almond apple apricot bacon balsamic banana barley basil berry biscuit black blackberry blue blueberry bread butter caramel carrot cashew cheddar cheese cherry chicken chili chocolate cinnamon classic coffee cola coconut cookie cookies corn cranberry cracker crackers cream creamy cucumber dark decaf double drink espresso extra flour fresh garlic ginger grape grapefruit green ground hazelnut honey juice lager latte lemon lemonade light lime mango maple melon milk mint mocha muffin mushroom natural noodle noodles onion orange organic original pasta peach peanut pear pepper pineapple plain potato powder premium pumpkin raspberry regular roast roasted salted sauce soda sparkling spicy spinach strawberry sugar sweet syrup toasted tomato vanilla water wheat white yogurt".split(separator: " ").map(String.init))
    static func spelling(_ line: String) -> String {
        line.components(separatedBy: " ").map { token in
            let key = token.lowercased()
            guard (5...16).contains(key.utf8.count), key.utf8.allSatisfy({ (97...122).contains($0) }),
                  token == key || token == key.uppercased() || token == key.capitalized,
                  !words.contains(key) else { return token }
            let matches = words.filter { word in
                guard abs(word.utf8.count - key.utf8.count) == 1 else { return false }
                let (short, long) = word.count < key.count ? (word, key) : (key, word)
                var i = short.startIndex
                for c in long where i < short.endIndex && short[i] == c { i = short.index(after: i) }
                return i == short.endIndex
            }
            guard matches.count == 1, let match = matches.first else { return token }
            if token == key.uppercased() { return match.uppercased() }
            return token == key ? match : match.capitalized
        }.joined(separator: " ")
    }
}
