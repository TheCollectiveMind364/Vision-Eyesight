import Foundation

// Matches the membership fields used by CollectiveVision/Auth/SupabaseAuth.swift.
// Only the authenticated host may supply the user and membership response.
struct BotMembership: Decodable, Equatable {
    let tenantId: UUID
    let role: String
    let active: Bool

    enum CodingKeys: String, CodingKey {
        case tenantId = "tenant_id"
        case role, active
    }
}

struct BotAccess: Equatable {
    let userId: UUID
    let tenantId: UUID
    let role: String
    let sessionId: UUID
}

struct InventoryEvidence {
    let access: BotAccess
    let capturedAt: Date
    let snapshot: StockSnapshot
}

@MainActor protocol InventoryReader: AnyObject {
    var userId: UUID? { get }
    var sessionId: UUID { get }
    func memberships() async throws -> [BotMembership]
    func read(_ access: BotAccess) async throws -> InventoryEvidence
}

struct StockAnswer: Equatable {
    let tenantId: UUID
    let revision: Int
    let capturedAt: Date
    let line: StockLine
    let units: Int

    var summary: String {
        let difference = units - line.expected
        let gap = max(0, line.minimum - units)
        return """
        \(line.product) · \(line.barcode)
        \(line.sealed) × \(line.perPack) + \(line.loose) loose = \(units) units
        Expected \(line.expected) · Difference \(difference)
        Minimum \(line.minimum) · Shortfall \(gap)
        """
    }
}

@MainActor final class InventorySession {
    private let reader: any InventoryReader
    private var request: UUID?
    private let clock: () -> Date

    init(_ reader: any InventoryReader, clock: @escaping () -> Date = { Date.now }) {
        self.reader = reader
        self.clock = clock
    }

    func invalidate() { request = nil }

    private func authorize(_ tenant: UUID, token: UUID) async throws -> BotAccess {
        let session = reader.sessionId
        guard let user = reader.userId else { throw BotError.denied }
        let matches = try await reader.memberships().filter { $0.tenantId == tenant }
        try check(token)
        guard reader.userId == user, reader.sessionId == session,
              matches.count == 1, let membership = matches.first,
              membership.active, ["staff", "manager", "owner"].contains(membership.role)
        else { throw BotError.denied }
        return BotAccess(userId: user, tenantId: tenant, role: membership.role, sessionId: session)
    }

    private func check(_ token: UUID) throws {
        try Task.checkCancellation()
        guard token == request else { throw BotError.denied }
    }

    // No writes, retained transcripts, model prompts or fallback to practice reports.
    func lookup(tenant: UUID, barcode: String) async throws -> StockAnswer {
        let token = UUID()
        request = token
        defer { if request == token { invalidate() } }
        let access = try await authorize(tenant, token: token)
        let evidence = try await reader.read(access)
        try check(token)
        guard evidence.access == access else { throw BotError.denied }
        try evidence.snapshot.validate(for: tenant)
        guard try await authorize(tenant, token: token) == access else { throw BotError.denied }
        try check(token)
        let age = clock().timeIntervalSince(evidence.capturedAt)
        guard (0...900).contains(age) else { throw BotError.invalid }
        guard let line = evidence.snapshot.items.first(where: { $0.barcode == barcode })
        else { throw BotError.missing }
        return try StockAnswer(tenantId: tenant, revision: evidence.snapshot.revision,
                               capturedAt: evidence.capturedAt, line: line, units: line.units())
    }
}
