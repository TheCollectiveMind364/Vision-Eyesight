import SwiftUI

struct CompanyPicker: View {
    @Environment(\.dismiss) private var dismiss
    @State private var companies: [Company] = []
    @State private var name = ""
    @State private var failure = false
    private let root = URL.applicationSupportDirectory.appending(path: "InventoryBotsDemo/Companies")

    var body: some View {
        NavigationStack {
            List {
                NavigationLink("Test shop access") { InventorySessionDemo() }
                Section("Practice only · Anyone on this device can open these examples") {
                    TextField("Fictional company name", text: $name)
                    Button("Create company bot") {
                        do {
                            _ = try CompanyDesk.create(root: root, name: name)
                            name = ""
                            reload()
                        } catch { failure = true }
                    }.disabled(name.isEmpty || failure)
                    if failure { Text("Unable to open company records. Check local storage and names.").foregroundStyle(.red) }
                }
                ForEach(companies) { company in
                    NavigationLink {
                        if let desk = try? CompanyDesk(root: root, company: company, archiveTurns: false) {
                            CompanyChat(desk: desk).id(company.id)
                        } else { Text("Company unavailable.") }
                    } label: {
                        Text(company.name + " · " + company.id.uuidString.prefix(8))
                    }
                }
            }
            .navigationTitle("Company bots")
            .toolbar { Button("Done") { dismiss() } }
            .onAppear { reload() }
        }
        #if os(macOS)
        .frame(minWidth: 580, minHeight: 580)
        #endif
    }

    private func reload() {
        do { companies = try CompanyDesk.list(root: root); failure = false }
        catch { companies = []; failure = true }
    }
}

private struct CompanyChat: View {
    let desk: CompanyDesk
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @State private var chat = SessionTranscript<Exchange>()
    @State private var input = ""
    @State private var error = ""
    @State private var snapshot: StockSnapshot?
    @State private var draft = ""
    @State private var preview: StockSnapshot?
    @State private var editing = false
    @State private var guide = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Practice · " + desk.company.id.uuidString).font(.caption).textSelection(.enabled)
                if !error.isEmpty { Text(error).foregroundStyle(.red) }
                if editing {
                    Text("Full replacement snapshot · Exclude loose units inside sealed packs.").font(.headline)
                    if let preview {
                        Text("Review \(preview.items.count) products for \(desk.company.name). Previous revisions stay on disk.")
                        Text((try? preview.json()) ?? "").font(.system(.caption, design: .monospaced))
                        Button("Approve revision \(preview.revision)") {
                            attempt {
                                try desk.approve(preview)
                                self.preview = nil
                                editing = false
                                draft = ""
                                try reload()
                            }
                        }
                    } else {
                        TextEditor(text: $draft).font(.system(.caption, design: .monospaced))
                            .frame(height: 245).border(.secondary)
                        Button("Preview import") { attempt { preview = try desk.preview(draft) } }
                    }
                    Button("Cancel") { preview = nil; editing = false; draft = ""; error = "" }
                } else {
                    if snapshot == nil {
                        Button("Prepare replenishment example") {
                            attempt {
                                draft = try StockSnapshot.usageExample(company:desk.company.id).json()
                                editing = true
                            }
                        }
                    }
                    Button(snapshot == nil ? "Prepare fictional inventory" : "Prepare next snapshot") {
                        attempt {
                            let prior = try desk.current()
                            let revision = prior?.revision ?? 0
                            guard revision < Int.max else { throw BotError.invalid }
                            // Never carry a prior demand window or inbound balance into a new revision.
                            let nextItems = prior?.items.map { item -> StockLine in
                                var copy = item
                                copy.planning = nil
                                return copy
                            }
                            draft = try StockSnapshot(company: desk.company.id, revision: revision + 1,
                                items: nextItems ?? [StockLine(barcode: "00123", product: "Demo bottle",
                                sealed: 1, perPack: 6, loose: 8, expected: 15, minimum: 16)]).json()
                            editing = true
                        }
                    }
                    if let snapshot {
                        Text("Approved snapshot \(snapshot.revision) · \(snapshot.items.count) products · Offline")
                        Button("Usage and replenishment") {
                            attempt { chat.append(try desk.usageReport(), for: chat.generation) }
                        }
                        Button("Manager brief") {
                            attempt {
                                chat.append(try desk.managerBrief(), for: chat.generation)
                            }
                        }
                        HStack {
                            ForEach(["All", "Low stock", "Discrepancies"], id: \.self) { query in
                                Button(query) { ask(query) }
                            }
                        }
                        HStack {
                            TextField("Barcode, product or report question", text: $input)
                            Button("Ask") { ask(input) }.disabled(input.isEmpty)
                        }
                    }
                    ForEach(chat.turns.reversed()) { turn in
                        Divider()
                        Text("\(turn.question) · Revision \(turn.revision)").font(.headline)
                        Text(turn.answer).textSelection(.enabled)
                    }
                }
            }.padding().frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(desk.company.name)
        .toolbar {
            Button("Guide") { guide = true }
            Button("End session") { endInventorySession() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .inventorySessionEnded)) { _ in
            clear()
            dismiss()
        }
        .onDisappear { clear() }
        .onChange(of: phase) {
            if phase == .active { attempt { try reload() } } else { clear() }
        }
        .sheet(isPresented: $guide) { InventoryGuideView() }
        .onAppear { attempt { try reload() } }
    }

    private func clear() {
        chat.reset()
        input = ""
        error = ""
        snapshot = nil
        draft = ""
        preview = nil
        editing = false
    }

    private func reload() throws {
        snapshot = try desk.current()
    }

    private func ask(_ query: String) {
        attempt { chat.append(try desk.ask(query), for: chat.generation); input = "" }
    }

    private func attempt(_ work: () throws -> Void) {
        error = ""
        do { try work() }
        catch BotError.denied { error = "Wrong company. Operation blocked." }
        catch { self.error = "Check local storage, company ID, next revision, unique barcodes and whole quantities." }
    }
}
