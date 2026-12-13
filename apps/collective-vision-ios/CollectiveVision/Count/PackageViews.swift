import SwiftUI

struct LinkPackageSheet: View {
    let code: String
    let inventory: InventoryScreenModel
    let vision: VisionViewModel
    @State var draft: ScanDraft
    let saved: (PackageScan) -> Void
    @State private var busy = false
    @State private var price = ""
    @Environment(\.dismiss) private var dismiss
    @State private var selected: UUID?
    @State private var size = 6
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Outer barcode") {
                    Label(code, systemImage: "barcode").font(.body.monospacedDigit())
                }
                Section {
                    if inventory.products.isEmpty {
                        Text("Scan and name one individual bottle first. Then return to this outer barcode.")
                    } else {
                        Picker("Individual product", selection: $selected) {
                            Text("Choose a product").tag(UUID?.none)
                            ForEach(inventory.products) { product in
                                Text("\(product.name) · \(product.barcode ?? product.sku)").tag(Optional(product.id))
                            }
                        }.pickerStyle(.navigationLink)
                        Stepper("Units per sealed pack · \(size)", value: $size, in: 2...1000)
                        Picker("Common pack sizes", selection: $size) {
                            ForEach(Array(Set([4, 6, 12, 24, size])).sorted(), id: \.self) { n in Text("\(n)").tag(n) }
                        }.pickerStyle(.segmented)
                    }
                } footer: {
                    Text("Choose the exact bottle size and flavor. This saves the packaging link without changing stock.")
                }
                if let product = inventory.products.first(where: { $0.id == selected }) {
                    ProfileCapture(vision: vision, isBox: true, draft: $draft, busy: $busy)
                    Section {
                        TextField("Pack appearance", text: $draft.notes, axis: .vertical).lineLimit(2...6)
                        TextField("Price for this pack in USD (optional)", text: $price).keyboardType(.decimalPad)
                        Text("One sealed pack contains \(size) × \(product.name).")
                        Button("Link & lock \(size)-pack") {
                            do {
                                let updated = try inventory.linkPackage(productID: product.id, code: code, size: size,
                                    definition: ProductDefinition(locked: true, priceCents: try ProductDefinition.cents(price),
                                        unit: "pack", notes: draft.notes, fingerprint: draft.fingerprint))
                                guard let pack = updated.packages?.first(where: { $0.barcode == code }) else { return }
                                saved(PackageScan(product: updated, pack: pack))
                                dismiss()
                            } catch { self.error = error.localizedDescription }
                        }.disabled(busy)
                    }
                }
                if let error { Text(error).foregroundStyle(.red) }
            }
            .navigationTitle("Link pack").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}

struct PackageReview: View {
    let count: PackageCount
    let confirm: (PackageCount) -> Void
    @State private var draft: PackageCount
    @State private var editing = false

    init(count: PackageCount, confirm: @escaping (PackageCount) -> Void) {
        self.count = count
        self.confirm = confirm
        _draft = State(initialValue: count)
    }

    var body: some View {
        Section {
            Label(count.name, systemImage: "shippingbox").font(.headline)
            if count.confirmed && !editing {
                ForEach(count.packs) { pack in
                    Text("\(count.sealed[pack.id] ?? 0) sealed × \(pack.size) units")
                }
                Text("\(count.openedUnits) in opened packs · \(count.loose) loose")
                LabeledContent("Total units", value: "\(count.units ?? 0)").bold()
                Button("Edit breakdown") { draft = count; editing = true }
            } else {
                ForEach(draft.packs) { pack in
                    VStack(alignment: .leading) {
                        Text(pack.barcode).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        Stepper("Sealed \(pack.size)-packs · \(draft.sealed[pack.id] ?? 0)",
                                value: Binding(get: { draft.sealed[pack.id] ?? 0 },
                                               set: { draft.sealed[pack.id] = $0 }), in: 0...9999)
                    }
                }
                Stepper("Units in open packs · \(draft.openedUnits)", value: $draft.openedUnits, in: 0...9999)
                Stepper("Loose units · \(draft.loose)", value: $draft.loose, in: 0...9999)
                Text("For an opened pack, set its sealed count to zero and enter only the units left. Include loose items from earlier in this area.")
                    .font(.footnote).foregroundStyle(.secondary)
                Button("Confirm \(draft.units ?? 0) units") { confirm(draft); editing = false }
                    .buttonStyle(.borderedProminent).disabled(draft.units == nil)
                if editing { Button("Cancel edits") { draft = count; editing = false } }
            }
        } header: { Text(count.confirmed ? "Package breakdown" : "Check packaging · excluded until confirmed") }
        footer: { Text("This breakdown replaces all automatic counts for this product in this area. Repeat scans of the same pack code won’t add units.") }
        .onChange(of: count.seen) { _, _ in draft = count; editing = false }
    }
}
