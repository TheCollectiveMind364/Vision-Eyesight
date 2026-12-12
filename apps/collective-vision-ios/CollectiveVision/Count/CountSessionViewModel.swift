// A live count: walk a storage area with the camera running and watch the
// inventory list build itself. The result is a preliminary estimate only;
// nothing here writes official inventory (docs/utah_ice_cream_inventory_app.md).

import SwiftUI

@MainActor
@Observable
final class CountSessionViewModel {
    enum Phase: Equatable { case choosingLocation, running, paused, finished }

    private(set) var phase: Phase = .choosingLocation
    var location: StorageLocation?
    /// Items in the order they were first seen.
    private(set) var items: [DetectedItem] = []
    /// The item most recently added or refined, for a brief highlight.
    private(set) var lastChangedID: String?
    private(set) var observations = 0
    private(set) var pauseReason: String?
    /// True once the detector reports nothing more to find in this area.
    private(set) var areaComplete = false

    private var accumulated: TimeInterval = 0
    private var resumedAt: Date?
    private var loop: Task<Void, Never>?

    private let detector: ItemDetector
    private let now: () -> Date

    init(detector: ItemDetector, now: @escaping () -> Date = Date.init) {
        self.detector = detector
        self.now = now
    }

    // MARK: - Derived

    var countedItems: [DetectedItem] { items.filter { !$0.isUnknown } }
    var unknownItems: [DetectedItem] { items.filter(\.isUnknown) }

    var visibleUnitsText: String {
        let low = countedItems.compactMap(\.lowCount).reduce(0, +)
        let high = countedItems.map { $0.highCount ?? $0.lowCount ?? 0 }.reduce(0, +)
        return low == high ? "\(low)" : "\(low)–\(high)"
    }

    func activeDuration(at date: Date) -> TimeInterval {
        accumulated + (resumedAt.map { date.timeIntervalSince($0) } ?? 0)
    }

    // MARK: - Actions

    /// Starts a live count. The caller must already have the camera live.
    func start(at location: StorageLocation, cameraLive: Bool) {
        guard phase == .choosingLocation || phase == .finished else { return }
        guard cameraLive else {
            pauseReason = "Start the camera first."
            return
        }
        self.location = location
        items = []
        observations = 0
        lastChangedID = nil
        areaComplete = false
        accumulated = 0
        detector.reset(for: location)
        resume(cameraLive: true)
    }

    func resume(cameraLive: Bool) {
        guard phase != .running, phase != .finished, location != nil else { return }
        guard cameraLive else {
            pauseReason = "Camera is off. Start Vision to keep counting."
            phase = .paused
            return
        }
        pauseReason = nil
        phase = .running
        resumedAt = now()
        startLoop()
    }

    func pause(reason: String? = nil) {
        guard phase == .running else { return }
        stopLoop()
        phase = .paused
        pauseReason = reason
    }

    /// Called whenever the camera stops, from any screen. A count never continues blind.
    func cameraStopped() {
        pause(reason: "Camera stopped, so the count paused. Nothing was lost.")
    }

    func finish() {
        guard phase == .running || phase == .paused else { return }
        stopLoop()
        phase = .finished
        pauseReason = nil
    }

    /// Discards this estimate and returns to choosing a location.
    func startOver() {
        stopLoop()
        phase = .choosingLocation
        items = []
        observations = 0
        lastChangedID = nil
        areaComplete = false
        accumulated = 0
        pauseReason = nil
    }

    // MARK: - Merging detections

    /// Adds a new item or refines one already on the list.
    func ingest(_ detection: Detection) {
        observations += 1
        let timestamp = now()
        if let index = items.firstIndex(where: { $0.id == detection.key }) {
            var item = items[index]
            item.timesSeen += 1
            item.lastUpdated = timestamp
            // A better look (higher confidence) replaces the earlier estimate.
            if detection.confidence >= item.confidence {
                item.name = detection.name
                item.lowCount = detection.lowCount
                item.highCount = detection.highCount
                item.confidence = detection.confidence
                item.evidence = detection.evidence
            }
            items[index] = item
        } else {
            items.append(DetectedItem(
                id: detection.key,
                name: detection.name,
                category: detection.category,
                lowCount: detection.lowCount,
                highCount: detection.highCount,
                confidence: detection.confidence,
                evidence: detection.evidence,
                timesSeen: 1,
                lastUpdated: timestamp
            ))
        }
        lastChangedID = detection.key
    }

    // MARK: - Loop

    private func startLoop() {
        loop = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, let location = self.location else { return }
                let next: Detection?
                do { next = try await self.detector.nextDetection(in: location) } catch { return }
                guard !Task.isCancelled, self.phase == .running else { return }
                guard let detection = next else {
                    self.areaComplete = true
                    return
                }
                withAnimation(.snappy) { self.ingest(detection) }
            }
        }
    }

    private func stopLoop() {
        loop?.cancel()
        loop = nil
        if let resumedAt {
            accumulated += now().timeIntervalSince(resumedAt)
            self.resumedAt = nil
        }
    }

    /// For tests: wait until the detection loop ends on its own.
    func waitForLoop() async { await loop?.value }
}
