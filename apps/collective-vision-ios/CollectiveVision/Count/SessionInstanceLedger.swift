import Foundation

/// Session-local counts of physical instances.
///
/// A stable track with one SKU counts once. The totals live only in this value.
/// A named confirmation records who accepted the session. It does not write
/// inventory, movements, or sync. Pixels stay in FramePrivacyGate.
struct SessionInstanceLedger {
    private(set) var totals: [String: Int] = [:]
    private var countedInstanceIDs = Set<UUID>()

    mutating func reset() {
        totals = [:]
        countedInstanceIDs = []
    }

    /// Returns session rows for this frame. The same instance id does not increase a total twice.
    mutating func note(_ tracks: [DetectionTrackAssociator.Track]) -> [Detection] {
        var rows: [Detection] = []
        for track in tracks where track.disposition == .stable {
            guard let key = track.evidenceKey else {
                rows.append(Detection(
                    key: "review:unidentified:\(track.instanceID.uuidString)",
                    name: "Object needs a label",
                    category: "Review · not counted",
                    lowCount: nil,
                    highCount: nil,
                    confidence: track.confidence,
                    evidence: .notObservable,
                    requiresRecount: true
                ))
                continue
            }
            if countedInstanceIDs.insert(track.instanceID).inserted {
                totals[key, default: 0] += 1
            }
            let count = totals[key] ?? 0
            rows.append(Detection(
                key: key,
                name: track.evidenceName ?? key,
                category: "Session count",
                lowCount: count,
                highCount: count,
                confidence: track.confidence,
                evidence: .visuallyCounted
            ))
        }
        return rows
    }
}

/// A person's acceptance of the session totals. This is not an official inventory write.
struct SessionCountConfirmation: Equatable {
    let confirmerName: String
    let totals: [String: Int]
    var writesOfficialInventory: Bool { false }

    static func confirm(named name: String, totals: [String: Int]) -> SessionCountConfirmation? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return SessionCountConfirmation(confirmerName: trimmed, totals: totals)
    }
}
