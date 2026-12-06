import SwiftUI

@main
struct CollectiveVisionApp: App {
    @State private var vision = VisionViewModel(adapter: MockGlassesAdapter())

    var body: some Scene {
        WindowGroup {
            RootTabs(vision: vision)
                .tint(HivePalette.copper)
                .preferredColorScheme(.dark)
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
        .tint(HivePalette.copper)
        .toolbarBackground(HivePalette.surface, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }
}

enum HivePalette {
    static let background = Color(red: 0.035, green: 0.039, blue: 0.047)
    static let surface = Color(red: 0.085, green: 0.086, blue: 0.090)
    static let raised = Color(red: 0.12, green: 0.115, blue: 0.11)
    static let copper = Color(red: 0.72, green: 0.47, blue: 0.34)
    static let copperSoft = Color(red: 0.83, green: 0.67, blue: 0.56)
    static let crimson = Color(red: 0.62, green: 0.22, blue: 0.23)
    static let text = Color(red: 0.94, green: 0.92, blue: 0.89)
}

#Preview {
    RootTabs(vision: VisionViewModel(adapter: MockGlassesAdapter()))
}
