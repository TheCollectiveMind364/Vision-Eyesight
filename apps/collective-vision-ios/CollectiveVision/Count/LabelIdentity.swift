import Foundation

/// Only evidence that is actually printed on this package may enter the name.
/// Model output and human-selected fragments pass through the same formatter.
enum LabelIdentity {
    static func words(_ line: String) -> [String] {
        line.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US"))
            .lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init)
    }

    static func candidates(_ lines: [String]) -> [String] {
        var seen = Set<String>()
        return lines.compactMap { raw in
            let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            let tokens = words(text)
            guard (2...48).contains(text.count), tokens.count <= 7,
                  text.contains(where: \.isLetter), !text.contains("%"), !text.contains("@"),
                  text.range(of: #"[0-9]{5,}|https?://|www\."#, options: [.regularExpression,.caseInsensitive]) == nil,
                  Set(tokens).isDisjoint(with: ["nutrition","ingredients","calories","sodium","servings","fat","cholesterol","protein","warning","distributed","manufactured","bottled","copyright"]),
                  seen.insert(tokens.joined(separator: " ")).inserted else { return nil }
            return text
        }
    }

    static func supported(_ text: String, by lines: [String]) -> Bool {
        let term = words(text)
        guard !term.isEmpty else { return false }
        let source = " " + words(lines.joined(separator: " ")).joined(separator: " ") + " "
        return source.contains(" " + term.joined(separator: " ") + " ")
    }

    static func name(front: Bool, brand: String, product: String, variant: String,
                     size: String, lines: [String]) -> String {
        guard front, !product.isEmpty, product.contains(where: \.isLetter),
              !["unknown","unclear","none","unreadable"].contains(product.lowercased()),
              supported(product, by: lines) else { return "" }
        let parts = [brand, product, variant, size].filter { !$0.isEmpty }
        guard parts.allSatisfy({ supported($0, by: lines) && !candidates([$0]).isEmpty }) else { return "" }
        return ScanDraft.labelTitle(parts)
    }
}

extension ScanDraft {
    static func labelTitle(_ lines: [String]) -> String {
        LabelIdentity.candidates(lines).joined(separator: " ")
    }
}
