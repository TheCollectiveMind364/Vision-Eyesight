import MWDATCore
import SwiftUI

@main
struct CollectiveVisionApp: App {
    @State private var vision: VisionViewModel
    @State private var hive = HiveNodeViewModel()
    @State private var wearables: MetaWearablesConnectionModel?

    init() {
        var configuredModel: MetaWearablesConnectionModel?
        var adapter: GlassesAdapter = MockGlassesAdapter()

        do {
            try Wearables.configure()
            // Wearables.shared is accessed only after successful SDK configuration.
            configuredModel = MetaWearablesConnectionModel(wearables: Wearables.shared)
            // Prefer the real Meta adapter so Open Eyes / Start Vision can stream from the glasses.
            // Frames stay on the phone. Nothing is recorded or uploaded.
            adapter = MetaGlassesAdapter(wearables: Wearables.shared)
        } catch {
            // Keep all non-DAT app features usable when SDK configuration is unavailable.
            NSLog("[CollectiveVision] Meta DAT unavailable; using mock mode: %@", error.localizedDescription)
        }

        _wearables = State(initialValue: configuredModel)
        _vision = State(initialValue: VisionViewModel(adapter: adapter))
    }

    var body: some Scene {
        WindowGroup {
            AccountAccessView { RootTabs(vision: vision, hive: hive, wearables: wearables) }
                .onOpenURL { url in
                    guard
                        wearables != nil,
                        let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
                        components.queryItems?.contains(where: { $0.name == "metaWearablesAction" }) == true
                    else {
                        return
                    }
                    Task {
                        do {
                            _ = try await Wearables.shared.handleUrl(url)
                        } catch {
                            NSLog("[CollectiveVision] Meta DAT callback failed: %@", error.localizedDescription)
                        }
                    }
                }
                .tint(HivePalette.copper)
                .preferredColorScheme(.dark)
        }
    }
}

/// App layout. Tabs follow the first experiment in docs/collective_food_operations_assistant.md:
/// upload purchases, walk the shelves for a count, then review differences.
struct RootTabs: View {
    let vision: VisionViewModel
    let hive: HiveNodeViewModel
    let wearables: MetaWearablesConnectionModel?

    var body: some View {
        TabView {
            Tab("Vision", systemImage: "eyeglasses") {
                VisionScreen(model: vision, wearables: wearables)
            }
            Tab("Hive", systemImage: "network") {
                HiveAdminScreen(model: hive)
            }
            Tab("Count", systemImage: "square.grid.3x3") {
                InventoryScreen()
            }
            Tab("Purchases", systemImage: "doc.text.viewfinder") {
                PlannedScreen(
                    title: "Purchases",
                    symbol: "doc.text.viewfinder",
                    summary: "Upload receipts and supplier invoices to build a purchase ledger.",
                    steps: [
                        "Snap or upload a receipt",
                        "Review extracted products, sizes, quantities, and costs",
                        "Fix anything flagged as unclear",
                        "Log items used, wasted, or moved",
                    ]
                )
            }
            Tab("Deliveries", systemImage: "truck.box") {
                VendorScheduleScreen()
            }
            Tab("Review", systemImage: "checklist") {
                PlannedScreen(
                    title: "Review",
                    symbol: "checklist",
                    summary: "Compare the camera estimate, the purchase ledger, and a person's count.",
                    steps: [
                        "See where the numbers disagree",
                        "Confirm what a number means: set to, add, or remove",
                        "Approve changes; history is never erased",
                        "Two-week test results side by side",
                    ]
                )
            }
        }
    }
}

#Preview {
    RootTabs(vision: VisionViewModel(adapter: MockGlassesAdapter()), hive: HiveNodeViewModel(), wearables: nil)
}
