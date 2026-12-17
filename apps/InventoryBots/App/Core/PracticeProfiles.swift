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
    subscript(_ code: String) -> PracticeProfile? { records[code] }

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
            guard next[card.code] == nil, next.count < 128 else { return false }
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
        let matches = records.values.filter { card in
            card.size == size && title == card.name &&
            (card.package.isEmpty || observation.kind == nil || observation.kind == card.package)
        }
        guard matches.count == 1, let card = matches.first else { return nil }
        return "Possible match · " + card.name + " · " + size + "\nShow the barcode to check."
    }
}
