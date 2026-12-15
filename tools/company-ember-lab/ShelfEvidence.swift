import Foundation

// Synthetic inputs after local privacy processing and coordinate normalization.
// Only loose, individual units of one requested product are eligible here.
struct ShelfFrame {
    struct ObjectBox {
        enum Kind { case single, package, unknown }
        let bounds: NormalizedBoundingBox
        let confidence: Double
        let kind: Kind
    }
    struct Label {
        let bounds: NormalizedBoundingBox
        let confidence: Double
        let catalogKey: UUID?
    }
    let session: Session
    let sequence: Int
    let capturedAt: Date
    let objects: [ObjectBox]
    let labels: [Label]
}

private extension NormalizedBoundingBox {
    func encloses(_ label: Self) -> Bool {
        label.x >= x && label.y >= y &&
        label.x + label.width <= x + width && label.y + label.height <= y + height &&
        label.width * label.height < width * height
    }
}

// A single stable view, never a running stock total. Any ambiguous change
// after confirmation requires a new scan, not another increment.
struct ShelfEvidence {
    private var tracker = PhysicalInstanceTracker()
    private var previous: ShelfFrame?
    private var confirmed: [Track] = []
    private var needsRestart = false

    private mutating func reject(_ reason: Review) -> Result<[Track], Review> {
        if !confirmed.isEmpty || reason == .restart { needsRestart = true }
        tracker.reset()
        previous = nil
        confirmed = []
        return .failure(reason)
    }

    mutating func read(_ frame: ShelfFrame, product: UUID) -> Result<[Track], Review> {
        guard !needsRestart else { return .failure(.restart) }
        let objects = frame.objects
        guard !objects.isEmpty else { return reject(frame.labels.isEmpty ? .noView : .identity) }
        guard objects.count <= 64, objects.count == frame.labels.count else { return reject(.unclear) }
        for (i, object) in objects.enumerated() {
            guard object.kind == .single, object.bounds.isValid,
                  (0.8...1).contains(object.confidence),
                  !objects.prefix(i).contains(where: { object.bounds.intersectionOverUnion(with:$0.bounds) > 0 })
            else { return reject(.unclear) }
        }
        var matched = Set<Int>()
        var observations = [ProductObjectObservation]()
        for label in frame.labels {
            guard label.catalogKey == product else { return reject(.mixed) }
            guard label.bounds.isValid, (0.9...1).contains(label.confidence) else { return reject(.unclear) }
            let candidates = objects.indices.filter { objects[$0].bounds.encloses(label.bounds) }
            guard candidates.count == 1, let index = candidates.first, matched.insert(index).inserted
            else { return reject(.unclear) }
            let object = objects[index]
            observations.append(ProductObjectObservation(productKey:product.uuidString,
                bounds:object.bounds,confidence:min(object.confidence,label.confidence)))
        }
        if let prior = previous {
            let elapsed = frame.capturedAt.timeIntervalSince(prior.capturedAt)
            guard frame.sequence > prior.sequence, frame.sequence - prior.sequence == 1,
                  elapsed > 0, elapsed <= 2, prior.labels.first?.catalogKey == product,
                  prior.objects.count == objects.count else { return reject(.restart) }
            var used = Set<Int>()
            for object in objects {
                let hits = prior.objects.indices.filter {
                    prior.objects[$0].bounds.intersectionOverUnion(with:object.bounds) >= tracker.minimumIoU
                }
                guard hits.count == 1, let hit = hits.first, used.insert(hit).inserted else { return reject(.restart) }
            }
        }
        let events = tracker.observe(observations)
        previous = frame
        guard tracker.frameNumber >= tracker.minimumConsecutiveHits else { return .failure(.steady) }
        guard events.allSatisfy({ $0.kind == .counted }),
              confirmed.isEmpty ? events.count == objects.count : events.isEmpty else { return reject(.restart) }
        if confirmed.isEmpty {
            confirmed = events.map { Track(product:product,observation:.single($0.instanceID)) }
        }
        return .success(confirmed)
    }
}
