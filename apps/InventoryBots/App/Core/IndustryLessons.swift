import Foundation

enum Industry: String, CaseIterable, Identifiable, Sendable {
    case convenience = "Convenience stores"
    case grocery = "Grocery stores"
    case restaurant = "Restaurants"
    case warehouse = "Warehouses"

    var id: String { rawValue }

    var lessons: [InventoryLesson] {
        switch self {
        case .convenience:
            [
                .init("COLD", "Cooler and back stock", .practice,
                      ["cooler", "back stock", "drink display", "bottle count"],
                      "Count each physical zone once. Convert sealed packs using the verified bottle count. Add loose bottles outside packs and actual contents of opened packs. A repeat view of the same cooler adds nothing. Ask for a missing conversion."),
                .init("VENDOR", "Vendor-owned displays", .practice,
                      ["consignment", "vendor owned", "store owned", "vendor display"],
                      "For a store-owned count, separate consigned stock from purchased stock even when they share a shelf. Check the agreement and receiving records. Keep ownership unknown if the split cannot be established."),
                .init("SHIFT", "Reconcile a shift change", .practice,
                      ["shift change", "shift count", "shift opening", "shift close"],
                      "Align the opening balance and movement cutoff. Add accepted receipts and subtract completed sales and recorded losses once. Ignore voids that never changed stock. Compare the result with an independent closing count.")
            ]
        case .grocery:
            [
                .init("TARE", "Weighed produce and tare", .practice,
                      ["tare", "produce scale", "gross weight", "net weight"],
                      "Use a single weight unit. Subtract container weight for every included container from gross weight. If the scale already applied tare, use its net reading directly. Without required tare or a verified net reading, net weight is unknown."),
                .init("HOLD", "Separate held lots", .practice,
                      ["held lot", "on hold", "released lots", "held units", "quarantined"],
                      "Track total physical stock and available stock separately. Remove held units from available stock only if the starting quantity included them. Never assume a hold has been released. Check for overlap between hold categories."),
                .init("DISPLAY", "Overlapping grocery displays", .practice,
                      ["endcap", "produce display", "display subtotal", "shelf subtotal"],
                      "Check which displays a subtotal already includes. Count disjoint areas once. Moving stock to an endcap changes placement, not the store total. A second scan of an included display adds nothing.")
            ]
        case .restaurant:
            [
                .init("YIELD", "Recipe yield and portions", .practice,
                      ["portions", "recipe yield", "portion size", "usable yield"],
                      "Use verified usable prepared quantity after trim or cooking. Divide by the standard portion size in matching units and round down to whole portions. Raw weight alone cannot establish prepared yield."),
                .init("PREP", "Track ingredients through prep", .practice,
                      ["prep batch", "raw inventory", "prep transfer", "prepared batch"],
                      "Deduct the amount issued to prep from raw inventory once. Keep the prepared batch in its own unit. Do not add finished portions back to raw ingredients or deduct a second time when the dish sells."),
                .init("PANTRY", "Open containers and pantry units", .practice,
                      ["open container", "pantry count", "unopened bags", "partial bags"],
                      "Multiply full containers by the verified net amount per container. Add only the measured remainder of open containers in the same unit. A visual estimate or missing conversion is insufficient for an exact total.")
            ]
        case .warehouse:
            [
                .init("PALLET", "Pallets, cartons and eaches", .practice,
                      ["pallet", "pallets", "cartons per pallet", "eaches"],
                      "Multiply full pallets by verified cartons per pallet. Add extra sealed cartons outside those pallets. Multiply the carton total by units per carton and add loose units once. Verify each conversion and count partial pallets separately."),
                .init("ALLOC", "Available to pick", .practice,
                      ["available to pick", "allocated", "pickable", "reserved units"],
                      "Start with the physical balance for that bin. Subtract reserved and blocked stock once, accounting for overlap. Never subtract reservations again from an already net balance. Ask when overlap is unknown."),
                .init("DOCK", "Short receipts at the dock", .practice,
                      ["receiving dock", "dock receipt", "short shipment", "packing slip"],
                      "Compare the packing slip with units physically received. For accepted stock exclude rejected units from the received quantity. Keep unreceived and rejected quantities separate and reconcile against the purchase order.")
            ]
        }
    }
}
