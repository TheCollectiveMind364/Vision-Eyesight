import Foundation

/// Compare complete retail identifiers privately. Keep the original digits on the record.
/// No inferred check digits, substring matching, SKU padding or UPC-E expansion.
enum RetailCode {
    static func key(_ value: String) -> String? {
        let bytes = value.utf8
        guard (12...14).contains(bytes.count), bytes.allSatisfy({ (48...57).contains($0) }),
              bytes.contains(where: { $0 != 48 }) else { return nil }
        let sum = bytes.reversed().enumerated().reduce(0) {
            $0 + Int($1.element - 48) * ($1.offset.isMultiple(of: 2) ? 1 : 3)
        }
        guard sum.isMultiple(of: 10) else { return nil }
        return String(repeating: "0", count: 14 - bytes.count) + value
    }

    static func equivalent(_ a: String, _ b: String) -> Bool {
        if a == b { return true }
        guard let k = key(a) else { return false }
        return k == key(b)
    }

    /// A second hit, including an exact SKU collision, is never a tie to break by order.
    static func unique<Row>(_ rows: [Row], value: String, allowAliases: Bool = true,
                            barcode: (Row) -> String?, sku: (Row) -> String) -> Row? {
        let code = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !code.isEmpty else { return nil }
        let alias = allowAliases ? key(code) : nil
        var winner: Row?
        for row in rows {
            let raw = barcode(row)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let stockID = sku(row).trimmingCharacters(in: .whitespacesAndNewlines)
            guard raw.caseInsensitiveCompare(code) == .orderedSame ||
                  stockID.caseInsensitiveCompare(code) == .orderedSame ||
                  (alias != nil && key(raw) == alias) else { continue }
            if winner != nil { return nil }
            winner = row
        }
        return winner
    }
}

/// Read-only suggestions. A label can lead to a question, never to a verified ID.
enum LabelCue {
    static func display(_ name: String) -> String {
        name.split(separator: " ").map { part in
            let token = String(part)
            guard token.count >= 3, token.allSatisfy(\.isLetter), token == token.uppercased(),
                  !["BBQ", "IPA", "UHT", "USA", "GMO", "DNA", "BPA"].contains(token) else { return token }
            return token.capitalized
        }.joined(separator: " ")
    }

    private static func tokens(_ line: String) -> [String] {
        line.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
    }

    static func prompt(_ lines: [String], names: [String]) -> String? {
        let words = tokens(lines.joined(separator: " "))
        guard (2...12).contains(words.count), Set(words).count >= 2,
              words.contains(where: { $0.count >= 4 && $0.contains(where: \.isLetter) }) else { return nil }
        let hits = names.filter { name in
            let parts = tokens(name)
            return parts.starts(with: words)
        }
        if hits.count > 1 {
            let tails = hits.map { tokens($0).dropFirst(words.count) }
            if tails.contains(where: { $0.isEmpty }) && tails.allSatisfy({
                $0.isEmpty || ["pack", "pk", "case", "packs"].contains($0.last ?? "")
            }) { return "Is that one item or a multipack? Show the package barcode." }
            return "Which version is it? Show the flavor, size or barcode."
        }
        guard let hit = hits.first, tokens(hit) == words else { return nil }
        return "Could this be " + display(hit) + "? Show the barcode to check."
    }
}

/// One instance per stream. The host submits each distinct released frame at most once.
struct RepeatedCode {
    private var previous: (String, TimeInterval)?
    mutating func read(_ code: String?, now: TimeInterval) -> Bool {
        guard let code, RetailCode.key(code) != nil else { previous = nil; return false }
        defer { previous = (code, now) }
        guard let (prior, time) = previous, now > time, now - time < 2.5 else { return false }
        return RetailCode.equivalent(prior, code)
    }
}
