import SwiftUI
import Observation

@MainActor
@Observable
final class InventoryScreenModel {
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
        lastConfirmation = "Saved locally: \(products[index].name) is now \(change.newQuantity)."
        pendingChange = nil
    }
}

struct InventoryScreen: View {
    @State private var model = InventoryScreenModel()

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Label("Phone-only inventory workflow", systemImage: "iphone")
                        .font(.subheadline.weight(.semibold))
                    Text("Prototype data stays on this screen. No server sync or permanent storage is connected.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Section("Stock list") {
                    ForEach(model.products) { product in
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
            .navigationTitle("Hive Inventory")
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
