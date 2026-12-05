import SwiftUI
import Observation
import VisionKit

@MainActor
@Observable
final class InventoryScreenModel {
    private let store = InventoryStore()
    var isScannerPresented = false
    var isEditorPresented = false
    var searchText = ""
    var draftName = ""
    var draftSKU = ""
    var draftLocation = ""
    var draftBarcode = ""
    var draftDescription = ""
    var products: [InventoryProduct] = [
        InventoryProduct(name: "Paper Towels — 6 Roll", sku: "PT-006", location: "Stockroom A", quantity: 20),
        InventoryProduct(name: "Hand Soap — 500 mL", sku: "HS-500", location: "Stockroom A", quantity: 8),
        InventoryProduct(name: "Coffee Beans — 1 kg", sku: "CB-1000", location: "Stockroom B", quantity: 3)
    ]
    var selectedProductID: UUID?
    var operation: InventoryOperation = .setOnHand
    var enteredQuantity = "0"
    var pendingChange: InventoryChange?
    var lastConfirmation: String?
    var errorMessage: String?

    init() {
        do {
            if let saved = try store.load() {
                products = saved
            } else {
                try store.save(products)
            }
        } catch {
            errorMessage = "Local inventory could not be loaded: \(error.localizedDescription)"
        }
    }

    func acceptScannedBarcode(_ code: String) {
        isScannerPresented = false
        if let existing = products.first(where: { $0.barcode == code || $0.sku == code }) {
            selectedProductID = existing.id
            lastConfirmation = "Found \(existing.name) (\(code))."
            errorMessage = nil
            return
        }
        let product = InventoryProduct(name: "New scanned item", sku: code, location: "Unassigned", quantity: 0, barcode: code)
        products.append(product)
        selectedProductID = product.id
        persist("Barcode \(code) added as a new item. Add its name and details.")
    }

    private func persist(_ successMessage: String) {
        do {
            try store.save(products)
            lastConfirmation = successMessage
            errorMessage = nil
        } catch {
            errorMessage = "Could not save inventory on this phone: \(error.localizedDescription)"
        }
    }

    var filteredProducts: [InventoryProduct] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return products }
        return products.filter {
            $0.name.localizedCaseInsensitiveContains(query)
                || $0.sku.localizedCaseInsensitiveContains(query)
                || $0.location.localizedCaseInsensitiveContains(query)
                || ($0.barcode?.localizedCaseInsensitiveContains(query) ?? false)
                || ($0.description?.localizedCaseInsensitiveContains(query) ?? false)
        }
    }

    func beginEditing(_ product: InventoryProduct) {
        selectedProductID = product.id
        draftName = product.name
        draftSKU = product.sku
        draftLocation = product.location
        draftBarcode = product.barcode ?? ""
        draftDescription = product.description ?? ""
        isEditorPresented = true
    }

    func saveProductDetails() {
        let name = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
        let sku = draftSKU.trimmingCharacters(in: .whitespacesAndNewlines)
        let location = draftLocation.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, !sku.isEmpty, !location.isEmpty,
              let id = selectedProductID,
              let index = products.firstIndex(where: { $0.id == id }) else {
            errorMessage = "Name, SKU, and location are required."
            return
        }
        let barcode = draftBarcode.trimmingCharacters(in: .whitespacesAndNewlines)
        let duplicate = products.contains {
            $0.id != id && ((!barcode.isEmpty && $0.barcode == barcode) || $0.sku == sku)
        }
        guard !duplicate else {
            errorMessage = "That SKU or barcode is already assigned to another product."
            return
        }
        products[index].name = name
        products[index].sku = sku
        products[index].location = location
        products[index].barcode = barcode.isEmpty ? nil : barcode
        let description = draftDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        products[index].description = description.isEmpty ? nil : description
        persist("Updated product details for \(name).")
        if errorMessage == nil { isEditorPresented = false }
    }

    var selectedProduct: InventoryProduct? {
        products.first { $0.id == selectedProductID }
    }

    var previewChange: InventoryChange? {
        guard let product = selectedProduct,
              let entered = Int(enteredQuantity),
              let result = operation.resultingQuantity(current: product.quantity, entered: entered) else {
            return nil
        }
        return InventoryChange(
            productID: product.id,
            operation: operation,
            enteredQuantity: entered,
            previousQuantity: product.quantity,
            newQuantity: result
        )
    }

    func requestConfirmation() {
        errorMessage = nil
        guard let change = previewChange else {
            errorMessage = "Enter a valid quantity. A deduction cannot exceed current stock."
            return
        }
        pendingChange = change
    }

    func confirmChange() {
        guard let change = pendingChange,
              let index = products.firstIndex(where: { $0.id == change.productID }),
              products[index].quantity == change.previousQuantity else {
            errorMessage = "Stock changed or the item is no longer available. Review the count again."
            pendingChange = nil
            return
        }
        products[index].quantity = change.newQuantity
        persist("Saved locally: \(products[index].name) is now \(change.newQuantity).")
        pendingChange = nil
    }
}

struct InventoryScreen: View {
    @State private var model = InventoryScreenModel()
    @State private var showSquareSetup = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Label("Phone-only inventory workflow", systemImage: "iphone")
                        .font(.subheadline.weight(.semibold))
                    Text("Inventory is stored on this iPhone for offline use. No server sync is connected.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Section("POS integration") {
                    Button { showSquareSetup = true } label: {
                        Label("Connect Square POS", systemImage: "square.grid.2x2")
                    }
                    Text("Square catalog import is being prepared. Secure seller authorization and live sync are not connected yet.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Section {
                    Button { model.isScannerPresented = true } label: {
                        Label("Scan product barcode", systemImage: "barcode.viewfinder")
                    }
                }
                Section("Stock list") {
                    ForEach(model.filteredProducts) { product in
                        Button {
                            model.selectedProductID = product.id
                            model.lastConfirmation = nil
                            model.errorMessage = nil
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(product.name).foregroundStyle(.primary)
                                    Text("\(product.sku) · \(product.location)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    if let description = product.description, !description.isEmpty {
                                        Text(description)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                    }
                                }
                                Spacer()
                                Text("\(product.quantity)")
                                    .font(.title3.monospacedDigit().bold())
                                    .foregroundStyle(product.quantity <= 5 ? .orange : .cyan)
                                if model.selectedProductID == product.id {
                                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.cyan)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    if model.filteredProducts.isEmpty {
                        ContentUnavailableView.search(text: model.searchText)
                    }
                }
                Section("Adjust stock") {
                    Picker("Product", selection: $model.selectedProductID) {
                        Text("Choose a product").tag(Optional<UUID>.none)
                        ForEach(model.products) { product in
                            Text(product.name).tag(Optional(product.id))
                        }
                    }
                    Picker("Operation", selection: $model.operation) {
                        ForEach(InventoryOperation.allCases) { operation in
                            Text(operation.rawValue).tag(operation)
                        }
                    }
                    TextField("Quantity", text: $model.enteredQuantity)
                        .keyboardType(.numberPad)
                    if let product = model.selectedProduct, let change = model.previewChange {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Current: \(product.quantity)")
                            Text("After confirmation: \(change.newQuantity)")
                            Text("Adjustment: \(change.delta > 0 ? "+" : "")\(change.delta)")
                                .foregroundStyle(.cyan)
                        }
                        .font(.subheadline.monospacedDigit())
                    }
                    if let product = model.selectedProduct {
                        Button("Edit product details") { model.beginEditing(product) }
                    }
                    Button("Review and confirm") {
                        model.requestConfirmation()
                    }
                    .disabled(model.selectedProduct == nil)
                }
                if let message = model.lastConfirmation {
                    Section {
                        Label(message, systemImage: "checkmark.circle")
                            .foregroundStyle(.green)
                    }
                }
                if let message = model.errorMessage {
                    Section {
                        Label(message, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.orange)
                    }
                }
            }
            .alert("Square POS setup", isPresented: $showSquareSetup) {\n                Button("Understood", role: .cancel) { }\n            } message: {\n                Text("Square is the first POS provider planned. Live connection requires a secure backend for Square OAuth, merchant authorization, and catalog sync. Do not enter Square passwords or access tokens into this app.")\n            }\n            .navigationTitle("Hive Inventory")
            .alert("Square POS integration", isPresented: $showSquareSetup) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("The app now includes Square catalog matching and import-preview models. A secure backend is still required for seller OAuth, catalog and inventory downloads, and automatic updates. No Square credentials are stored on this iPhone, and no live connection is active yet.")
            }
            .searchable(text: $model.searchText, prompt: "Search name, SKU, barcode, location")
            .sheet(isPresented: $model.isEditorPresented) {
                NavigationStack {
                    Form {
                        Section("Product identity") {
                            TextField("Product name", text: $model.draftName)
                            TextField("SKU", text: $model.draftSKU)
                            TextField("Barcode", text: $model.draftBarcode)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        }
                        Section("Details") {
                            TextField("Location", text: $model.draftLocation)
                            TextField("Description", text: $model.draftDescription, axis: .vertical)
                                .lineLimit(3...6)
                        }
                        Section {
                            Text("Changes are saved only on this iPhone. Name, SKU, and location are required.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .navigationTitle("Edit product")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") { model.isEditorPresented = false }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Save") { model.saveProductDetails() }
                        }
                    }
                }
            }
            .sheet(isPresented: $model.isScannerPresented) {
                NavigationStack {
                    Group {
                        if DataScannerViewController.isSupported && DataScannerViewController.isAvailable {
                            BarcodeScannerView(onScan: { model.acceptScannedBarcode($0) }, onCancel: { model.isScannerPresented = false })
                                .ignoresSafeArea()
                        } else {
                            ContentUnavailableView("Scanner unavailable", systemImage: "barcode.viewfinder", description: Text("This device does not currently support live barcode scanning. You can still manage inventory manually."))
                        }
                    }
                    .navigationTitle("Scan barcode")
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Close") { model.isScannerPresented = false }
                        }
                    }
                }
            }
            .confirmationDialog(
                "Confirm inventory change?",
                isPresented: Binding(
                    get: { model.pendingChange != nil },
                    set: { if !$0 { model.pendingChange = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("Confirm stock change", role: .destructive) {
                    model.confirmChange()
                }
                Button("Cancel", role: .cancel) {
                    model.pendingChange = nil
                }
            } message: {
                if let change = model.pendingChange {
                    Text("Current \(change.previousQuantity) → New \(change.newQuantity). Delta \(change.delta > 0 ? "+" : "")\(change.delta).")
                }
            }
        }
    }
}
