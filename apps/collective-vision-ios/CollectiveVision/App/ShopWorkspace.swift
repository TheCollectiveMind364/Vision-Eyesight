import SwiftUI

private struct LocalShop: Codable, Identifiable, Hashable {
    var id = UUID()
    let name: String
    var scope: ShopScope { .local(id) }
}

struct LocalShopChooser<Content: View>: View {
    @ViewBuilder let content: (ShopScope) -> Content
    let exit: () -> Void
    @AppStorage("localShops.v1") private var index = Data()
    @Environment(\.scenePhase) private var scenePhase
    @State private var selected: LocalShop?
    @State private var practice = false
    @State private var editing = false
    @State private var target: LocalShop?
    @State private var name = ""
    @State private var pin = ""
    @State private var confirmation = ""
    @State private var error: String?
    @State private var leaving = false
    private var shops: [LocalShop]? {
        index.isEmpty ? [] : try? JSONDecoder().decode([LocalShop].self, from: index)
    }

    var body: some View {
        Group {
            if practice || selected != nil {
                VStack(spacing: 0) {
                    HStack {
                        Label(selected?.name ?? "Practice · This phone", systemImage: practice ? "flask" : "storefront")
                            .font(.subheadline.bold())
                        Spacer()
                        Button("Switch shop") { leaving = true }.font(.subheadline)
                    }.padding(.horizontal).padding(.vertical, 8)
                    if let selected { content(selected.scope).id(selected.id) }
                    else if practice { content(.practice).id("practice") }
                }
                .confirmationDialog("Leave this shop? Unsaved counts and drafts will close.", isPresented: $leaving, titleVisibility: .visible) {
                    Button("Leave shop", role: .destructive) { close() }
                }
            } else {
                NavigationStack {
                    List {
                        Section("On this iPhone") {
                            if let shops {
                                ForEach(shops) { shop in
                                    Button { target = shop; editing = true } label: {
                                        Label(shop.name, systemImage: "lock.fill")
                                    }
                                }
                                Button { target = nil; editing = true } label: {
                                    Label("Create shop", systemImage: "plus.circle")
                                }
                            } else { Text("Shop list unavailable. No shop was opened.") }
                        }
                        Section {
                            Button("Practice inventory") { practice = true }
                        } footer: {
                            Text("Practice keeps earlier tests separate. New shops start empty and have their own PIN. Data stays on this phone. Shop names are visible here.")
                        }
                        Button("Back to sign in", action: exit)
                    }.navigationTitle("Choose a shop")
                    .sheet(isPresented: $editing, onDismiss: clearForm) { entry }
                }
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { editing = false; clearForm(); close() }
        }
    }

    private var entry: some View {
        NavigationStack {
            Form {
                if let target { Text(target.name).bold() }
                else { TextField("Shop name", text: $name) }
                SecureField("Shop PIN · 6 or more digits", text: $pin).keyboardType(.numberPad)
                if target == nil {
                    SecureField("Confirm PIN", text: $confirmation).keyboardType(.numberPad)
                    Text("Keep this PIN safe. There is no recovery for this device-only shop. This is separate from manager approval.")
                        .font(.footnote)
                }
                if let error { Text(error).foregroundStyle(.red) }
                Button(target == nil ? "Create shop" : "Open shop", action: enter)
            }
            .navigationTitle(target == nil ? "New shop" : "Unlock shop")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { editing = false } } }
        }
    }

    private func enter() {
        guard var list = shops else { return }
        if let target {
            let vault = ManagerPINVault(account: target.scope.accessAccount)
            guard vault.verify(pin: pin) == target.id.uuidString else {
                pin = ""; error = "Unable to unlock. After five attempts, wait 30 seconds."; return
            }
            selected = target
        } else {
            let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty, !list.contains(where: { $0.name.localizedCaseInsensitiveCompare(title) == .orderedSame })
                else { error = "Choose a unique shop name."; return }
            guard pin == confirmation, pin.count >= 6, pin.allSatisfy(\.isNumber)
                else { error = "Enter the same PIN of at least six digits twice."; return }
            let shop = LocalShop(name: title)
            list.append(shop)
            do {
                let encoded = try JSONEncoder().encode(list)
                try ManagerPINVault(account: shop.scope.accessAccount).enroll(managerID: shop.id.uuidString, pin: pin)
                index = encoded
                selected = shop
            } catch { self.error = "Could not save this shop securely."; return }
        }
        editing = false
        clearForm()
    }

    private func close() { selected = nil; practice = false; leaving = false }
    private func clearForm() { pin = ""; confirmation = ""; name = ""; error = nil; target = nil }
}

struct ShopWorkspace: View {
    let scope: ShopScope
    let wearables: MetaWearablesConnectionModel?
    @State private var session: ShopSession?

    var body: some View {
        Group {
            if let session {
                RootTabs(vision: session.vision, count: session.count, hive: session.hive,
                         wearables: wearables, inventory: session.catalog, scope: scope)
            } else { ProgressView("Opening shop…") }
        }
        .onAppear { if session == nil { session = ShopSession(scope: scope) } }
        .onDisappear {
            guard let old = session else { return }
            old.count.startOver()
            session = nil
            Task { await old.vision.closeEyes() }
        }
    }
}

@MainActor private final class ShopSession {
    let catalog: InventoryScreenModel
    let vision: VisionViewModel
    let count: CountSessionViewModel
    let hive = HiveNodeViewModel()

    init(scope: ShopScope) {
        let store = scope.inventory()
        let inventory = InventoryScreenModel(store: store)
        // PhoneCameraAdapter is raw ingress. VisionViewModel publishes only a
        // ReleasedFrame from FramePrivacyGate. A withheld frame stays nil.
        let camera = VisionViewModel(adapter: PhoneCameraAdapter())
        catalog = inventory
        vision = camera
        count = CountSessionViewModel(detector: RealInventoryDetector(
            frameProvider: { () -> (Int, ReleasedFrame)? in
                guard let released = camera.latestFrame else { return nil }
                return (camera.frameSequence, released)
            },
            productsProvider: { inventory.products }, store: store))
    }
}
