// Christmas fridge proof of concept (Dec 2026): turns per-frame model answers into one clean list.
// Each answer says what is visible now, not what is new. So an item joins the list after it is seen
// in two answers, its count is the most seen in any single frame, and looking away never removes it.
// Mirrors poc/christmas-fridge/mac-server/fridge_parser.py. Session-local; never writes inventory.

import Foundation

/// One item in a single model answer from the Mac server.
struct FridgeDetectedItem: Equatable, Sendable, Decodable {
    let name: String
    /// Raw count from the model. The merger drops anything below 1.
    let count: Int

    init(name: String, count: Int) {
        self.name = name
        self.count = count
    }

    private enum CodingKeys: String, CodingKey { case name, item, label, count, quantity }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let name = (try? container.decodeIfPresent(String.self, forKey: .name))
            ?? (try? container.decodeIfPresent(String.self, forKey: .item))
            ?? (try? container.decodeIfPresent(String.self, forKey: .label))
        self.name = name ?? ""
        self.count = Self.lenientCount(container, .count) ?? Self.lenientCount(container, .quantity) ?? 1
    }

    private static func lenientCount(_ container: KeyedDecodingContainer<CodingKeys>, _ key: CodingKeys) -> Int? {
        if let value = try? container.decodeIfPresent(Int.self, forKey: key) { return value }
        if let value = try? container.decodeIfPresent(Double.self, forKey: key), value.isFinite {
            return Int(max(min(value.rounded(), 1_000), -1_000))
        }
        if let text = try? container.decodeIfPresent(String.self, forKey: key) {
            guard let range = text.range(of: #"-?[0-9]+(\.[0-9]+)?"#, options: .regularExpression),
                  let value = Double(text[range]) else { return 1 }
            return Int(max(min(value.rounded(), 1_000), -1_000))
        }
        return nil
    }
}

/// Body of POST /fridge/frame.
struct FridgeFrameResponse: Equatable, Sendable, Decodable {
    let items: [FridgeDetectedItem]
    let backend: String?
    let latencyMs: Int?
    let error: String?

    private enum CodingKeys: String, CodingKey {
        case items, backend, error
        case latencyMs = "latency_ms"
    }

    init(items: [FridgeDetectedItem], backend: String? = nil, latencyMs: Int? = nil, error: String? = nil) {
        self.items = items
        self.backend = backend
        self.latencyMs = latencyMs
        self.error = error
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        items = (try? container.decodeIfPresent([FridgeDetectedItem].self, forKey: .items)) ?? []
        backend = try? container.decodeIfPresent(String.self, forKey: .backend)
        latencyMs = try? container.decodeIfPresent(Int.self, forKey: .latencyMs)
        error = try? container.decodeIfPresent(String.self, forKey: .error)
    }
}

/// Body of GET /health.
struct FridgeHealth: Equatable, Sendable, Decodable {
    let status: String
    let backend: String
    let model: String
}

/// One row on the fridge list.
struct FridgeItem: Identifiable, Equatable, Sendable {
    let id: UUID
    var key: String
    var name: String
    var count: Int
    var sightings: Int
    /// After a manual +/- the model no longer changes this count.
    var manuallyAdjusted: Bool

    init(id: UUID = UUID(), key: String, name: String, count: Int, sightings: Int = 0, manuallyAdjusted: Bool = false) {
        self.id = id
        self.key = key
        self.name = name
        self.count = count
        self.sightings = sightings
        self.manuallyAdjusted = manuallyAdjusted
    }
}

struct FridgeListMerger: Sendable {
    static let maxCount = 99

    /// Answers an item must appear in before it joins the list.
    var confirmThreshold: Int
    private(set) var items: [FridgeItem] = []
    private var pending: [String: FridgeItem] = [:]
    private var pendingOrder: [String] = []
    private var aliases: [String: String] = [:]
    private var removedKeys: Set<String> = []

    init(confirmThreshold: Int = 2) {
        self.confirmThreshold = confirmThreshold
    }

    var itemCount: Int { items.count }
    var totalCount: Int { items.reduce(0) { $0 + $1.count } }
    /// Seen once, waiting for a second sighting.
    var pendingNames: [String] { pendingOrder.compactMap { pending[$0]?.name } }

    // MARK: - Model answers

    mutating func ingest(_ detections: [FridgeDetectedItem]) {
        var frameCounts: [String: Int] = [:]
        var frameOrder: [String] = []
        var firstNames: [String: String] = [:]
        for detection in detections {
            var key = Self.canonicalKey(detection.name)
            guard !key.isEmpty, let count = Self.validatedCount(detection.count) else { continue }
            key = aliases[key] ?? key
            if frameCounts[key] == nil {
                frameOrder.append(key)
                firstNames[key] = Self.displayName(detection.name)
            }
            frameCounts[key] = min(Self.maxCount, (frameCounts[key] ?? 0) + count)
        }
        for key in frameOrder {
            guard let count = frameCounts[key], !removedKeys.contains(key) else { continue }
            if let index = items.firstIndex(where: { $0.key == key }) {
                items[index].sightings += 1
                if !items[index].manuallyAdjusted {
                    items[index].count = max(items[index].count, count)
                }
                continue
            }
            var candidate = pending[key] ?? FridgeItem(key: key, name: firstNames[key] ?? Self.displayName(key), count: count)
            candidate.sightings += 1
            candidate.count = max(candidate.count, count)
            if candidate.sightings >= max(1, confirmThreshold) {
                pending[key] = nil
                pendingOrder.removeAll { $0 == key }
                items.append(candidate)
            } else {
                if pending[key] == nil { pendingOrder.append(key) }
                pending[key] = candidate
            }
        }
    }

    // MARK: - Manual edits

    mutating func increment(id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].count = min(Self.maxCount, items[index].count + 1)
        items[index].manuallyAdjusted = true
    }

    /// Lowers by one, never below 1. Use remove(id:) to take an item off the list.
    mutating func decrement(id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].count = max(1, items[index].count - 1)
        items[index].manuallyAdjusted = true
    }

    /// Removes the row and keeps it off the list until clear(), so a wrong guess doesn't come back.
    mutating func remove(id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        let key = items.remove(at: index).key
        removedKeys.insert(key)
        for (alias, target) in aliases where target == key { removedKeys.insert(alias) }
    }

    /// Renames a row. Later sightings under the old name still count toward it.
    /// Renaming to a name already on the list merges the two rows.
    @discardableResult
    mutating func rename(id: UUID, to newName: String) -> Bool {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        let newKey = Self.canonicalKey(trimmed)
        guard !newKey.isEmpty, let index = items.firstIndex(where: { $0.id == id }) else { return false }
        let oldKey = items[index].key
        if newKey == oldKey {
            items[index].name = trimmed
            return true
        }
        if let target = items.firstIndex(where: { $0.key == newKey }) {
            items[target].count = max(items[target].count, items[index].count)
            items[target].sightings += items[index].sightings
            items[target].manuallyAdjusted = items[target].manuallyAdjusted || items[index].manuallyAdjusted
            items.remove(at: index)
        } else {
            items[index].key = newKey
            items[index].name = trimmed
            pending[newKey] = nil
            pendingOrder.removeAll { $0 == newKey }
            removedKeys.remove(newKey)
        }
        aliases[oldKey] = newKey
        for (alias, target) in aliases where target == oldKey { aliases[alias] = newKey }
        return true
    }

    mutating func clear() {
        items.removeAll()
        pending.removeAll()
        pendingOrder.removeAll()
        aliases.removeAll()
        removedKeys.removeAll()
    }

    // MARK: - Names and counts

    private static let leadingFillers = [
        "half gallon of", "gallon of", "carton of", "bottle of", "jug of", "pack of", "package of",
        "box of", "can of", "jar of", "tub of", "bag of", "container of", "case of", "dozen",
        "some", "a", "an", "the",
    ]
    private static let trailingWrappers: Set<String> = [
        "carton", "cartons", "bottle", "bottles", "jug", "jugs", "pack", "packs", "package",
        "packages", "box", "boxes", "can", "cans", "jar", "jars", "tub", "tubs", "bag", "bags",
        "container", "containers", "case", "cases", "cup", "cups",
    ]
    private static let synonyms: [String: String] = [
        "oj": "orange juice", "pop": "soda", "soda pop": "soda", "catsup": "ketchup",
    ]
    private static let noSingular: Set<String> = [
        "hummus", "asparagus", "molasses", "couscous", "citrus", "grits", "greens", "oats",
        "swiss", "brussels", "lettuce", "cheese", "salsa", "glass", "glasses", "leftovers",
    ]

    /// Grouping key: lowercase, no containers or filler words, singular ("Carton of Eggs" -> "egg").
    static func canonicalKey(_ name: String) -> String {
        var words = clean(name).split(separator: " ").map(String.init)
        guard let last = words.last else { return "" }
        words[words.count - 1] = singular(last)
        let text = words.joined(separator: " ")
        return synonyms[text] ?? text
    }

    /// Name to show: cleaned, title case, plural kept ("carton of eggs" -> "Eggs").
    static func displayName(_ name: String) -> String {
        clean(name).split(separator: " ")
            .map { (word: Substring) -> String in String(word.prefix(1)).uppercased() + String(word.dropFirst()) }
            .joined(separator: " ")
    }

    /// 1...maxCount, or nil for zero or negative (not visible).
    static func validatedCount(_ raw: Int) -> Int? {
        raw < 1 ? nil : min(raw, maxCount)
    }

    private static func clean(_ name: String) -> String {
        let lowered = name.lowercased().replacingOccurrences(of: "_", with: " ")
        let kept = String(lowered.map { character -> Character in
            let allowed = (character.isASCII && (character.isLetter || character.isNumber))
                || character == "&" || character == "'" || character == "-" || character == " "
            return allowed ? character : " "
        })
        var text = kept.split(separator: " ").joined(separator: " ")
            .trimmingCharacters(in: CharacterSet(charactersIn: " -'"))
        if let range = text.range(of: #"^[0-9]+(\s*x)?\s+"#, options: .regularExpression) {
            text.removeSubrange(range)
            text = text.trimmingCharacters(in: .whitespaces)
        }
        var changed = true
        while changed && !text.isEmpty {
            changed = false
            for filler in leadingFillers where text.hasPrefix(filler + " ") {
                text = String(text.dropFirst(filler.count + 1)).trimmingCharacters(in: .whitespaces)
                changed = true
            }
        }
        var words = text.split(separator: " ").map(String.init)
        while words.count > 1, let last = words.last, trailingWrappers.contains(last) {
            words.removeLast()
        }
        let joined = words.joined(separator: " ")
        return synonyms[joined] ?? joined
    }

    private static func singular(_ word: String) -> String {
        guard !noSingular.contains(word), word.count > 3 else { return word }
        if word.hasSuffix("ies") { return String(word.dropLast(3)) + "y" }
        if word.hasSuffix("oes") { return String(word.dropLast(2)) }
        if word.hasSuffix("ches") || word.hasSuffix("shes") || word.hasSuffix("xes") { return String(word.dropLast(2)) }
        if word.hasSuffix("s") && !word.hasSuffix("ss") && !word.hasSuffix("us") { return String(word.dropLast()) }
        return word
    }
}
