import Foundation

/// Static, versioned operating guidance shared across bots. No company input is stored here.
struct InventoryLesson: Identifiable, Sendable {
    enum Basis: String, Sendable {
        case workflow = "docs/INVENTORY_GLASS_WORKFLOW.md"
        case vision = "docs/inventory/PHYSICAL_OBJECT_OBSERVATION_CONTRACT.md"
        case stock = "inventory_service/migrations/0001_tenant_core.sql"
        case drafts = "inventory_service/migrations/0002_count_drafts.sql"
        case practice = "Proposed practice · Confirm the shop’s policy"
    }

    let id: String
    let title: String
    let basis: Basis
    let keywords: [String]
    let guidance: String

    init(_ id: String, _ title: String, _ basis: Basis, _ terms: [String], _ guidance: String) {
        self.id = id
        self.title = title
        self.basis = basis
        self.keywords = terms
        self.guidance = guidance
    }

    var citation: String { "\(id) · v\(InventoryGuide.version) · \(basis.rawValue)" }
    var entry: String { "\(title)\n\(guidance)\n\(citation)" }
}

enum InventoryGuide {
    static let version = "0.2"
    static let lessons: [InventoryLesson] = [
        .init("SCOPE", "Choose a business and location", .stock,
              ["tenant", "company", "shop", "location", "permission", "access", "switch shops"],
              "Verify the active account, business and location before looking up stock. A matching barcode does not grant access. If membership changes, discard the pending result and check access again."),
        .init("IDENTITY", "Identify similar products", .workflow,
              ["barcode", "barcodes", "sku", "upc", "flavor", "flavour", "variant", "seasonal", "label", "identify"],
              "Preserve leading zeros. Compare the exact code, size, flavor and packaging with the approved catalog. Ask for a second view or human confirmation when variants conflict. Never silently create a duplicate or change a locked match."),
        .init("VISIBLE", "Count visible objects once", .vision,
              ["camera", "hidden", "occluded", "overlap", "behind", "double count", "double counting", "twice", "repeated frames"],
              "A readable label identifies a product. Count distinct physical units only. Repeated frames of one item add no units. Change the viewing angle or request a manual count for obscured rows. Keep unseen quantities unknown."),
        .init("PACKS", "Separate sealed packs and loose units", .practice,
              ["pack", "packs", "loose", "six pack", "sealed", "case", "cases", "carton", "opened", "partial", "singles"],
              "Verify the selling unit and pack size first. Multiply sealed packs by verified units per pack, then add loose units and remaining contents of opened packs once. Exclude bottles inside sealed packs from loose stock. For example, one sealed six-pack plus eight loose bottles gives 14 bottles. Keep pack pricing separate."),
        .init("ACTION", "Set, receive or deduct", .workflow,
              ["set on hand", "set count", "receive", "deduct", "add stock", "adjust", "adjustment", "i counted"],
              "Ask which operation the person intends and read back the new balance. Starting at 20, setting the count to 15 gives 15, receiving 15 gives 35 and deducting 15 gives 5. A spoken number alone never authorizes a change."),
        .init("BALANCE", "Interpret recorded stock", .stock,
              ["on hand", "stock level", "balance", "zero", "missing record", "how many", "how much"],
              "Report the recorded quantity with its location, stock version and update time when verified. Missing records mean unknown. Only an explicit zero means zero recorded stock. A ledger update does not verify the current physical count."),
        .init("RECOUNT", "Investigate a discrepancy", .practice,
              ["variance", "difference", "discrepancy", "discrepancies", "missing", "short", "shrinkage", "recount", "mismatch"],
              "Recount independently before showing the expected balance. Compare the same product, unit, location and stock version. Subtract recorded units from physical units. Check sales, deliveries, transfers and damaged goods around the count time before proposing a cause. A shortage alone does not establish theft."),
        .init("STALE", "Handle a count interrupted by stock movement", .drafts,
              ["stale", "draft", "stock moved", "during a count", "version", "concurrent", "interrupted"],
              "A count draft is a proposal. If the balance changed during counting, pause the affected line, refresh the recorded version and verify intervening movements. Have a person review the corrected count before submitting again."),
        .init("APPROVAL", "Check approval requirements", .stock,
              ["approve", "approval", "manager", "threshold", "authorization", "post changes", "pending"],
              "Check the business’s active approval policy and the person’s role. A suggestion or pending request does not change stock. Never assume a universal approval threshold. If a second reviewer is required, the requester cannot approve their own request."),
        .init("RECEIVING", "Check an incoming delivery", .practice,
              ["delivery", "deliveries", "receiving", "shipment", "invoice", "purchase order", "supplier", "vendor"],
              "Match the delivery to the order and receiving location. Check actual quantities, pack conversions, damage and shortages. Separate accepted units from disputed units. Check whether the delivery was already recorded before proposing a receipt."),
        .init("TRANSFER", "Reconcile a transfer", .practice,
              ["transfer", "transfers", "in transit", "move stock", "moved stock"],
              "Confirm origin, destination, item, unit, quantity and transfer reference. Reconcile sent and received quantities separately. Keep unconfirmed arrivals in transit under the shop’s policy. Do not count the same units at both locations."),
        .init("RETURNS", "Handle returns and damage", .practice,
              ["return", "returns", "refund", "damaged", "damage", "waste", "write off", "broken"],
              "Record the item, quantity, condition, reason and reference. Separate sellable, held and discarded units. A refund alone does not prove an item returned to the shelf. Ask an authorized person to approve the disposition."),
        .init("LOTS", "Review dates and lots", .practice,
              ["expire", "expired", "expiration", "expiry", "lot", "lots", "rotation", "fefo"],
              "Check the exact lot, printed date type, location and quantity. Flag unreadable dates for review. Apply the business’s approved rotation and hold rules. Do not infer a date from appearance or decide sale eligibility from an uncertain label."),
        .init("REORDER", "Prepare a replenishment review", .practice,
              ["reorder", "order more", "restock", "replenishment", "low stock", "minimum", "lead time", "stockout"],
              "Check the approved minimum, usable stock, committed units, confirmed inbound orders, supplier lead time and order multiples. A gap below minimum is not automatically the order quantity. Ask for missing inputs and owner approval before any purchase.")
    ] + Industry.allCases.flatMap(\.lessons)

    private static func normalize(_ text: String) -> String {
        text.lowercased().split { !$0.isLetter && !$0.isNumber }.joined(separator: " ")
    }

    static func search(_ text: String) -> [InventoryLesson] {
        let key = normalize(text)
        guard !key.isEmpty else { return [] }
        let question = " " + key + " "
        return lessons.compactMap { lesson -> (InventoryLesson, Int)? in
            if key == lesson.id.lowercased() || key == normalize(lesson.title) { return (lesson, 1000) }
            let terms = lesson.keywords.filter { question.contains(" " + $0 + " ") }
            let score = terms.reduce(0) { $0 + $1.split(separator: " ").count }
            let industryWeight = Industry.allCases.contains { industry in industry.lessons.contains { $0.id == lesson.id } } ? 2 : 0
            return score == 0 ? nil : (lesson, score + industryWeight)
        }.sorted { lhs, rhs in
            lhs.1 == rhs.1 ? lhs.0.id < rhs.0.id : lhs.1 > rhs.1
        }.map { $0.0 }
    }

    static func reference(for question: String) -> String {
        search(question).prefix(2).map(\.entry).joined(separator: "\n\n")
    }
}
