// Inventory observation sources used by a count session.
// MockItemDetector is retained only for deterministic previews and tests.
// Production counting uses RealInventoryDetector with the active camera frame.

import Foundation

@MainActor
protocol ItemDetector: AnyObject {
    /// True when the detector is a continuous live scanner. Empty frames are not completion.
    var continuesUntilStopped: Bool { get }
    var suggestions: [String: Int] { get }
    var drafts: [String: ScanDraft] { get }
    func catalogChanged()
    /// Prepares a fresh pass of this location.
    func reset(for location: StorageLocation)
    /// Waits for the next observation. Nil completes finite/test detectors only.
    func nextDetection(in location: StorageLocation) async throws -> Detection?
    /// Session-local instance totals. Empty unless the detector keeps a ledger.
    func sessionTotals() -> [String: Int]
}

@MainActor
extension ItemDetector {
    var continuesUntilStopped: Bool { false }
    var suggestions: [String: Int] { [:] }
    var drafts: [String: ScanDraft] { [:] }
    func catalogChanged() {}
    func sessionTotals() -> [String: Int] { [:] }
}

@MainActor
final class MockItemDetector: ItemDetector {
    /// Time between simulated observations. Tests set this to zero.
    var interval: Duration = .milliseconds(1400)

    private var position: [String: Int] = [:]

    func reset(for location: StorageLocation) {
        position[location.id] = 0
    }

    func nextDetection(in location: StorageLocation) async throws -> Detection? {
        if interval > .zero { try await Task.sleep(for: interval) }
        let script = Self.script(for: location.kind)
        let index = position[location.id, default: 0]
        guard index < script.count else { return nil }
        position[location.id] = index + 1
        return script[index]
    }

    // Repeated keys refine an earlier sighting, the way a second look would.
    static func script(for kind: StorageLocation.Kind) -> [Detection] {
        switch kind {
        case .freezer:
            return [
                d("vanilla-3gal", "Vanilla, 3 gal tub", "Ice cream", 4, 4, 0.91, .visuallyCounted),
                d("choc-3gal", "Chocolate, 3 gal tub", "Ice cream", 2, 3, 0.68, .partiallyObscured),
                d("straw-3gal", "Strawberry, 3 gal tub", "Ice cream", 3, 3, 0.88, .visuallyCounted),
                d("choc-3gal", "Chocolate, 3 gal tub", "Ice cream", 3, 3, 0.86, .visuallyCounted),
                d("cookies-3gal", "Cookies & Cream, 3 gal tub", "Ice cream", 2, 2, 0.79, .labelRecognized),
                d("case-stack", "Sealed cases, back stack", "Unknown product", nil, nil, 0.40, .notObservable),
                d("mint-3gal", "Mint Chip, 3 gal tub", "Ice cream", 1, 2, 0.62, .partiallyObscured),
                d("cookies-3gal", "Cookies & Cream, 3 gal tub", "Ice cream", 2, 2, 0.90, .visuallyCounted),
                d("sherbet-3gal", "Rainbow Sherbet, 3 gal tub", "Sherbet", 1, 1, 0.84, .labelRecognized),
            ]
        case .counterFreezer:
            return [
                d("pan-vanilla", "Vanilla, dipping pan", "Ice cream", 1, 1, 0.93, .visuallyCounted),
                d("pan-choc", "Chocolate, dipping pan", "Ice cream", 1, 1, 0.92, .visuallyCounted),
                d("pan-straw", "Strawberry, dipping pan", "Ice cream", 1, 1, 0.90, .visuallyCounted),
                d("pan-mystery", "Pan behind glare", "Unknown flavor", nil, nil, 0.35, .notObservable),
                d("pan-mint", "Mint Chip, dipping pan", "Ice cream", 1, 1, 0.81, .labelRecognized),
                d("pan-mystery", "Butter Pecan, dipping pan", "Ice cream", 1, 1, 0.77, .labelRecognized),
            ]
        case .dryStorage:
            return [
                d("waffle-cones", "Waffle cones, case", "Cones", 6, 6, 0.89, .visuallyCounted),
                d("cake-cones", "Cake cones, case", "Cones", 3, 4, 0.66, .partiallyObscured),
                d("cups-8oz", "8 oz cups, sleeve", "Packaging", 12, 15, 0.58, .partiallyObscured),
                d("sprinkles", "Rainbow sprinkles, 5 lb", "Toppings", 2, 2, 0.87, .labelRecognized),
                d("cake-cones", "Cake cones, case", "Cones", 4, 4, 0.88, .visuallyCounted),
                d("top-shelf", "Top shelf, boxes out of view", "Unknown product", nil, nil, 0.30, .notObservable),
                d("napkins", "Napkins, case", "Paper goods", 5, 5, 0.92, .visuallyCounted),
                d("cups-8oz", "8 oz cups, sleeve", "Packaging", 14, 14, 0.83, .visuallyCounted),
            ]
        case .closet:
            return [
                d("sanitizer", "Sanitizer, 1 gal", "Cleaning", 3, 3, 0.90, .labelRecognized),
                d("gloves", "Gloves, box", "Supplies", 4, 5, 0.70, .partiallyObscured),
                d("closet-bins", "Closed bins", "Unknown product", nil, nil, 0.30, .notObservable),
                d("gloves", "Gloves, box", "Supplies", 5, 5, 0.86, .visuallyCounted),
            ]
        case .aisle, .dairy, .wholeStore:
            return []
        }
    }

    private static func d(_ key: String, _ name: String, _ category: String,
                          _ low: Int?, _ high: Int?, _ confidence: Double, _ evidence: Evidence) -> Detection {
        Detection(key: key, name: name, category: category, lowCount: low, highCount: high,
                  confidence: confidence, evidence: evidence)
    }
}
