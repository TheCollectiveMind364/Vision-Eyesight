import SwiftUI

struct ProfileCapture: View {
    let vision: VisionViewModel
    let isBox: Bool
    @Binding var draft: ScanDraft
    @Binding var busy: Bool
    @State private var notice = ""

    var body: some View {
        Section {
            if vision.isCameraLive, let image = vision.latestFrame?.uiImage {
                Image(uiImage: image).resizable().scaledToFit().frame(maxWidth: .infinity, maxHeight: 168)
                    .overlay(alignment: .topLeading) {
                        Text("LIVE").font(.caption.bold()).padding(5).background(.red, in: Capsule())
                    }
                Button { Task { await capture() } } label: {
                    if busy { ProgressView("Reading the label…") }
                    else { Label("Scan front again", systemImage: "camera.viewfinder") }
                }.disabled(busy)
            } else { Text("Camera off. Start Vision to scan the label.") }
            if !notice.isEmpty { Text(notice).font(.footnote) }
            if !busy && !draft.options.isEmpty {
                DisclosureGroup("Choose printed words") {
                    ForEach(draft.options, id: \.self) { line in
                        Button(line) {
                            if draft.title.isEmpty { draft.title = line }
                            else if !draft.title.contains(line) { draft.title += " " + line }
                        }.buttonStyle(.borderless)
                    }
                    Button("Clear name") { draft.title = "" }.buttonStyle(.borderless)
                }
            }
        } header: { Text("Show one front label") }
        footer: { Text("Check the suggested text. Only text and a compact visual fingerprint are saved. No photo is kept.") }
        .task {
            guard vision.isCameraLive, !busy else { return }
            busy = true
            notice = "Turn the front label toward the camera now."
            try? await Task.sleep(for: .milliseconds(2000))
            busy = false
            guard !Task.isCancelled else { return }
            await capture()
        }
    }

    private func capture() async {
        guard !busy, vision.isCameraLive, let frame = vision.latestFrame, frame.uiImage != nil else { return }
        draft = .empty
        busy = true
        defer { busy = false }
        do {
            let result = try await ProductAppearance.read(frame, isBox: isBox)
            guard !Task.isCancelled else { return }
            draft = result.draft
            notice = result.guidance
        } catch {
            draft = .empty
            notice = "Couldn’t read the label. Please scan again."
        }
    }
}

extension ScanDraft {
    static var empty: Self { .init(title: "", unit: "item", notes: "", fingerprint: nil) }
}

struct ProductLearningSheet: View {
    let code: String
    let vision: VisionViewModel
    let location: String
    let inventory: InventoryScreenModel
    let saved: (InventoryProduct) -> Void
    @Environment(\.dismiss) private var dismiss
    @State var draft: ScanDraft
    @State private var price = ""
    @State private var working = false
    @State private var error: String?
    @State private var existing: UUID?
    @State private var alternate = false
    @State private var packID: UUID?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Label(code, systemImage: "barcode").font(.body.monospacedDigit())
                    if !inventory.products.isEmpty {
                        Picker("Definition", selection: $alternate) {
                            Text("New product").tag(false)
                            Text("New look").tag(true)
                        }.pickerStyle(.segmented)
                    }
                    if alternate {
                        Picker("Product", selection: $existing) {
                            Text("Select product").tag(UUID?.none)
                            ForEach(inventory.products) { p in
                                Text("\(p.name) · \(p.barcode ?? p.sku)").tag(Optional(p.id))
                            }
                        }.onChange(of: existing) { _, _ in packID = nil }
                        if let p = inventory.products.first(where: { $0.id == existing }) {
                            Picker("Packaging", selection: $packID) {
                                Text("Single").tag(UUID?.none)
                                ForEach(p.packages ?? []) { pack in
                                    Text("\(pack.size)-pack · \(pack.barcode)").tag(Optional(pack.id))
                                }
                            }
                        }
                    }
                }
                ProfileCapture(vision: vision, isBox: packID != nil, draft: $draft, busy: $working)
                Section {
                    TextField(alternate ? "Edition" : "Product name", text: $draft.title, axis: .vertical)
                    if !alternate {
                        Picker("One unit", selection: $draft.unit) {
                            ForEach(["bottle","can","box","bag","jar","pack","item"], id: \.self) {
                                Text($0.capitalized).tag($0)
                            }
                        }
                        TextField("Single price in USD (optional)", text: $price).keyboardType(.decimalPad)
                    }
                    TextField("Appearance", text: $draft.notes, axis: .vertical).lineLimit(3...9)
                } header: { Text("Review the draft") }
                footer: {
                    Text(alternate ? "Confirm only if this is the same product and size. The new code will identify that product." : "Locking protects the name, description and barcode. You can still add appearances and change prices. Starting stock is zero.")
                }.disabled(working)
                if let error { Text(error).foregroundStyle(.red) }
                Button(alternate ? "Confirm appearance" : "Confirm & lock") { save() }
                    .buttonStyle(.borderedProminent).disabled(!canSave)
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Verify product").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }

    private var canSave: Bool {
        !working && !draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && (!alternate || existing != nil)
    }

    private func save() {
        do {
            if alternate, let id = existing {
                let product = try inventory.addLook(id: id, packID: packID, code: code, draft: draft)
                saved(product)
            } else {
                let product = try inventory.register(name: draft.title, code: code, location: location,
                    unit: draft.unit, notes: draft.notes, fingerprint: draft.fingerprint,
                    priceCents: ProductDefinition.cents(price), lock: true)
                saved(product)
            }
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}
