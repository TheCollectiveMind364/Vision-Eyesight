import Foundation

/// IoU association from on-device detector boxes to stable instance ids.
///
/// Pixels stay in FramePrivacyGate. This type sees categories and boxes only.
/// Thresholds match PhysicalInstanceTracker defaults and are not retuned here:
/// two stable frames, IoU 0.25, object confidence 0.5, three missed frames.
/// The float16 EfficientDet-Lite0 model and the COCO allow-list are unchanged.
/// A person box is a review row and is never a count.
struct DetectionTrackAssociator {
    struct Box: Equatable {
        let category: String
        let bounds: NormalizedBoundingBox
        let confidence: Double
    }

    struct Evidence: Equatable {
        let bounds: NormalizedBoundingBox
        let key: String
        let name: String
        let confidence: Double
    }

    struct Track: Equatable {
        enum Disposition: Equatable {
            case tracking
            case stable
            case personReview
            case ambiguousEvidence
        }

        let instanceID: UUID
        let category: String
        let bounds: NormalizedBoundingBox
        let confidence: Double
        let consecutiveHits: Int
        /// SKU key attached to this instance. Nil when missing, ambiguous, or a person.
        let evidenceKey: String?
        let evidenceName: String?
        let disposition: Disposition

        var reviewDetection: Detection? {
            switch disposition {
            case .personReview:
                return Detection(
                    key: "review:person:\(instanceID.uuidString)",
                    name: "Person in frame",
                    category: "Review · not counted",
                    lowCount: nil,
                    highCount: nil,
                    confidence: confidence,
                    evidence: .notObservable,
                    requiresRecount: true
                )
            case .ambiguousEvidence:
                return Detection(
                    key: "review:ambiguous:\(instanceID.uuidString)",
                    name: evidenceName ?? "Label overlaps more than one object",
                    category: "Review · identity not assigned",
                    lowCount: nil,
                    highCount: nil,
                    confidence: confidence,
                    evidence: .partiallyObscured,
                    requiresRecount: true
                )
            case .tracking, .stable:
                return nil
            }
        }
    }

    /// COCO categories the shelf counter may treat as physical units. Not SKUs.
    static let countableCategories: Set<String> = ["bottle", "cup", "bowl", "wine glass"]
    static let personCategory = "person"

    static func admits(_ category: String) -> Bool {
        countableCategories.contains(category) || category == personCategory
    }

    private struct Slot {
        let id: UUID
        var category: String
        var bounds: NormalizedBoundingBox
        var confidence: Double
        var consecutiveHits: Int
        var missedFrames: Int
        var evidenceKey: String?
        var evidenceName: String?
        var ambiguous: Bool
    }

    private var slots: [Slot] = []
    private var lastFrame = -1

    let minimumConsecutiveHits: Int
    let maximumMissedFrames: Int
    let minimumIoU: Double
    let minimumObjectConfidence: Double

    init(minimumConsecutiveHits: Int = 2,
         maximumMissedFrames: Int = 3,
         minimumIoU: Double = 0.25,
         minimumObjectConfidence: Double = 0.5) {
        self.minimumConsecutiveHits = max(1, minimumConsecutiveHits)
        self.maximumMissedFrames = max(0, maximumMissedFrames)
        self.minimumIoU = min(max(minimumIoU, 0), 1)
        self.minimumObjectConfidence = minimumObjectConfidence
    }

    mutating func reset() {
        slots.removeAll()
        lastFrame = -1
    }

    mutating func observe(frame: Int, boxes: [Box], evidence: [Evidence]) -> [Track] {
        guard frame > lastFrame else { return [] }
        lastFrame = frame
        let visible = boxes.filter { Self.admits($0.category) && $0.bounds.isValid && $0.confidence.isFinite }

        var matchedSlots = Set<Int>()
        var matchedBoxes = Set<Int>()
        let pairs = slots.indices.flatMap { slotIndex in
            visible.indices.compactMap { boxIndex -> (Int, Int, Double)? in
                let slot = slots[slotIndex]
                let box = visible[boxIndex]
                guard slot.category == box.category else { return nil }
                let overlap = slot.bounds.intersectionOverUnion(with: box.bounds)
                return overlap >= minimumIoU ? (slotIndex, boxIndex, overlap) : nil
            }
        }.sorted { $0.2 > $1.2 }

        for (slotIndex, boxIndex, _) in pairs {
            guard !matchedSlots.contains(slotIndex), !matchedBoxes.contains(boxIndex) else { continue }
            matchedSlots.insert(slotIndex)
            matchedBoxes.insert(boxIndex)
            slots[slotIndex].bounds = visible[boxIndex].bounds
            slots[slotIndex].confidence = visible[boxIndex].confidence
            slots[slotIndex].missedFrames = 0
            slots[slotIndex].consecutiveHits += 1
            slots[slotIndex].evidenceKey = nil
            slots[slotIndex].evidenceName = nil
            slots[slotIndex].ambiguous = false
        }

        for index in slots.indices where !matchedSlots.contains(index) {
            slots[index].missedFrames += 1
            slots[index].consecutiveHits = 0
            slots[index].evidenceKey = nil
            slots[index].ambiguous = false
        }

        for boxIndex in visible.indices where !matchedBoxes.contains(boxIndex) {
            let box = visible[boxIndex]
            slots.append(Slot(
                id: UUID(),
                category: box.category,
                bounds: box.bounds,
                confidence: box.confidence,
                consecutiveHits: 1,
                missedFrames: 0,
                evidenceKey: nil,
                evidenceName: nil,
                ambiguous: false
            ))
        }

        var hitsByBox = [Int: [Evidence]]()
        for item in evidence where item.bounds.isValid {
            let hits = visible.indices.filter { visible[$0].bounds.intersectionOverUnion(with: item.bounds) > 0 }
            if hits.count > 1 {
                for index in hits {
                    if let slotIndex = slotIndex(for: visible[index]) {
                        slots[slotIndex].ambiguous = true
                        slots[slotIndex].evidenceKey = nil
                        slots[slotIndex].evidenceName = item.name
                    }
                }
            } else if hits.count == 1, let index = hits.first {
                hitsByBox[index, default: []].append(item)
            }
        }

        for (boxIndex, items) in hitsByBox {
            guard let slotIndex = slotIndex(for: visible[boxIndex]), !slots[slotIndex].ambiguous else { continue }
            guard items.count == 1, let item = items.first else {
                slots[slotIndex].ambiguous = true
                slots[slotIndex].evidenceKey = nil
                continue
            }
            let box = visible[boxIndex]
            let region = item.bounds
            let contained = region.x >= box.bounds.x && region.y >= box.bounds.y &&
                region.x + region.width <= box.bounds.x + box.bounds.width &&
                region.y + region.height <= box.bounds.y + box.bounds.height
            let sole = !visible.indices.contains { other in
                other != boxIndex && visible[other].bounds.intersectionOverUnion(with: region) > 0
            }
            guard contained, sole, item.key.hasPrefix("sku:"), item.key.count > 4,
                  (0.9...1).contains(item.confidence),
                  (minimumObjectConfidence...1).contains(box.confidence),
                  box.category != Self.personCategory else { continue }
            slots[slotIndex].evidenceKey = item.key
            slots[slotIndex].evidenceName = item.name
        }

        let published = slots.filter { $0.missedFrames == 0 }.map { slot -> Track in
            let disposition: Track.Disposition
            if slot.category == Self.personCategory {
                disposition = .personReview
            } else if slot.ambiguous {
                disposition = .ambiguousEvidence
            } else if Self.countableCategories.contains(slot.category),
                      slot.consecutiveHits >= minimumConsecutiveHits,
                      (minimumObjectConfidence...1).contains(slot.confidence) {
                disposition = .stable
            } else {
                disposition = .tracking
            }
            return Track(
                instanceID: slot.id,
                category: slot.category,
                bounds: slot.bounds,
                confidence: slot.confidence,
                consecutiveHits: slot.consecutiveHits,
                evidenceKey: disposition == .personReview || disposition == .ambiguousEvidence ? nil : slot.evidenceKey,
                evidenceName: slot.evidenceName,
                disposition: disposition
            )
        }
        slots.removeAll { $0.missedFrames > maximumMissedFrames }
        return published
    }

    private func slotIndex(for box: Box) -> Int? {
        slots.firstIndex { $0.missedFrames == 0 && $0.category == box.category && $0.bounds == box.bounds }
    }
}
