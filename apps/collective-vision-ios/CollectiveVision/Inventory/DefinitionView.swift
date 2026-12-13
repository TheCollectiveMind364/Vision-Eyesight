import SwiftUI

struct DefinitionLink: View {
    let model: InventoryScreenModel
    let vision: VisionViewModel
    let product: InventoryProduct
    let pack: ProductPackage?
    var body: some View {
        let def = product.profile(pack?.id)
        NavigationLink {
            DefinitionView(model: model, vision: vision, product: product, pack: pack)
        } label: {
            HStack {
                Image(systemName: def.locked ? "lock.fill" : "square.and.pencil")
                VStack(alignment: .leading) {
                    Text(product.name)
                    Text(pack.map { "\($0.size)-pack · \($0.barcode)" } ?? "Single · \(product.barcode ?? product.sku)")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if let cents = def.priceCents {
                    Text((Double(cents) / 100).formatted(.currency(code: "USD"))).monospacedDigit()
                }
            }
        }
    }
}

private struct DefinitionView: View {
    let model: InventoryScreenModel
    let vision: VisionViewModel
    let product: InventoryProduct
    let pack: ProductPackage?
    @State private var price = ""
    @State private var notes = ""
    @State private var draft = ScanDraft.empty
    @State private var adding = false
    @State private var working = false
    @State private var message = ""

    private var profile: ProductDefinition {
        (model.products.first { $0.id == product.id } ?? product).profile(pack?.id)
    }

    var body: some View {
        Form {
            Section {
                Text(product.name).font(.headline)
                LabeledContent("Unit", value: pack.map { "\($0.size)-pack" } ?? profile.unit)
                LabeledContent("Barcode", value: pack?.barcode ?? product.barcode ?? "None")
                Text((pack?.id ?? product.id).uuidString).font(.caption2.monospaced()).textSelection(.enabled)
                if profile.locked {
                    Label("Verified and locked", systemImage: "lock.fill").foregroundStyle(.green)
                    Text(profile.notes.isEmpty ? "No description recorded" : profile.notes)
                } else {
                    TextField("Appearance", text: $notes, axis: .vertical)
                }
                TextField("Selling price in USD", text: $price).keyboardType(.decimalPad)
                Button(profile.locked ? "Save price" : "Verify & lock") {
                    do {
                        var update = profile
                        update.priceCents = try ProductDefinition.cents(price)
                        if !update.locked { update.notes = notes; update.locked = true }
                        _ = try model.saveProfile(id: product.id, packID: pack?.id, profile: update)
                        message = "Saved on this iPhone."
                    } catch { message = error.localizedDescription }
                }
            }
            if !message.isEmpty { Text(message).font(.footnote) }
            Section("Other appearances") {
                ForEach(profile.looks) { look in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(look.title).bold()
                        Text(look.barcode ?? "Same barcode").font(.caption.monospaced())
                        Text(look.text).font(.subheadline)
                    }
                }
                Button(adding ? "Cancel" : "Add a look with the same barcode") {
                    draft = .empty
                    adding.toggle()
                }.disabled(working)
                Text("For a different barcode, scan it in Count and select Verify product → New look.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            if adding {
                ProfileCapture(vision: vision, isBox: pack != nil || profile.unit == "box", draft: $draft, busy: $working)
                Section {
                    TextField("Edition", text: $draft.title)
                    TextField("Visible features", text: $draft.notes, axis: .vertical)
                    Button("Confirm additional appearance") {
                        do {
                            _ = try model.addLook(id: product.id, packID: pack?.id, code: nil, draft: draft)
                            adding = false
                            message = "Appearance added. Original preserved."
                        } catch { message = error.localizedDescription }
                    }.disabled(working || draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .navigationTitle("Product definition")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            notes = profile.notes
            price = profile.priceCents.map { String(format: "%.2f", Double($0) / 100) } ?? ""
        }
    }
}
