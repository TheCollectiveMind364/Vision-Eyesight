import Foundation

/// Both rectangles use the upright, uncropped frame with a top-left origin.
struct LiveShelfCounter {
    struct Object {
        let bounds: NormalizedBoundingBox
        let confidence: Double
        /// COCO category from the detector. Empty for callers that only have a box.
        var category: String = ""
    }
    struct Label {
        let bounds: NormalizedBoundingBox
        let identity: Detection
    }
    private var tracker = PhysicalInstanceTracker()
    private var lastFrame = -1
    private var totals: [String: Int] = [:]
    private var confidenceByKey: [String: Double] = [:]
    private var review = Set<String>()

    mutating func process(frame: Int, objects: [Object], labels: [Label]) -> [Detection] {
        guard frame > lastFrame else { return [] }
        lastFrame = frame
        let boxes = objects.filter { $0.bounds.isValid }
        var assignments: [Int: [Label]] = [:]
        var identities: [String: Detection] = [:]
        for label in labels {
            identities[label.identity.key] = label.identity
            let region = label.bounds
            guard region.isValid else { continue }
            let hits = boxes.indices.filter { boxes[$0].bounds.intersectionOverUnion(with: region) > 0 }
            // Even a partial intersection with a second package is ambiguous.
            for index in hits { assignments[index, default: []].append(label) }
        }
        var observations: [ProductObjectObservation] = []
        for (index, matches) in assignments {
            let box = boxes[index]
            guard (0.5...1).contains(box.confidence),
                  matches.count == 1, let label = matches.first,
                  label.identity.key.hasPrefix("sku:"), label.identity.key.count > 4,
                  (0.9...1).contains(label.identity.confidence) else { continue }
            let r = label.bounds, b = box.bounds
            guard r.x >= b.x, r.y >= b.y, r.x + r.width <= b.x + b.width,
                  r.y + r.height <= b.y + b.height,
                  !boxes.indices.contains(where: { $0 != index && boxes[$0].bounds.intersectionOverUnion(with: r) > 0 })
            else { continue }
            observations.append(.init(productKey: label.identity.key, bounds: b, confidence: box.confidence))
        }
        for event in tracker.observe(observations) {
            switch event.kind {
            case .counted:
                let key = event.productKey
                totals[key, default: 0] += 1
                let weakest = observations.filter { $0.productKey == key }.map(\.confidence).min() ?? 0
                confidenceByKey[key] = min(confidenceByKey[key] ?? 1, weakest, identities[key]?.confidence ?? 0)
            case .manualReview: review.insert(event.productKey)
            }
        }
        return identities.keys.sorted().compactMap { key in
            guard let id = identities[key] else { return nil }
            let needsReview = review.contains(key)
            let count = needsReview ? nil : totals[key]
            let confidence = confidenceByKey[key] ?? id.confidence
            return Detection(key: key, name: id.name,
                category: needsReview ? "Possible repeat · verify quantity" : id.category,
                lowCount: count, highCount: count, confidence: confidence,
                evidence: count == nil ? .labelRecognized : .visuallyCounted,
                requiresRecount: needsReview, package: id.package)
        }
    }
}
