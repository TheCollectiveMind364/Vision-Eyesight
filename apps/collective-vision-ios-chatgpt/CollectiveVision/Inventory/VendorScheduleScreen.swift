import SwiftUI

struct VendorScheduleScreen: View {
    private let store = VendorScheduleStore()
    @State private var deliveries: [VendorDeliverySchedule] = []
    @State private var showingAdd = false
    @State private var errorMessage: String?

    private var sortedDeliveries: [VendorDeliverySchedule] {
        deliveries.sorted { $0.deliveryDate < $1.deliveryDate }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Label("Vendor delivery planner", systemImage: "truck.box")
                    Text("Track expected deliveries, time windows, purchase-order references, and vendor or tracking links. Schedules are saved on this device.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Section("Upcoming deliveries") {
                    if sortedDeliveries.isEmpty {
                        ContentUnavailableView("No deliveries scheduled", systemImage: "calendar.badge.clock", description: Text("Add a vendor delivery to start your schedule."))
                    } else {
                        ForEach(sortedDeliveries) { delivery in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(delivery.vendorName).font(.headline)
                                Text(delivery.deliveryDate.formatted(date: .abbreviated, time: .shortened))
                                    .font(.subheadline)
                                if let window = delivery.deliveryWindow, !window.isEmpty {
                                    Text("Window: \(window)").font(.caption)
                                }
                                if let reference = delivery.referenceNumber, !reference.isEmpty {
                                    Text("PO / Reference: \(reference)").font(.caption)
                                }
                                if let notes = delivery.notes, !notes.isEmpty {
                                    Text(notes).font(.caption).foregroundStyle(.secondary)
                                }
                                HStack {
                                    if let url = delivery.trackingURL { Link("Track delivery", destination: url) }
                                    if let url = delivery.vendorURL { Link("Vendor portal", destination: url) }
                                }
                                .font(.caption.weight(.semibold))
                            }
                            .padding(.vertical, 4)
                        }
                        .onDelete { offsets in
                            let ids = Set(offsets.map { sortedDeliveries[$0].id })
                            deliveries.removeAll { ids.contains($0.id) }
                            persist()
                        }
                    }
                }
                if let errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.orange)
                    }
                }
            }
            .navigationTitle("Vendor Deliveries")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingAdd = true } label: { Label("Add", systemImage: "plus") }
                }
            }
            .sheet(isPresented: $showingAdd) {
                AddVendorDeliveryView { delivery in
                    deliveries.append(delivery)
                    persist()
                }
            }
            .onAppear(perform: load)
        }
    }

    private func load() {
        do {
            deliveries = try store.load()
            errorMessage = nil
        } catch {
            errorMessage = "Saved deliveries could not be loaded: \(error.localizedDescription)"
        }
    }

    private func persist() {
        do {
            try store.save(deliveries)
            errorMessage = nil
        } catch {
            errorMessage = "Could not save vendor deliveries: \(error.localizedDescription)"
        }
    }
}

private struct AddVendorDeliveryView: View {
    @Environment(\.dismiss) private var dismiss
    let onSave: (VendorDeliverySchedule) -> Void
    @State private var vendor = ""
    @State private var date = Date()
    @State private var window = ""
    @State private var reference = ""
    @State private var notes = ""
    @State private var tracking = ""
    @State private var portal = ""
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Delivery") {
                    TextField("Vendor name", text: $vendor)
                    DatePicker("Expected date", selection: $date)
                    TextField("Delivery window (e.g. 9 AM–12 PM)", text: $window)
                    TextField("PO / reference number", text: $reference)
                    TextField("Notes", text: $notes, axis: .vertical)
                }
                Section("Links (HTTPS)") {
                    TextField("Tracking URL", text: $tracking)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                    TextField("Vendor portal URL", text: $portal)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                }
                if let error { Text(error).foregroundStyle(.red) }
            }
            .navigationTitle("Add delivery")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let trackingText = tracking.trimmingCharacters(in: .whitespacesAndNewlines)
                        let portalText = portal.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard (trackingText.isEmpty || URL(string: trackingText) != nil),
                              (portalText.isEmpty || URL(string: portalText) != nil) else {
                            error = "Enter valid HTTPS links."
                            return
                        }
                        let schedule = VendorDeliverySchedule(
                            vendorName: vendor.trimmingCharacters(in: .whitespacesAndNewlines),
                            deliveryDate: date,
                            deliveryWindow: window.isEmpty ? nil : window,
                            referenceNumber: reference.isEmpty ? nil : reference,
                            notes: notes.isEmpty ? nil : notes,
                            trackingURL: trackingText.isEmpty ? nil : URL(string: trackingText),
                            vendorURL: portalText.isEmpty ? nil : URL(string: portalText)
                        )
                        do {
                            try schedule.validate()
                            onSave(schedule)
                            dismiss()
                        } catch {
                            self.error = "Enter a vendor name and valid HTTPS links."
                        }
                    }
                    .disabled(vendor.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
