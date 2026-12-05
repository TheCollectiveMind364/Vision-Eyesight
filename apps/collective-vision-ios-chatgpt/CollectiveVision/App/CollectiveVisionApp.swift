import SwiftUI

@main
struct CollectiveVisionApp: App {
    var body: some Scene {
        WindowGroup {
            VisionScreen()
                .preferredColorScheme(.dark)
        }
    }
}
