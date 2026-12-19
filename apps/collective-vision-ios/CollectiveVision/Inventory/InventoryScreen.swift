import SwiftUI
import Observation
import VisionKit
import PhotosUI
import ImageIO

@MainActor
@Observable
final class InventoryScreenModel {
    private let store: InventoryStore
    var isScannerPresented = false
    var isEditorPresented = false
    var searchText = ""
    var draftName = ""
    var draftSKU = ""
    var draftLocation = ""
    var draftBarcode = ""
    var draftDescription = ""
    var movements: [InventoryMovement] = []
    var pendingApprovals: [PendingInventoryApproval] = []
    var approvalHistory: [InventoryApprovalRecord] = []
    var approvalPolicy = InventoryApprovalPolicy()
    var adjustmentReason = ""
    var pendingReversalID: UUID?
    var reversalReason = ""
    // Start empty; never seed example stock into a real operator's inventory.
    var products: [InventoryProduct] = []
    var selectedProductID: UUID?
    var operation: InventoryOperation = .setOnHand
    var enteredQuantity = "0"
    var pendingChange: InventoryChange?
    var lastConfirmation: String?
    var errorMessage: String?
    // Unknown-barcode lookup (Open Food Facts), added 2026-12-16. Suggestions only; never writes.
    var lookupCode: String?
    /// Business (tenant) id for the lookup cache key; nil falls back to the per-session key.
    var lookupTenantKey: String?
    var lookupPending = false
    var lookupOutcome: ProductLookupOutcome?
    private var lookupGeneration = 0
    private let productLookup: UnknownBarcodeLookup

    init(
        store: InventoryStore = InventoryStore(),
        initialProducts: [InventoryProduct] = [],
        lookupTransport: any ProductLookupTransport = URLSessionLookupTransport()
    ) {
        self.store = store
        products = initialProducts
        productLookup = UnknownBarcodeLookup(
            transport: lookupTransport,
            userAgent: OpenFoodFactsConfig.configuredUserAgent()
        )
        do {
            if let saved = try store.loadSnapshot() {
                products = saved.products
                movements = saved.movements
                pendingApprovals = saved.pendingApprovals
                approvalHistory = saved.approvalHistory
                approvalPolicy = saved.approvalPolicy
            } else {
                try store.save(products, movements: movements, pendingApprovals: pendingApprovals, approvalHistory: approvalHistory, approvalPolicy: approvalPolicy)
            }
        } catch {
            errorMessage = "Local inventory could not be loaded: \(error.localizedDescription)"
        }
    }

    func acceptScannedBarcode(_ code: String, tenantKey: String? = nil) {
        lookupTenantKey = tenantKey
        isScannerPresented = false
        clearLookupSuggestion()
        let normalizedCode = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedCode.isEmpty else {
            errorMessage = "The scanner did not return a usable barcode. Search for the product manually."
            return
        }
        if let existing = products.first(where: {
            $0.barcode == normalizedCode || $0.sku == normalizedCode
        }) {
            selectedProductID = existing.id
            lastConfirmation = "Found \(existing.name) (\(normalizedCode))."
            errorMessage = nil
            return
        }

        // A decoded barcode is identification evidence, not permission to create
        // a catalog item. Keep the code in search so the operator can review it.
        selectedProductID = nil
        searchText = normalizedCode
        lastConfirmation = "No matching product was found for barcode \(normalizedCode). Review the catalog or add a product manually."
        errorMessage = nil
        // Barcode-string level hook: runs only after the local inventory had no match.
        startUnknownBarcodeLookup(normalizedCode)
    }

    private func clearLookupSuggestion() {
        lookupGeneration += 1
        lookupCode = nil
        lookupPending = false
        lookupOutcome = nil
    }

    /// Asks Open Food Facts for the barcode digits only, when online lookup is on.
    /// The result is a draft suggestion. Nothing is saved and stock is not changed.
    private func startUnknownBarcodeLookup(_ code: String) {
        clearLookupSuggestion()
        guard OpenFoodFactsConfig.lookupEnabled() else { return }
        let generation = lookupGeneration
        lookupCode = code
        lookupPending = true
        Task { [productLookup] in
            let outcome = await productLookup.resolve(code: code, localMatch: false, tenantKey: lookupTenantKey)
            guard generation == self.lookupGeneration else { return }
            self.lookupPending = false
            self.lookupOutcome = outcome
        }
    }

    private func persist(_ successMessage: String) {
        do {
            try store.save(products, movements: movements, pendingApprovals: pendingApprovals, approvalHistory: approvalHistory, approvalPolicy: approvalPolicy)
            lastConfirmation = successMessage
            errorMessage = nil
        } catch {
            errorMessage = "Could not save inventory on this phone: \(error.localizedDescription)"
        }
    }

    /// Save a proposed approval transaction before publishing it to the live UI state.
    /// If disk persistence fails, the existing in-memory inventory remains unchanged.
    private func persistApprovalTransaction(
        products nextProducts: [InventoryProduct],
        movements nextMovements: [InventoryMovement],
        pendingApprovals nextPending: [PendingInventoryApproval],
        approvalHistory nextHistory: [InventoryApprovalRecord],
        successMessage: String
    ) -> Bool {
        do {
            try store.save(nextProducts, movements: nextMovements,
                           pendingApprovals: nextPending, approvalHistory: nextHistory,
                           approvalPolicy: approvalPolicy)
            products = nextProducts
            movements = nextMovements
            pendingApprovals = nextPending
            approvalHistory = nextHistory
            lastConfirmation = successMessage
            errorMessage = nil
            return true
        } catch {
            errorMessage = "Could not save inventory on this phone: \(error.localizedDescription)"
            return false
        }
    }

    func saveApprovalPolicy() {
        persist("Management approval thresholds saved.")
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
        guard let change = pendingChange else { return }
        _ = submitForApproval(change: change, reason: adjustmentReason, submittedBy: "local-device-user")
        pendingChange = nil
    }

    func submitForApproval(change: InventoryChange, reason: String, submittedBy: String) -> Bool {
        let explanation = reason.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !explanation.isEmpty else {
            errorMessage = "A reason is required."
            return false
        }
        guard let index = products.firstIndex(where: { $0.id == change.productID }),
              products[index].quantity == change.previousQuantity else {
            errorMessage = "Stock changed. Refresh and recount before submitting."
            return false
        }
        if approvalPolicy.requiresApproval(before: change.previousQuantity, after: change.newQuantity) {
            let pending = PendingInventoryApproval(id: UUID(), change: change,
                reason: explanation, submittedBy: submittedBy, submittedAt: .now)
            return persistApprovalTransaction(
                products: products, movements: movements,
                pendingApprovals: pendingApprovals + [pending], approvalHistory: approvalHistory,
                successMessage: "Significant count submitted for management approval. Official stock is unchanged."
            )
        }
        let product = products[index]
        var nextProducts = products
        nextProducts[index].quantity = change.newQuantity
        let movement = InventoryMovement(productID: product.id, operation: change.operation,
            quantity: abs(change.delta), previousQuantity: change.previousQuantity,
            newQuantity: change.newQuantity, delta: change.delta, location: product.location,
            reason: explanation, actorID: submittedBy)
        return persistApprovalTransaction(
            products: nextProducts, movements: movements + [movement],
            pendingApprovals: pendingApprovals, approvalHistory: approvalHistory,
            successMessage: "Saved locally: \(product.name) is now \(change.newQuantity)."
        )
    }

    func decideApproval(_ requestID: UUID, managerID: String, method: ManagerApprovalMethod,
                        approved: Bool, reason: String) -> Bool {
        let explanation = reason.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !managerID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Verified manager identity is required."
            return false
        }
        guard !explanation.isEmpty else {
            errorMessage = "A decision reason is required."
            return false
        }
        guard let index = pendingApprovals.firstIndex(where: { $0.id == requestID }) else {
            errorMessage = "Approval request not found."
            return false
        }
        let pending = pendingApprovals[index]
        let record = InventoryApprovalRecord(id: UUID(), requestID: requestID,
            productID: pending.change.productID, submittedBy: pending.submittedBy,
            decidedBy: managerID, method: method, approved: approved,
            decisionReason: explanation, previousQuantity: pending.change.previousQuantity,
            requestedQuantity: pending.change.newQuantity, decidedAt: .now)
        guard let productIndex = products.firstIndex(where: { $0.id == pending.change.productID }) else {
            errorMessage = "Product no longer exists."
            return false
        }
        if approved && products[productIndex].quantity != pending.change.previousQuantity {
            errorMessage = "Stock changed while approval was pending. Submit a fresh count."
            return false
        }
        var nextProducts = products
        var nextMovements = movements
        if approved {
            let change = pending.change
            let product = products[productIndex]
            nextProducts[productIndex].quantity = change.newQuantity
            nextMovements.append(InventoryMovement(productID: product.id, operation: change.operation,
                quantity: abs(change.delta), previousQuantity: change.previousQuantity,
                newQuantity: change.newQuantity, delta: change.delta, location: product.location,
                reason: pending.reason + " — approved: " + explanation,
                actorID: managerID))
        }
        var nextPending = pendingApprovals
        nextPending.remove(at: index)
        return persistApprovalTransaction(
            products: nextProducts, movements: nextMovements,
            pendingApprovals: nextPending, approvalHistory: approvalHistory + [record],
            successMessage: approved ? "Manager approved the official count." : "Manager rejected the official count."
        )
    }

    func reverseMovement(_ movementID: UUID, reason: String) {
        do {
            let result = try applyingInventoryReversal(
                products: products,
                movements: movements,
                movementID: movementID,
                reason: reason,
                actorID: "local-device-user"
            )
            products = result.products
            movements = result.movements
            pendingReversalID = nil
            reversalReason = ""
            persist("Correction saved. Original history was retained.")
        } catch let error as InventoryReversalError {
            switch error {
            case .missingReason: errorMessage = "Enter a reason for the correction."
            case .missingMovement: errorMessage = "Original stock movement was not found."
            case .alreadyReversed: errorMessage = "This movement has already been reversed."
            case .missingProduct: errorMessage = "The original product was not found."
            case .staleMovement: errorMessage = "This is no longer the latest stock change. Review later movements before correcting it."
            case .invalidQuantity: errorMessage = "The reversal would create an invalid stock quantity."
            }
        } catch {
            errorMessage = "Could not reverse this stock movement."
        }
    }

}

struct InventoryScreen: View {
    @State private var model = InventoryScreenModel()
    /// Selected business, used only to key the in-memory lookup cache per tenant.
    @Environment(\.activeBusiness) private var activeBusiness
    @State private var showSquareSetup = false
    @State private var showScannerNotice = false
    @State private var onlineLookupEnabled = OpenFoodFactsConfig.lookupEnabled()
    @State private var showManagerPINSetup = false
    @State private var selectedApproval: PendingInventoryApproval?
    @State private var selectedLabelPhoto: PhotosPickerItem?
    @State private var recognizedLabelLines: [RecognizedProductLabelLine] = []
    @State private var labelOCRMessage: String?
    private let managerPINVault = ManagerPINVault()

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
                    Button { showScannerNotice = true } label: {
                        Label("Scan product barcode", systemImage: "barcode.viewfinder")
                    }
                    // Settings toggle for the online lookup. Default ON. Added 2026-12-16.
                    Toggle(ProductLookupCopy.toggleLabel, isOn: $onlineLookupEnabled)
                        .font(.caption)
                        .onChange(of: onlineLookupEnabled) { _, enabled in
                            UserDefaults.standard.set(enabled, forKey: ProductLookupCopy.toggleDefaultsKey)
                        }
                }
                Section("Read product label") {
                    PhotosPicker(selection: $selectedLabelPhoto, matching: .images) {
                        Label("Choose a product label photo", systemImage: "text.viewfinder")
                    }
                    if let labelOCRMessage {
                        Text(labelOCRMessage).font(.caption).foregroundStyle(.secondary)
                    }
                    ForEach(recognizedLabelLines.indices, id: \.self) { index in
                        Text(recognizedLabelLines[index].text).font(.subheadline)
                    }
                    Text("Text is read on this device. Review it manually; it does not create or change products or stock.")
                        .font(.caption2).foregroundStyle(.secondary)
                }
                if model.lookupCode != nil {
                    lookupSuggestionSection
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
                    TextField("Reason for count or adjustment", text: $model.adjustmentReason)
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

                Section("Management approvals") {
                    Text("Significant changes require manager approval. Default trigger: 10+ units OR 20%+ variance. These thresholds are configurable in the policy settings.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Stepper("Unit difference: \(model.approvalPolicy.absoluteThreshold)", value: $model.approvalPolicy.absoluteThreshold, in: 1...100_000)
                    Stepper("Percent variance: \(model.approvalPolicy.percentThreshold)%", value: $model.approvalPolicy.percentThreshold, in: 1...1_000)
                    if !managerPINVault.isEnrolled() {
                        Button("Enroll offline manager PIN", systemImage: "lock.shield") {
                            showManagerPINSetup = true
                        }
                    } else {
                        Label("Offline manager PIN enrolled on this iPhone", systemImage: "checkmark.shield")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if model.pendingApprovals.isEmpty {
                        Text("No counts awaiting management approval.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(model.pendingApprovals) { pending in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(model.products.first(where: { $0.id == pending.change.productID })?.name ?? "Product")
                                .font(.subheadline.weight(.semibold))
                            Text("\(pending.change.previousQuantity) → \(pending.change.newQuantity) · submitted by \(pending.submittedBy)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(pending.reason).font(.caption2).foregroundStyle(.secondary)
                            Button("Verify and review") { selectedApproval = pending }
                                .disabled(!managerPINVault.isEnrolled())
                        }
                        .padding(.vertical, 4)
                    }
                    if !model.approvalHistory.isEmpty {
                        Text("Recent decisions")
                            .font(.caption.weight(.semibold))
                        ForEach(model.approvalHistory.suffix(5)) { record in
                            Text("\(record.approved ? "Approved" : "Rejected") by \(record.decidedBy) · \(record.method.rawValue)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Text("Account-based manager sign-in requires a secure organization backend and is not active yet. The local PIN is the offline fallback.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Section("Stock history") {
                    if model.movements.isEmpty {
                        Text("No stock movements recorded yet.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(Array(model.movements.reversed())) { movement in
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text(model.products.first(where: { $0.id == movement.productID })?.name ?? "Archived product")
                                    .font(.subheadline.weight(.semibold))
                                Spacer()
                                Text("\(movement.delta > 0 ? "+" : "")\(movement.delta)")
                                    .font(.subheadline.monospacedDigit().bold())
                            }
                            Text("\(movement.previousQuantity) → \(movement.newQuantity) · \(movement.operation.rawValue)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(movement.reason)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            if movement.reversalOfMovementID != nil {
                                Label("Reversal entry", systemImage: "arrow.uturn.backward")
                                    .font(.caption2)
                                    .foregroundStyle(.orange)
                            } else if !model.movements.contains(where: { $0.reversalOfMovementID == movement.id }) {
                                Button("Reverse this movement") {
                                    model.pendingReversalID = movement.id
                                    model.reversalReason = ""
                                }
                                .font(.caption.weight(.semibold))
                            } else {
                                Label("Already reversed", systemImage: "checkmark.circle")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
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
            .onChange(of: model.approvalPolicy.absoluteThreshold) { _, _ in model.saveApprovalPolicy() }
            .onChange(of: model.approvalPolicy.percentThreshold) { _, _ in model.saveApprovalPolicy() }

            .alert("Reverse stock movement?", isPresented: Binding(
                get: { model.pendingReversalID != nil },
                set: { if !$0 { model.pendingReversalID = nil } }
            )) {
                TextField("Reason for correction (required)", text: $model.reversalReason)
                Button("Cancel", role: .cancel) { model.pendingReversalID = nil }
                Button("Confirm reversal", role: .destructive) {
                    if let id = model.pendingReversalID {
                        model.reverseMovement(id, reason: model.reversalReason)
                    }
                }
            } message: {
                Text("The original transaction remains in history. A separate compensating entry is added after confirmation.")
            }
            .alert("Square POS integration", isPresented: $showSquareSetup) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("The app now includes Square catalog matching and import-preview models. A secure backend is still required for seller OAuth, catalog and inventory downloads, and automatic updates. No Square credentials are stored on this iPhone, and no live connection is active yet.")
            }
            .searchable(text: $model.searchText, prompt: "Search name, SKU, barcode, location")
            // Named exception for the live scanners: James, 2026-12-16 12:14 PM PT, via Hive Coordinator.
            .alert(ProductLookupCopy.scannerNotice, isPresented: $showScannerNotice) {
                Button("Cancel", role: .cancel) { }
                Button("Scan") { model.isScannerPresented = true }
            }
            .sheet(isPresented: $showManagerPINSetup) {
                ManagerPINSetupView { managerID in
                    model.lastConfirmation = "Offline manager PIN enrolled for \(managerID)."
                }
            }
            .sheet(item: $selectedApproval) { pending in
                ManagerApprovalDecisionView(pending: pending) { managerID, approved, reason in
                    model.decideApproval(pending.id, managerID: managerID, method: .offlinePIN,
                                         approved: approved, reason: reason)
                    selectedApproval = nil
                }
            }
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
                            BarcodeScannerView(onScan: { model.acceptScannedBarcode($0, tenantKey: activeBusiness?.tenantId.uuidString.lowercased()) }, onCancel: { model.isScannerPresented = false })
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
            .onChange(of: selectedLabelPhoto) { _, item in
                Task { await recognizeLabel(from: item) }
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

    /// Draft suggestion from Open Food Facts for an unknown barcode. Display only:
    /// iOS main has no Add product form, so the person enters the product manually.
    @ViewBuilder
    private var lookupSuggestionSection: some View {
        Section("Unknown barcode") {
            if model.lookupPending {
                Text(ProductLookupCopy.lookingUp).font(.caption).foregroundStyle(.secondary)
            } else {
                switch model.lookupOutcome {
                case .found(let suggestion, _):
                    Text(ProductLookupCopy.suggestionLabel).font(.subheadline.weight(.semibold))
                    Text(suggestion.titleLine)
                    if let brand = suggestion.brandLine { Text("Brand: \(brand)") }
                    Text("Barcode: \(suggestion.code)").font(.caption).foregroundStyle(.secondary)
                    Text("Review these details and enter the product manually. Nothing is saved by this suggestion.")
                        .font(.caption).foregroundStyle(.secondary)
                    Text(ProductLookupCopy.disclosure).font(.caption2).foregroundStyle(.secondary)
                    if let url = suggestion.attributionURL {
                        Link(suggestion.attributionText, destination: url).font(.caption2)
                    } else {
                        Text(suggestion.attributionText).font(.caption2).foregroundStyle(.secondary)
                    }
                case .notAvailable(let message, _):
                    Text("\(message) (barcode \(model.lookupCode ?? ""))")
                    Text(ProductLookupCopy.disclosure).font(.caption2).foregroundStyle(.secondary)
                    // No hit: link to the first database's homepage.
                    if let url = OpenFoodFactsConfig.sources[0].homepageURL {
                        Link(OpenFoodFactsConfig.sources[0].attribution, destination: url).font(.caption2)
                    }
                case .invalidCode:
                    Text("\(ProductLookupCopy.notFound) (barcode \(model.lookupCode ?? ""))")
                    Text(ProductLookupCopy.disclosure).font(.caption2).foregroundStyle(.secondary)
                    if let url = OpenFoodFactsConfig.sources[0].homepageURL {
                        Link(OpenFoodFactsConfig.sources[0].attribution, destination: url).font(.caption2)
                    }
                default:
                    EmptyView()
                }
            }
        }
    }

    @MainActor
    private func recognizeLabel(from item: PhotosPickerItem?) async {
        recognizedLabelLines = []
        guard let item else { return }
        labelOCRMessage = "Reading label on this device…"
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let source = CGImageSourceCreateWithData(data as CFData, nil) else {
                labelOCRMessage = "That photo could not be opened. Choose another image."
                return
            }
            let thumbnailOptions: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 2048,
            ]
            guard let cgImage = CGImageSourceCreateThumbnailAtIndex(
                source, 0, thumbnailOptions as CFDictionary
            ) else {
                labelOCRMessage = "That photo could not be prepared for reading. Choose another image."
                return
            }
            let lines = try ProductLabelTextRecognizer().recognize(cgImage: cgImage)
            recognizedLabelLines = lines
            labelOCRMessage = lines.isEmpty
                ? "No readable label text found. Try a clearer still photo."
                : "Read \(lines.count) text lines on this device."
        } catch {
            labelOCRMessage = "Label reading failed. You can still search or enter the product manually."
        }
    }
}


private struct ManagerPINSetupView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var managerID = ""
    @State private var pin = ""
    @State private var confirmation = ""
    @State private var errorMessage: String?
    let onSaved: (String) -> Void
    private let vault = ManagerPINVault()

    var body: some View {
        NavigationStack {
            Form {
                Section("Manager identity") {
                    TextField("Manager identifier (local label)", text: $managerID)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                Section("Offline PIN") {
                    SecureField("Choose a PIN (6+ digits)", text: $pin)
                        .keyboardType(.numberPad)
                    SecureField("Confirm PIN", text: $confirmation)
                        .keyboardType(.numberPad)
                    Text("The PIN verifier is stored in iPhone Keychain with this-device-only protection. Only an authorized manager should enroll it; the identifier is a local label, not a verified company account.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if let errorMessage {
                    Text(errorMessage).foregroundStyle(.red)
                }
                Button("Enroll manager PIN") {
                    guard pin == confirmation else { errorMessage = "PIN entries do not match."; return }
                    do {
                        try vault.enroll(managerID: managerID, pin: pin)
                        onSaved(managerID)
                        dismiss()
                    } catch {
                        errorMessage = "Could not enroll PIN. Use a manager ID and a PIN with at least six digits."
                    }
                }
            }
            .navigationTitle("Manager PIN setup")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
    }
}

private struct ManagerApprovalDecisionView: View {
    @Environment(\.dismiss) private var dismiss
    let pending: PendingInventoryApproval
    let onDecision: (String, Bool, String) -> Void
    @State private var pin = ""
    @State private var reason = ""
    @State private var errorMessage: String?
    private let vault = ManagerPINVault()

    var body: some View {
        NavigationStack {
            Form {
                Section("Count awaiting approval") {
                    Text("\(pending.change.previousQuantity) → \(pending.change.newQuantity)")
                    Text(pending.reason).font(.caption).foregroundStyle(.secondary)
                    Text("Submitted by \(pending.submittedBy)").font(.caption).foregroundStyle(.secondary)
                }
                Section("Manager verification") {
                    SecureField("Offline manager PIN", text: $pin)
                        .keyboardType(.numberPad)
                    TextField("Decision reason (required)", text: $reason, axis: .vertical)
                        .lineLimit(2...4)
                }
                if let errorMessage { Text(errorMessage).foregroundStyle(.red) }
                Section {
                    Button("Approve count") { decide(approved: true) }
                        .disabled(pin.isEmpty || reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    Button("Reject count", role: .destructive) { decide(approved: false) }
                        .disabled(pin.isEmpty || reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .navigationTitle("Manager decision")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
    }

    private func decide(approved: Bool) {
        guard let managerID = vault.verify(pin: pin) else {
            errorMessage = "Manager PIN was not accepted, or the temporary lockout is active."
            return
        }
        onDecision(managerID, approved, reason)
        dismiss()
    }
}
