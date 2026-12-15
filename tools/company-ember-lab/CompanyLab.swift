import Foundation

// Standalone simulation. Inputs represent a trusted tracker's current view,
// never raw frames, OCR instructions, or accumulated historical stock.
enum Feed { case glasses, phone }
struct Scope: Equatable {
    let company, location, worker: UUID
}
struct Session: Equatable {
    let scope: Scope
    let feed: Feed
    let id = UUID()
}
enum Observation {
    case identifiedOnly, uncertain, openPack
    case single(UUID)
    case sealedPack(UUID)
    case insidePack(UUID, parent: UUID)
}
struct Track {
    let product: UUID?
    let observation: Observation
}
struct ViewSnapshot {
    let session: Session
    let sequence: Int
    let capturedAt: Date
    let product: UUID
    let tracks: [Track]
}
enum Review: String {
    case steady = "Hold the camera steady so I can verify the items."
    case restart = "The view changed. Start a new scan before counting again."
    case noView = "I need a current view of the shelf."
    case identity = "I can identify the label. How many separate items can you see?"
    case mixed = "Please isolate one product and check the unidentified items."
    case unclear = "Please check which items are separate and which belong to a pack."
    case opened = "How many individual items remain in the opened pack?"
    case switchFeed = "The camera changed. Start a new view and check for overlap."
}
enum Reply: Equatable {
    case denied
    case review(Review)
    case suggestion(sealed: Int, size: Int, singles: Int, visible: Int)
    var spoken: String {
        switch self {
        case .denied: return "I can't access that request."
        case .review(let reason): return reason.rawValue
        case .suggestion(let packs, let size, let singles, let visible):
            let detail = packs > 0 ? "Sealed packs: \(packs) × \(size). Loose items: \(singles)." : "Loose items: \(singles)."
            let noun = visible == 1 ? "unit" : "units"
            return "\(detail) I see \(visible) \(noun) in this view. Please verify before recording."
        }
    }
}

private enum VisionSpecialist {
    struct Breakdown { let packs, singles: Int }
    static func separate(_ observations: [Observation]) -> Result<Breakdown, Review> {
        guard !observations.isEmpty else { return .failure(.noView) }
        guard observations.count <= 1000 else { return .failure(.unclear) }
        var packs = Set<UUID>(), singles = Set<UUID>(), parents = [UUID:UUID]()
        for item in observations {
            switch item {
            case .identifiedOnly: return .failure(.identity)
            case .uncertain: return .failure(.unclear)
            case .openPack: return .failure(.opened)
            case .single(let id): singles.insert(id)
            case .sealedPack(let id): packs.insert(id)
            case .insidePack(let id, let parent):
                if let previous = parents[id], previous != parent { return .failure(.unclear) }
                parents[id] = parent
            }
        }
        guard packs.isDisjoint(with: singles), packs.isDisjoint(with: parents.keys),
              singles.isDisjoint(with: parents.keys), Set(parents.values).isSubset(of: packs)
        else { return .failure(.unclear) }
        return .success(Breakdown(packs:packs.count, singles:singles.count))
    }
}
extension Review: Error {}

private enum InventorySpecialist {
    static func suggest(_ view: ViewSnapshot, capacity: Int) -> Reply {
        guard view.tracks.count <= 1000 else { return .review(.unclear) }
        guard view.tracks.allSatisfy({ $0.product == view.product }) else { return .review(.mixed) }
        let observations = view.tracks.map(\.observation)
        switch VisionSpecialist.separate(observations) {
        case .failure(let reason): return .review(reason)
        case .success(let count):
            let children = observations.compactMap { item -> (UUID,UUID)? in
                if case .insidePack(let id,let parent) = item { return (parent,id) }
                return nil
            }
            let groups = Dictionary(grouping:children,by: { $0.0 })
            guard (1...1000).contains(capacity),
                  groups.values.allSatisfy({ Set($0.map { $0.1 }).count <= capacity }),
                  let result = try? InventoryMath.calculate(.packed(containers:count.packs,size:capacity,loose:count.singles))
            else { return .review(.unclear) }
            return .suggestion(sealed:count.packs,size:capacity,singles:count.singles,visible:result.value)
        }
    }
}

// Monitoring receives only operational state, never a transcript or product.
enum Health: String, Codable { case idle, ready, paused }

// One desk per simulated authenticated worker and location. The catalog is
// supplied by the fixture, never by a camera or by the user's question.
final class CompanyDesk {
    private let scope: Scope
    private let catalog: [UUID:Int]
    private var active: Session?
    private var latest = 0
    private enum Input { case frames, tracks }
    private var input: Input?
    private var evidence = ShelfEvidence()
    private let records: [StockFixture]
    private var currentView: (product: UUID, captured: Date, count: Int)?
    private var revoked = false
    private(set) var health = Health.idle

    init(scope: Scope, catalog: [UUID:Int], records: [StockFixture] = []) {
        self.records = records.filter { $0.company == scope.company && $0.location == scope.location }
        self.scope = scope
        self.catalog = catalog
    }
    func start(_ feed: Feed) -> Session? {
        guard !revoked else { return nil }
        let session = Session(scope:scope,feed:feed)
        currentView = nil
        active = session
        input = nil
        latest = 0
        evidence = ShelfEvidence()
        health = .ready
        return session
    }
    func stop() { currentView = nil; evidence = ShelfEvidence(); active = nil; health = .paused }
    func revoke() { stop(); revoked = true }
    // The selected product and session come from the host, never the words.
    func ask(_ text: String, in session: Session, product: UUID, now: Date = Date()) -> StockAnswer {
        guard !revoked, active == session, catalog[product] != nil else { return .denied }
        guard let intent = StockQuestion.parse(text) else { return .chooseSource }
        return answerInventory(intent, in:session, product:product, now:now)
    }

    // Structured specialist boundary. A future caller supplies an intent,
    // never its own stock value, company privileges or permission to write.
    func answerInventory(_ intent: StockQuestion, in session: Session, product: UUID,
                         now: Date = Date()) -> StockAnswer {
        guard !revoked, active == session, catalog[product] != nil else { return .denied }
        if intent != .visible {
            let rows = records.filter { $0.product == product }
            guard rows.count == 1, let row = rows.first, row.units >= 0,
                  row.revision >= 0, row.updated <= now else { return .missingRecord }
            if intent == .recorded { return .recorded(row.units,revision:row.revision) }
            guard let view = currentView, (0...5).contains(now.timeIntervalSince(view.captured)),
                  row.updated <= view.captured else { return .needView }
            guard view.product == product else { return .unclearProduct }
            return .comparison(visible:view.count,recorded:row.units,revision:row.revision)
        }
        guard let view = currentView, (0...5).contains(now.timeIntervalSince(view.captured))
        else { return .needView }
        guard view.product == product else { return .unclearProduct }
        return .visible(view.count)
    }

    private func suggest(_ view: ViewSnapshot, capacity: Int) -> Reply {
        let answer = InventorySpecialist.suggest(view,capacity:capacity)
        if case .suggestion(_,_,_,let count) = answer {
            currentView = (view.product,view.capturedAt,count)
        }
        return answer
    }

    func observe(_ frame: ShelfFrame, product: UUID, now: Date = Date()) -> Reply {
        guard !revoked, frame.session.scope == scope else { return .denied }
        guard let active else { return .review(.noView) }
        guard frame.session == active else { return .review(.switchFeed) }
        currentView = nil
        guard let size = catalog[product] else { return .denied }
        guard frame.sequence > latest, (0...5).contains(now.timeIntervalSince(frame.capturedAt))
        else { return .review(.noView) }
        guard input != .tracks else { return .review(.restart) }
        input = .frames
        latest = frame.sequence
        switch evidence.read(frame,product:product) {
        case .failure(let reason): return .review(reason)
        case .success(let tracks):
            return suggest(ViewSnapshot(session:active,sequence:latest,
                capturedAt:frame.capturedAt,product:product,tracks:tracks),capacity:size)
        }
    }
    func askVisible(_ view: ViewSnapshot, now: Date = Date()) -> Reply {
        guard !revoked, view.session.scope == scope else { return .denied }
        guard let active else { return .review(.noView) }
        guard view.session == active else { return .review(.switchFeed) }
        currentView = nil
        guard (0...5).contains(now.timeIntervalSince(view.capturedAt)), view.sequence > latest else { return .review(.noView) }
        guard let size = catalog[view.product] else { return .denied }
        guard input != .frames else { return .review(.restart) }
        input = .tracks
        latest = view.sequence
        return suggest(view,capacity:size)
    }
}
