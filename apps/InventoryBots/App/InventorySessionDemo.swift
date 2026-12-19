import SwiftUI

// Fabricated evidence only. This reader cannot access business files or a network.
@MainActor private final class PracticeReader: InventoryReader {
    let north = UUID()
    let south = UUID()
    var userId: UUID? = UUID()
    var sessionId = UUID()
    var revoked = false

    func memberships() async throws -> [BotMembership] {
        [BotMembership(tenantId: north, role: "manager", active: !revoked),
         BotMembership(tenantId: south, role: "staff", active: !revoked)]
    }

    func read(_ access: BotAccess) async throws -> InventoryEvidence {
        guard !revoked, access.userId == userId, access.sessionId == sessionId,
              access.tenantId == north || access.tenantId == south else { throw BotError.denied }
        let line = StockLine(barcode: "00123", product: "Demo bottle", sealed: 1, perPack: 6,
                             loose: access.tenantId == north ? 8 : 1, expected: 14, minimum: 12)
        return InventoryEvidence(access: access, capturedAt: .now,
            snapshot: StockSnapshot(company: access.tenantId, revision: 1, items: [line]))
    }
}

struct InventorySessionDemo: View {
    @Environment(\.scenePhase) private var phase
    @State private var reader = PracticeReader()
    @State private var north = true
    @State private var revoked = false
    @State private var signedIn = true
    @State private var barcode = "00123"
    @State private var answer: StockAnswer?
    @State private var message = ""
    @State private var pending: Task<Void, Never>?

    var body: some View {
        Form {
            Section("Simulated access · Fictional inventory only") {
                Button(signedIn ? "Simulate sign out" : "Start new practice session") {
                    if signedIn { endInventorySession() }
                    else { reader.userId = UUID(); signedIn = true; reset() }
                }
                Picker("Shop", selection: $north) {
                    Text("North · Manager").tag(true)
                    Text("South · Staff").tag(false)
                }
                Toggle("Simulate revoked access", isOn: $revoked)
                TextField("Exact barcode", text: $barcode)
                Button("Check inventory") { lookup() }.disabled(!signedIn || barcode.isEmpty || pending != nil)
            }
            Section("Read-only result") {
                if let answer, signedIn, !revoked, phase == .active,
                   answer.tenantId == (north ? reader.north : reader.south),
                   answer.line.barcode == barcode {
                    Text(answer.summary)
                    Text("Sample revision \(answer.revision) · \(answer.capturedAt.formatted())")
                        .font(.caption)
                } else {
                    Text(message.isEmpty ? "Try 00123 in both shops." : message)
                }
            }
        }
        .padding()
        .navigationTitle("Shop access test")
        .onReceive(NotificationCenter.default.publisher(for: .inventorySessionEnded)) { _ in
            signedIn = false
            reader.userId = nil
            barcode = ""
            reset()
        }
        .onChange(of: north) { reset() }
        .onChange(of: revoked) { reset() }
        .onChange(of: barcode) { reset() }
        .onChange(of: phase) { reset() }
        .onDisappear { reset() }
    }

    private func reset() {
        pending?.cancel()
        pending = nil
        answer = nil
        message = ""
        reader.sessionId = UUID()
        reader.revoked = revoked
    }

    private func lookup() {
        reset()
        let tenant = north ? reader.north : reader.south
        let code = barcode
        let session = InventorySession(reader)
        pending = Task { @MainActor in
            defer { if !Task.isCancelled { pending = nil } }
            do {
                let result = try await session.lookup(tenant: tenant, barcode: code)
                guard !Task.isCancelled else { return }
                answer = result
            } catch {
                guard !Task.isCancelled else { return }
                message = error as? BotError == .missing ? "No matching barcode." : "Access or evidence unavailable."
            }
        }
    }
}
