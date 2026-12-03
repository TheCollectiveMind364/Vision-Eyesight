import SwiftUI

@main
struct CollectiveVisionApp: App {
    @State private var vision = VisionViewModel(adapter: MockGlassesAdapter())

    var body: some Scene {
        WindowGroup {
            RootTabs(vision: vision)
        }
    }
}

/// App layout. Tabs follow the first experiment in docs/collective_food_operations_assistant.md:
/// upload purchases, walk the shelves for a count, then review differences.
struct RootTabs: View {
    let vision: VisionViewModel

    var body: some View {
        TabView {
            Tab("Vision", systemImage: "eyeglasses") {
                VisionScreen(model: vision)
            }
            Tab("Count", systemImage: "square.grid.3x3") {
                PlannedScreen(
                    title: "Count",
                    symbol: "square.grid.3x3",
                    summary: "Walk a storage area with the glasses or phone camera and get an estimate of visible products.",
                    steps: [
                        "Pick a location (Freezer 1, Dry Storage 1, …)",
                        "Capture a walkthrough",
                        "See estimated items, counts, and confidence",
                        "Stock the camera can't see is marked unknown",
                    ]
                )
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
    RootTabs(vision: VisionViewModel(adapter: MockGlassesAdapter()))
}
