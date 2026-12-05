import SwiftUI

@main
struct CollectiveVisionApp: App {
    var body: some Scene {
        WindowGroup {
            TabView {
                VisionScreen()
                    .tabItem {
                        Label("Vision", systemImage: "eye")
                    }
                InventoryScreen()
                    .tabItem {
                        Label("Inventory", systemImage: "shippingbox")
                    }
            }
            .tint(.cyan)
            .preferredColorScheme(.dark)
        }
    }
}
