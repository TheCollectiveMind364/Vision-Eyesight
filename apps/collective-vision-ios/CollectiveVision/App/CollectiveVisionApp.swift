import MWDATCore
import SwiftUI

@main
struct CollectiveVisionApp: App {
    @State private var vision: VisionViewModel
    @State private var count: CountSessionViewModel
    @State private var hive = HiveNodeViewModel()
    @State private var wearables: MetaWearablesConnectionModel?

    init() {
        var adapter: GlassesAdapter = PhoneCameraAdapter()
        var configuredModel: MetaWearablesConnectionModel?
        do {
            try Wearables.configure()
            configuredModel = MetaWearablesConnectionModel(wearables: Wearables.shared)
        } catch {
            NSLog("[CollectiveVision] Meta DAT unavailable; iPhone camera remains available: %@", error.localizedDescription)
        }
        _wearables = State(initialValue: configuredModel)

        let visionModel = VisionViewModel(adapter: adapter)
        _vision = State(initialValue: visionModel)

        // Real detector samples live frames and matches against local inventory.
        // Falls back to mock only if vision is not yet ready; production path is real.
        let visionRef = visionModel
        // latestFrame is published only after the privacy gate. The closure's
        // return type is the released frame, so a raw camera image cannot be passed.
        let detector = RealInventoryDetector(
            frameProvider: { () -> ReleasedFrame? in visionRef.latestFrame },
            productsProvider: {
                let saved = ((try? InventoryStore().load()) ?? nil) ?? []
                return SmithsWoodsCrossSeed.recognitionProducts(saved: saved)
            }
        )
        _count = State(initialValue: CountSessionViewModel(detector: detector))
    }

    var body: some Scene {
        WindowGroup {
            AccountAccessView { RootTabs(vision: vision, count: count, hive: hive, wearables: wearables) }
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
/// walk the shelves for a live count, keep the confirmed inventory, track deliveries and
/// purchases, then review differences. Hive is the node admin screen.
/// Tabs past the fifth appear under "More" on iPhone.
struct RootTabs: View {
    enum AppTab: Hashable { case vision, hive, count, inventory, deliveries, purchases, review }

    let vision: VisionViewModel
    let count: CountSessionViewModel
    let hive: HiveNodeViewModel
    let wearables: MetaWearablesConnectionModel?
    @State private var selection: AppTab = .vision

    var body: some View {
        tabs
            // The camera indicator must stay visible on every tab while the camera is,
            // or may still be, running (FIRST_SCREEN_UI_SPEC.md section 5).
            .safeAreaInset(edge: .top, spacing: 0) {
                if vision.cameraNeedsIndicator && !screenShowsOwnCameraIndicator {
                    CameraLiveBar(text: vision.cameraText) { selection = .vision }
                }
            }
            // A live count never keeps going after the camera stops, whatever tab is open.
            .onChange(of: vision.isCameraLive) { _, isLive in
                if !isLive { count.cameraStopped() }
            }
            .onGeometryChange(for: CGSize.self) { proxy in
                proxy.size
            } action: { size in
                vision.notePreviewLayoutChanged(to: size)
            }
            .onReceive(NotificationCenter.default.publisher(for: UIDevice.orientationDidChangeNotification)) { _ in
                vision.beginUnmappedTransition()
                Task { @MainActor in vision.endUnmappedTransition() }
            }
            .onAppear {
                UIDevice.current.beginGeneratingDeviceOrientationNotifications()
            }
    }

    /// Vision, and Count during a live session, already show a LIVE camera view.
    private var screenShowsOwnCameraIndicator: Bool {
        switch selection {
        case .vision: return true
        case .count: return (count.phase == .running || count.phase == .paused) && vision.isCameraLive
        case .hive, .inventory, .deliveries, .purchases, .review: return false
        }
    }

    private var tabs: some View {
        TabView(selection: $selection) {
            Tab("Vision", systemImage: "eyeglasses", value: AppTab.vision) {
                VisionScreen(model: vision, wearables: wearables)
            }
            Tab("Hive", systemImage: "network", value: AppTab.hive) {
                HiveAdminScreen(model: hive)
            }
            Tab("Count", systemImage: "dot.radiowaves.left.and.right", value: AppTab.count) {
                CountScreen(session: count, vision: vision)
            }
            Tab("Inventory", systemImage: "square.grid.3x3", value: AppTab.inventory) {
                InventoryScreen()
            }
            Tab("Deliveries", systemImage: "truck.box", value: AppTab.deliveries) {
                VendorScheduleScreen()
            }
            Tab("Purchases", systemImage: "doc.text.viewfinder", value: AppTab.purchases) {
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
            Tab("Review", systemImage: "checklist", value: AppTab.review) {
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
    RootTabs(
        vision: VisionViewModel(adapter: MockGlassesAdapter()),
        count: CountSessionViewModel(detector: MockItemDetector()),
        hive: HiveNodeViewModel(),
        wearables: nil
    )
}
