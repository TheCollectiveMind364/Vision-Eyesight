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
                VendorScheduleScreen()
                    .tabItem {
                        Label("Deliveries", systemImage: "truck.box")
                    }
            }
            .tint(.cyan)
            .preferredColorScheme(.dark)
        }
    }
}
