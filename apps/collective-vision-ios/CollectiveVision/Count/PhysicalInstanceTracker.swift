import Foundation

/// Normalized image-space rectangle. Coordinates are expected in 0...1.
struct NormalizedBoundingBox: Equatable {
    let x: Double
    let y: Double
    let width: Double
    let height: Double

    var isValid: Bool {
        x.isFinite && y.isFinite && width.isFinite && height.isFinite &&
        x >= 0 && y >= 0 && width > 0 && height > 0 &&
        x + width <= 1 && y + height <= 1
    }

    var centerX: Double { x + width / 2 }
    var centerY: Double { y + height / 2 }

    func intersectionOverUnion(with other: NormalizedBoundingBox) -> Double {
        let left = max(x, other.x)
        let top = max(y, other.y)
        let right = min(x + width, other.x + other.width)
        let bottom = min(y + height, other.y + other.height)
        let intersection = max(0, right - left) * max(0, bottom - top)
        let union = width * height + other.width * other.height - intersection
        return union > 0 ? intersection / union : 0
    }
}

struct ProductObjectObservation: Equatable {
    /// Catalog identity (SKU/product ID), not a physical-instance identity.
    let productKey: String
    let bounds: NormalizedBoundingBox
    let confidence: Double

    var isValid: Bool {
        !productKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        bounds.isValid && confidence.isFinite && (0...1).contains(confidence)
    }
}

struct PhysicalInstanceEvent: Equatable {
    enum Kind: Equatable { case counted, manualReview }
    let instanceID: UUID
    let productKey: String
    let kind: Kind
}

/// Session-local association of object detections across consecutive frames.
///
/// This is deliberately independent of barcode/OCR matching and inventory persistence.
/// Call once per camera frame with object-level bounding boxes from a real object detector.
/// It does not itself detect products or infer a SKU from a label.
struct PhysicalInstanceTracker {
    private struct Track {
        let id: UUID
        let productKey: String
        var bounds: NormalizedBoundingBox
        var consecutiveHits: Int
        var missedFrames: Int
        var emitted: Bool
    }

    private struct RecentlyLost {
        let id: UUID
        let productKey: String
        let bounds: NormalizedBoundingBox
        let framesSinceLost: Int
    }

    private(set) var frameNumber = 0
    private var tracks: [Track] = []
    private var recentlyLost: [RecentlyLost] = []

    let minimumConsecutiveHits: Int
    let maximumMissedFrames: Int
    let minimumIoU: Double
    let reacquisitionReviewFrames: Int

    init(minimumConsecutiveHits: Int = 2,
         maximumMissedFrames: Int = 3,
         minimumIoU: Double = 0.25,
         reacquisitionReviewFrames: Int = 30) {
        self.minimumConsecutiveHits = max(1, minimumConsecutiveHits)
        self.maximumMissedFrames = max(0, maximumMissedFrames)
        self.minimumIoU = min(max(minimumIoU, 0), 1)
        self.reacquisitionReviewFrames = max(0, reacquisitionReviewFrames)
    }

    mutating func reset() {
        frameNumber = 0
        tracks.removeAll()
        recentlyLost.removeAll()
    }

    /// Returns one event per newly confirmed physical instance.
    /// A likely reappearance after track loss is sent to manual review, not counted again.
    mutating func observe(_ observations: [ProductObjectObservation]) -> [PhysicalInstanceEvent] {
        let validObservations = observations.filter(\.isValid)
        frameNumber += 1
        recentlyLost = recentlyLost.compactMap { lost in
            let age = lost.framesSinceLost + 1
            return age <= reacquisitionReviewFrames
                ? RecentlyLost(id: lost.id, productKey: lost.productKey, bounds: lost.bounds, framesSinceLost: age)
                : nil
        }

        var events: [PhysicalInstanceEvent] = []
        var matchedTrackIndices = Set<Int>()
        var matchedObservationIndices = Set<Int>()

        // Greedy highest-IoU matching prevents two same-SKU objects from sharing one track.
        let candidates = tracks.indices.flatMap { trackIndex in
            validObservations.indices.compactMap { observationIndex -> (Int, Int, Double)? in
                let track = tracks[trackIndex]
                let observation = validObservations[observationIndex]
                guard track.productKey == observation.productKey else { return nil }
                let overlap = track.bounds.intersectionOverUnion(with: observation.bounds)
                return overlap >= minimumIoU ? (trackIndex, observationIndex, overlap) : nil
            }
        }.sorted { $0.2 > $1.2 }

        for (trackIndex, observationIndex, _) in candidates {
            guard !matchedTrackIndices.contains(trackIndex),
                  !matchedObservationIndices.contains(observationIndex) else { continue }
            matchedTrackIndices.insert(trackIndex)
            matchedObservationIndices.insert(observationIndex)
            tracks[trackIndex].bounds = validObservations[observationIndex].bounds
            tracks[trackIndex].missedFrames = 0
            tracks[trackIndex].consecutiveHits += 1
            if !tracks[trackIndex].emitted,
               tracks[trackIndex].consecutiveHits >= minimumConsecutiveHits,
               validObservations[observationIndex].confidence >= 0.5 {
                tracks[trackIndex].emitted = true
                events.append(.init(instanceID: tracks[trackIndex].id,
                                    productKey: tracks[trackIndex].productKey,
                                    kind: .counted))
            }
        }

        for index in tracks.indices where !matchedTrackIndices.contains(index) {
            tracks[index].missedFrames += 1
            tracks[index].consecutiveHits = 0
        }

        for observationIndex in validObservations.indices where !matchedObservationIndices.contains(observationIndex) {
            let observation = validObservations[observationIndex]
            let possibleReappearance = recentlyLost.first {
                $0.productKey == observation.productKey &&
                $0.bounds.intersectionOverUnion(with: observation.bounds) >= minimumIoU
            }
            if let lost = possibleReappearance {
                events.append(.init(instanceID: lost.id, productKey: observation.productKey, kind: .manualReview))
                recentlyLost.removeAll { $0.id == lost.id }
                continue
            }
            tracks.append(Track(id: UUID(), productKey: observation.productKey,
                                bounds: observation.bounds, consecutiveHits: 1,
                                missedFrames: 0, emitted: false))
        }

        let expired = tracks.filter { $0.missedFrames > maximumMissedFrames }
        for track in expired where track.emitted {
            recentlyLost.append(.init(id: track.id, productKey: track.productKey,
                                      bounds: track.bounds, framesSinceLost: 0))
        }
        tracks.removeAll { $0.missedFrames > maximumMissedFrames }
        return events
    }
}
