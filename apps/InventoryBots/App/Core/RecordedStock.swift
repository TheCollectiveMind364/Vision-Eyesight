import Foundation

// Location comes from the trusted host. Rotate the session generation on location changes.
@MainActor protocol LocationInventoryHost: InventoryHost {
    var selectedLocation: UUID? { get }
}

struct ShelfObservation {
    let tenant: UUID
    let location: UUID
    let product: UUID
    let comparedVersion: Int64
    let sealed: Int
    let verifiedPackSize: Int?
    let loose: Int
}

struct RecordedStock {
    let tenant: UUID
    let location: UUID
    let product: UUID
    let name: String
    let sku: String
    let barcode: String
    let onHand: Int
    let version: Int64
    let updated: Date

    var summary: String {
        """
        \(name) · SKU \(sku) · Barcode \(barcode)
        Recorded on hand · \(onHand) units
        Location · \(location.uuidString)
        Stock version \(version) · Updated \(updated.formatted())
        Physical count, pack breakdown and reorder threshold unknown.
        """
    }

    func difference(from observation: ShelfObservation) throws -> Int {
        guard observation.tenant == tenant, observation.location == location,
              observation.product == product, observation.comparedVersion == version
        else { throw BotError.denied }
        guard observation.sealed >= 0, observation.loose >= 0 else { throw BotError.invalid }
        var total = observation.loose
        if observation.sealed > 0 {
            guard let size = observation.verifiedPackSize, size > 0 else { throw BotError.invalid }
            let packed = observation.sealed.multipliedReportingOverflow(by: size)
            let combined = total.addingReportingOverflow(packed.partialValue)
            guard !packed.overflow, !combined.overflow else { throw BotError.invalid }
            total = combined.partialValue
        }
        return total - onHand
    }

    private struct Row: Decodable {
        struct Product: Decodable {
            let tenant_id: UUID
            let location_id: UUID
            let id: UUID
            let name: String
            let sku: String
            let barcode: String
        }
        let tenant_id: UUID
        let product_id: UUID
        let on_hand: Int32
        let version: Int64
        let updated_at: String
        let products: Product
    }

    static func decode(_ data: Data, tenant: UUID, location: UUID,
                       barcode: String, now: Date) throws -> RecordedStock {
        guard let rows = try? JSONDecoder().decode([Row].self, from: data) else { throw BotError.invalid }
        guard !rows.isEmpty else { throw BotError.missing }
        guard rows.count == 1, let row = rows.first else { throw BotError.invalid }
        let product = row.products
        guard row.tenant_id == tenant, product.tenant_id == tenant,
              product.location_id == location, row.product_id == product.id,
              product.barcode == barcode else { throw BotError.denied }
        let timestamp = (try? Date(row.updated_at, strategy: .iso8601))
            ?? (try? Date(row.updated_at, strategy: .iso8601.time(includingFractionalSeconds: true)))
        guard let updated = timestamp, updated <= now, row.on_hand >= 0, row.version >= 0,
              [product.name, product.sku].allSatisfy({
                  !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                  $0.rangeOfCharacter(from: .controlCharacters) == nil
              }) else { throw BotError.invalid }
        return RecordedStock(tenant: tenant, location: location, product: product.id,
                             name: product.name, sku: product.sku, barcode: barcode,
                             onHand: Int(row.on_hand), version: row.version, updated: updated)
    }
}
