import Foundation

struct ProductLook: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var text: String
    var barcode: String?
    var fingerprint: Data?
}

struct ProductDefinition: Codable, Equatable {
    var locked = false
    var priceCents: Int?
    var unit = "item"
    var notes = ""
    var fingerprint: Data?
    var looks: [ProductLook] = []

    func recognizes(_ code: String) -> Bool {
        looks.contains { $0.barcode == code }
    }

    static func cents(_ input: String) throws -> Int? {
        let raw = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else { return nil }
        guard raw.range(of: #"^[0-9]{1,7}(\.[0-9]{1,2})?$"#, options: .regularExpression) != nil,
              let value = Decimal(string: raw, locale: Locale(identifier: "en_US_POSIX")) else { throw DefinitionError.price }
        return NSDecimalNumber(decimal: value * 100).intValue
    }
}

enum DefinitionError: LocalizedError {
    case locked, price, stale
    var errorDescription: String? {
        switch self {
        case .locked: return "The verified definition and its barcode are protected."
        case .price: return "Use a price like 2.49 or leave it blank."
        case .stale: return "The product changed. Reopen it before saving."
        }
    }
}

extension InventoryProduct {
    func package(for code: String) -> ProductPackage? {
        packages?.first { $0.barcode == code || $0.definition?.recognizes(code) == true }
    }

    func profile(_ packID: UUID?) -> ProductDefinition {
        if let packID {
            return packages?.first { $0.id == packID }?.definition ?? ProductDefinition(unit: "pack")
        }
        return definition ?? ProductDefinition(unit: description?.hasPrefix("1 unit = 1 box") == true ? "box" : "item",
                                               notes: description ?? "")
    }

    /// Locked identity is immutable. New, explicitly verified appearances are
    /// append-only. The selling price is independent of visual identity.
    func validateUpdate(from old: InventoryProduct) throws {
        if old.definition?.locked == true {
            guard name == old.name, sku == old.sku, barcode == old.barcode,
                  description == old.description else { throw DefinitionError.locked }
        }
        for key in [nil] + (old.packages ?? []).map({ Optional($0.id) }) {
            let before = old.profile(key), after = profile(key)
            guard after.looks.starts(with: before.looks) else { throw DefinitionError.locked }
            if before.locked {
                guard after.locked, after.notes == before.notes, after.unit == before.unit,
                      after.fingerprint == before.fingerprint else { throw DefinitionError.locked }
            }
        }
        for pack in old.packages ?? [] {
            guard let kept = packages?.first(where: { $0.id == pack.id }),
                  kept.barcode == pack.barcode, kept.size == pack.size else { throw DefinitionError.locked }
        }
    }
}

struct ScanDraft: Equatable, Sendable {
    var title: String
    var unit: String
    var notes: String
    var fingerprint: Data?
    var options: [String] = []
    var guidance: String = ""
}
