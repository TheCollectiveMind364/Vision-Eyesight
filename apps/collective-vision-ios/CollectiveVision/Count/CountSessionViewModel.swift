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
    private(set) var items: [DetectedItem] = []
    private(set) var lastChangedID: String?
    private(set) var observations = 0
    private(set) var pauseReason: String?
    private(set) var areaComplete = false

    private(set) var suggestions: [String: Int] = [:]
    /// Set only after a person types their name. Never an official inventory write.
    private(set) var sessionConfirmation: SessionCountConfirmation?

    private(set) var drafts: [String: ScanDraft] = [:]

    func refreshCatalog() { detector.catalogChanged() }

    func learned(_ key: String) {
        drafts.removeValue(forKey: key)
        items.removeAll { $0.id == key && key.hasPrefix("barcode:") }
        detector.catalogChanged()
        suggestions = [:]
    }

    private(set) var packageCounts: [String: PackageCount] = [:]

    func observePackage(_ scan: PackageScan) {
        let key = scan.productKey
        var current = packageCounts[key] ?? PackageCount(scan: scan)
        guard !current.seen.contains(scan.pack.id) else { return }
        current.observe(scan.pack)
        packageCounts[key] = current
        // Once packaging is present, a bottle seen earlier may have been inside
        // the wrapper. Replace this SKU's automatic estimate with one breakdown.
        items.removeAll { $0.id == key }
        suggestions.removeValue(forKey: scan.name)
    }

    func confirmPackage(_ count: PackageCount) {
        guard let existing = packageCounts[count.id], existing.seen == count.seen,
              count.units != nil else { return }
        var confirmed = count
        confirmed.confirmed = true
        packageCounts[count.id] = confirmed
    }

    var packagedUnits: Int {
        packageCounts.values.reduce(0) { $0 + ($1.confirmed ? $1.units ?? 0 : 0) }
    }

    private var accumulated: TimeInterval = 0
    private var resumedAt: Date?
    private var loop: Task<Void, Never>?
    private let detector: ItemDetector
    private let now: () -> Date

    init(detector: ItemDetector, now: @escaping () -> Date = Date.init) {
        self.detector = detector
        self.now = now
    }

    /// Items with a visual count (or range).
    var countedItems: [DetectedItem] { items.filter { !$0.isUnknown && !$0.isIdentifiedOnly } }
    /// Products recognized by barcode or label; quantity still needs a count.
    var identifiedItems: [DetectedItem] { items.filter(\.isIdentifiedOnly) }
    var unknownItems: [DetectedItem] { items.filter(\.isUnknown) }

    var visibleUnitsText: String {
        let low = packagedUnits + countedItems.compactMap(\.lowCount).reduce(0, +)
        let high = packagedUnits + countedItems.map { $0.highCount ?? $0.lowCount ?? 0 }.reduce(0, +)
        return low == high ? "\(low)" : "\(low)–\(high)"
    }

    func activeDuration(at date: Date) -> TimeInterval {
        accumulated + (resumedAt.map { date.timeIntervalSince($0) } ?? 0)
    }

    func start(at location: StorageLocation, cameraLive: Bool) {
        guard phase == .choosingLocation || phase == .finished else { return }
        guard cameraLive else { pauseReason = "Start the camera first."; return }
        packageCounts = [:]
        drafts = [:]
        sessionConfirmation = nil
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

    func cameraStopped() { pause(reason: "Camera stopped, so the count paused. Nothing was lost.") }

    func finish() {
        guard phase == .running || phase == .paused else { return }
        stopLoop()
        phase = .finished
        pauseReason = nil
    }

    /// Records who accepted this session's totals. Does not save inventory.
    func confirmSession(named name: String) -> SessionCountConfirmation? {
        guard phase == .running || phase == .paused || phase == .finished else { return nil }
        guard let confirmation = SessionCountConfirmation.confirm(named: name, totals: detector.sessionTotals()) else {
            return nil
        }
        sessionConfirmation = confirmation
        return confirmation
    }

    func startOver() {
        stopLoop()
        packageCounts = [:]
        drafts = [:]
        sessionConfirmation = nil
        phase = .choosingLocation
        items = []
        observations = 0
        lastChangedID = nil
        areaComplete = false
        accumulated = 0
        pauseReason = nil
    }

    func ingest(_ detection: Detection) {
        if let scan = detection.package { observePackage(scan); return }
        guard packageCounts[detection.key] == nil else { return }
        observations += 1
        let timestamp = now()
        if let index = items.firstIndex(where: { $0.id == detection.key }) {
            var item = items[index]
            item.timesSeen += 1
            item.lastUpdated = timestamp
            if detection.requiresRecount || detection.evidence == .visuallyCounted ||
                (item.evidence != .visuallyCounted && detection.confidence >= item.confidence) {
                item.name = detection.name
                item.category = detection.category
                item.lowCount = detection.lowCount
                item.highCount = detection.highCount
                item.confidence = detection.confidence
                item.evidence = detection.evidence
            }
            items[index] = item
        } else {
            items.append(DetectedItem(
                id: detection.key, name: detection.name, category: detection.category,
                lowCount: detection.lowCount, highCount: detection.highCount,
                confidence: detection.confidence, evidence: detection.evidence,
                timesSeen: 1, lastUpdated: timestamp
            ))
        }
        lastChangedID = detection.key
    }

    private func startLoop() {
        loop = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, let location = self.location else { return }
                let next: Detection?
                do {
                    next = try await self.detector.nextDetection(in: location)
                } catch {
                    guard !Task.isCancelled, self.phase == .running else { return }
                    // A recognition failure must never leave the UI/timer claiming
                    // that a count is live after its worker has exited.
                    self.pause(reason: "Recognition stopped unexpectedly. The count is paused; resume when the camera is ready.")
                    return
                }
                guard !Task.isCancelled, self.phase == .running else { return }
                self.drafts = self.detector.drafts
                let excluded = Set(self.packageCounts.values.map(\.name))
                self.suggestions = self.detector.suggestions.filter { !excluded.contains($0.key) }
                guard let detection = next else {
                    if self.detector.continuesUntilStopped { continue }
                    self.areaComplete = true
                    // Finite detectors (including previews and test sources) signal
                    // completion with nil. End the timer and move to the summary
                    // instead of leaving the screen in a permanently "running" state.
                    self.finish()
                    return
                }
                withAnimation(.snappy) { self.ingest(detection) }
            }
        }
    }

    private func stopLoop() {
        suggestions = [:]
        loop?.cancel()
        loop = nil
        if let resumedAt {
            accumulated += now().timeIntervalSince(resumedAt)
            self.resumedAt = nil
        }
    }

    func waitForLoop() async { await loop?.value }
}
