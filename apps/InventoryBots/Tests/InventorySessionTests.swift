import Foundation
import Testing
@testable import BotCore

@MainActor private final class Reader: InventoryReader {
    let a = UUID()
    let b = UUID()
    var userId: UUID? = UUID()
    var sessionId = UUID()
    var reads = 0
    var duringRead: () -> Void = {}
    var wrongCompany = false
    var wrongUser = false
    var age = 0.0
    let now = Date.now
    lazy var rows = [BotMembership(tenantId: a, role: "owner", active: true),
                     BotMembership(tenantId: b, role: "staff", active: true)]

    func memberships() async throws -> [BotMembership] { rows }

    func read(_ access: BotAccess) async throws -> InventoryEvidence {
        reads += 1
        duringRead()
        let line = StockLine(barcode: "00123", product: "Demo", sealed: 1, perPack: 6,
                             loose: access.tenantId == a ? 8 : 1, expected: 14, minimum: 12)
        let other = BotAccess(userId: UUID(), tenantId: a, role: "owner", sessionId: sessionId)
        return InventoryEvidence(access: wrongUser ? other : access,
            capturedAt: now.addingTimeInterval(-age),
            snapshot: StockSnapshot(company: wrongCompany ? b : access.tenantId, revision: 3, items: [line]))
    }
}

@MainActor struct InventorySessionTests {
    private func expectDenied(_ reader: Reader, _ session: InventorySession) async {
        do {
            _ = try await session.lookup(tenant: reader.a, barcode: "00123")
            Issue.record("Returned protected inventory")
        } catch BotError.denied {} catch { Issue.record("Unexpected error \(error)") }
    }

    @Test func wireFormat() throws {
        let id = UUID()
        let json = """
        {"tenant_id":"\(id)","role":"staff","active":true,"tenants":{"name":"Demo"}}
        """
        let row = try JSONDecoder().decode(BotMembership.self, from: Data(json.utf8))
        #expect(row == BotMembership(tenantId: id, role: "staff", active: true))
    }

    @Test func noAccessNoRead() async {
        let r = Reader()
        let session = InventorySession(r)
        let valid = r.rows
        for rows in [[], [valid[1]], [valid[0], valid[0]],
                     [BotMembership(tenantId: r.a, role: "owner", active: false)],
                     [BotMembership(tenantId: r.a, role: "unknown", active: true)]] {
            r.rows = rows
            await expectDenied(r, session)
        }
        r.rows = valid
        r.userId = nil
        await expectDenied(r, session)
        #expect(r.reads == 0)
    }

    @Test func changesDuringRead() async {
        let r = Reader()
        let session = InventorySession(r)
        let valid = r.rows
        r.duringRead = { [unowned r] in r.rows = [] }
        await expectDenied(r, session)
        r.rows = valid
        r.duringRead = { [unowned r] in r.sessionId = UUID() }
        await expectDenied(r, session)
        r.duringRead = { [unowned r] in r.userId = UUID() }
        await expectDenied(r, session)
        r.duringRead = { [unowned r] in r.rows = [BotMembership(tenantId: r.a, role: "staff", active: true)] }
        await expectDenied(r, session)
        r.duringRead = { [unowned session] in session.invalidate() }
        await expectDenied(r, session)
        #expect(r.reads == 5)
    }

    @Test func wrongEvidence() async {
        let r = Reader()
        let session = InventorySession(r)
        r.wrongCompany = true
        await expectDenied(r, session)
        r.wrongCompany = false
        r.wrongUser = true
        await expectDenied(r, session)
    }

    @Test func freshScopedCounts() async throws {
        let r = Reader()
        let session = InventorySession(r, clock: { r.now })
        r.age = 900
        let north = try await session.lookup(tenant: r.a, barcode: "00123")
        let south = try await session.lookup(tenant: r.b, barcode: "00123")
        #expect(north.units == 14 && south.units == 7)
        #expect(south.summary.contains("Shortfall 5"))
        #expect(north.revision == 3)
        do {
            _ = try await session.lookup(tenant: r.a, barcode: "123")
            Issue.record("Lost leading zeros")
        } catch BotError.missing {}
        for age in [-1.0, 901.0] {
            r.age = age
            do {
                _ = try await session.lookup(tenant: r.a, barcode: "00123")
                Issue.record("Accepted invalid time")
            } catch BotError.invalid {}
        }
    }
}
