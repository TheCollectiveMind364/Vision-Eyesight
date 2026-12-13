// Live count: watch the inventory list build itself while you walk a storage area.

import SwiftUI

struct CountScreen: View {
    @Bindable var session: CountSessionViewModel
    let vision: VisionViewModel
    @State private var selected: StorageLocation? = StorageLocation.wholeStore
    @State private var locationAssistant = CountLocationManager()
    @AppStorage(GlassesStreamQuality.storageKey) private var streamQuality: GlassesStreamQuality = .medium

    private var testReport: RecognitionTestReport {
        RecognitionTestReport(catalog: SmithsWoodsCrossSeed.recognitionCatalog, items: session.items)
    }

    var body: some View {
        NavigationStack {
            Group {
                switch session.phase {
                case .choosingLocation: setup
                case .running, .paused: live
                case .finished: summary
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(session.phase == .choosingLocation ? .large : .inline)
            .onChange(of: session.phase) { _, phase in
                if phase == .running {
                    locationAssistant.startForActiveSession()
                } else {
                    locationAssistant.stop()
                }
            }
        }
    }

    private var title: String {
        switch session.phase {
        case .choosingLocation: return "Count"
        case .running, .paused: return session.location?.name ?? "Live count"
        case .finished: return "Estimate ready"
        }
    }

    // MARK: - Setup

    private var setup: some View {
        List {
            testChecklist
            Section {
                HStack(spacing: 12) {
                    Image(systemName: vision.isCameraLive ? "record.circle.fill" : "camera")
                        .foregroundStyle(vision.isCameraLive ? .red : .secondary)
                    VStack(alignment: .leading) {
                        Text("Camera").font(.headline)
                        Text(vision.cameraText).font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if !vision.isCameraLive {
                        Button("Turn On") { Task { await turnOnCamera() } }
                            .buttonStyle(.borderedProminent)
                            .disabled(vision.activity != .idle)
                    }
                }
                .accessibilityElement(children: .combine)
            } footer: {
                Text("Uses the selected camera source from the Vision tab.")
            }

            Section("Optional location assistance") {
                Button {
                    locationAssistant.requestPermission()
                } label: {
                    Label(locationAssistant.permissionGranted ? "Location permission allowed" : "Allow while using app",
                          systemImage: "location")
                }
                .disabled(locationAssistant.permissionGranted)
                Text(locationAssistant.statusText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("Uses coarse phone location only while a count is running. No background tracking or raw-coordinate upload. Camera recognition remains primary.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Section("Where are you counting? (optional)") {
                ForEach(StorageLocation.allForTest) { location in
                    Button {
                        selected = location
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(location.name).foregroundStyle(.primary)
                                Text("\(location.id) · \(location.kind.rawValue)")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if selected == location {
                                Image(systemName: "checkmark").foregroundStyle(.tint)
                            }
                        }
                    }
                    .tint(.primary)
                    .accessibilityAddTraits(selected == location ? .isSelected : [])
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 6) {
                Button {
                    let location = selected ?? StorageLocation.wholeStore
                    session.start(at: location, cameraLive: vision.isCameraLive)
                    if session.phase == .running { locationAssistant.startForActiveSession() }
                } label: {
                    Label("Start Live Count", systemImage: "dot.radiowaves.left.and.right")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!vision.isCameraLive)
                Text(startHint).font(.caption).foregroundStyle(.secondary)
            }
            .padding()
            .background(.bar)
        }
    }

    private var startHint: String {
        if !vision.isCameraLive { return "Turn on the camera to start." }
        return "Whole Store is selected. Items appear with their catalog location."
    }

    private func turnOnCamera() async {
        if vision.state == .disconnected { await vision.openEyes() }
        await vision.startVision()
    }

    // MARK: - Live

    private var live: some View {
        List {
            Section {
                testBanner
                liveHeader
                    .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
                if let reason = session.pauseReason {
                    Label(reason, systemImage: "pause.circle.fill")
                        .font(.callout)
                        .foregroundStyle(.orange)
                }
            }

            testChecklist

            Section {
                if session.countedItems.isEmpty && session.identifiedItems.isEmpty {
                    Text("Looking for items…").foregroundStyle(.secondary)
                } else if session.countedItems.isEmpty {
                    Text("No visual counts yet.").foregroundStyle(.secondary)
                }
                ForEach(session.countedItems) { item in
                    ItemRow(item: item, highlighted: item.id == session.lastChangedID)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            } header: {
                Text("Seen so far · \(session.countedItems.count) items · \(session.visibleUnitsText) units")
            }

            if !session.identifiedItems.isEmpty {
                Section {
                    ForEach(session.identifiedItems) { item in
                        ItemRow(item: item, highlighted: item.id == session.lastChangedID)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }
                } header: {
                    Text("Identified · \(session.identifiedItems.count) products")
                } footer: {
                    Text("Recognized by barcode or label. A label shows which product it is, not how many, so count these by hand.")
                }
            }

            if !session.unknownItems.isEmpty {
                Section {
                    ForEach(session.unknownItems) { item in
                        ItemRow(item: item, highlighted: item.id == session.lastChangedID)
                            .transition(.opacity)
                    }
                } header: {
                    Text("Couldn't see")
                } footer: {
                    Text("Hidden or closed stock is marked unknown, not guessed. Count it by hand later.")
                }
            }
        }
        .animation(.snappy, value: session.items)
        .safeAreaInset(edge: .bottom) {
            HStack(spacing: 10) {
                if session.phase == .running {
                    Button { session.pause(); locationAssistant.stop() } label: {
                        Label("Pause", systemImage: "pause.fill").frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                } else {
                    Button { session.resume(cameraLive: vision.isCameraLive); if session.phase == .running { locationAssistant.startForActiveSession() } } label: {
                        Label("Resume", systemImage: "play.fill").frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                }
                Button { session.finish(); locationAssistant.stop() } label: {
                    Label("Finish", systemImage: "checkmark").frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            .background(.bar)
        }
    }

    private var testBanner: some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text("Test mode").font(.caption.weight(.semibold))
                Text("Matches appear automatically. Nothing is saved until you decide later.")
                    .font(.caption2)
            }
        } icon: {
            Image(systemName: "flask")
        }
        .foregroundStyle(.secondary)
        .padding(.vertical, 4)
    }

    private var liveHeader: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 10).fill(Color(.secondarySystemBackground))
                // frame is the released image from FramePrivacyGate.
                if let released: ReleasedFrame = vision.latestFrame, let frame = released.uiImage, vision.isCameraLive {
                    Image(uiImage: frame).resizable().scaledToFill()
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                } else {
                    Image(systemName: "eye.slash").font(.title2).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                if vision.isCameraLive {
                    Text("LIVE").font(.caption2.bold())
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(.red, in: Capsule()).foregroundStyle(.white)
                        .padding(6)
                }
            }
            .frame(width: 96, height: 150)
            .accessibilityLabel(vision.isCameraLive ? "Live camera view" : "Camera off")

            VStack(alignment: .leading, spacing: 6) {
                Label(session.phase == .running ? "Counting" : "Paused",
                      systemImage: session.phase == .running ? "dot.radiowaves.left.and.right" : "pause.fill")
                    .font(.headline)
                    .foregroundStyle(session.phase == .running ? .green : .orange)
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    Text(Duration.seconds(session.activeDuration(at: context.date))
                        .formatted(.time(pattern: .minuteSecond)))
                        .font(.title2.monospacedDigit())
                }
                Text("\(session.observations) observations").font(.caption).foregroundStyle(.secondary)
                if session.areaComplete {
                    Label("Nothing new in view", systemImage: "checkmark.circle")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
    }

    // MARK: - Summary

    private var summary: some View {
        List {
            Section {
                Label {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Preliminary estimate").font(.headline)
                        Text("Not an official count. Confirm quantities by hand before using them for orders or records. This estimate isn't saved yet.")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "exclamationmark.circle.fill").foregroundStyle(.orange)
                }
            }
            Section {
                LabeledContent("Test products found", value: "\(testReport.foundCount) of \(testReport.total)")
                if !testReport.unknownBarcodes.isEmpty {
                    LabeledContent("Barcodes not in catalog", value: "\(testReport.unknownBarcodes.count)")
                }
                ShareLink(item: testReport.shareText(date: .now,
                                                     duration: session.activeDuration(at: .now),
                                                     quality: vision.usesRealGlasses ? streamQuality.label : (vision.usesPhoneCamera ? "iPhone camera" : "Simulated"))) {
                    Label("Share Test Results", systemImage: "square.and.arrow.up")
                }
            } header: {
                Text("Recognition test")
            } footer: {
                Text("Plain text: product names, how each was recognized, and barcodes. No images, location, or account details.")
            }
            Section("Totals") {
                LabeledContent("Location", value: session.location.map { "\($0.name) (\($0.id))" } ?? "—")
                LabeledContent("Items seen", value: "\(session.countedItems.count)")
                LabeledContent("Visible units", value: session.visibleUnitsText)
                LabeledContent("Identified (count needed)", value: "\(session.identifiedItems.count)")
                LabeledContent("Couldn't see", value: session.unknownItems.count == 1 ? "1 spot" : "\(session.unknownItems.count) spots")
                LabeledContent("Time", value: Duration.seconds(session.activeDuration(at: .now))
                    .formatted(.time(pattern: .minuteSecond)))
            }
            Section("Items") {
                ForEach(session.countedItems) { ItemRow(item: $0, highlighted: false) }
            }
            if !session.identifiedItems.isEmpty {
                Section("Identified · count needed") {
                    ForEach(session.identifiedItems) { ItemRow(item: $0, highlighted: false) }
                }
            }
            if !session.unknownItems.isEmpty {
                Section("Couldn't see") {
                    ForEach(session.unknownItems) { ItemRow(item: $0, highlighted: false) }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button { session.startOver(); locationAssistant.stop() } label: {
                Label("Count Another Area", systemImage: "arrow.counterclockwise")
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            .padding()
            .background(.bar)
        }
    }
}

// MARK: - Test checklist

extension CountScreen {
    /// Live checklist of the test catalog, ticked as products are identified.
    @ViewBuilder fileprivate var testChecklist: some View {
        let report = testReport
        Section {
            DisclosureGroup {
                ForEach(report.entries) { entry in
                    HStack {
                        Image(systemName: entry.found ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(entry.found ? .green : .secondary)
                        Text(entry.product.name).font(.subheadline)
                            .foregroundStyle(entry.found ? .primary : .secondary)
                        Spacer()
                        if let seen = entry.sighting?.timesSeen { Text("\(seen)×").font(.caption.monospacedDigit()).foregroundStyle(.secondary) }
                    }
                    .accessibilityElement(children: .combine)
                }
            } label: {
                HStack {
                    Label("Test checklist", systemImage: "checklist")
                    Spacer()
                    Text("\(report.foundCount) of \(report.total) found")
                        .font(.subheadline.monospacedDigit().weight(.semibold))
                        .foregroundStyle(report.foundCount > 0 ? .green : .secondary)
                }
            }
        } footer: {
            Text("Products the camera is looking for. Point the selected camera at a label or barcode for a few seconds, about a foot away.")
        }
    }
}

// MARK: - Item row

private struct ItemRow: View {
    let item: DetectedItem
    let highlighted: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(item.name).font(.body.weight(.medium))
                HStack(spacing: 6) {
                    Text(item.category)
                    Text("·")
                    Label(item.evidence.rawValue, systemImage: evidenceSymbol)
                        .labelStyle(.titleAndIcon)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                if item.timesSeen > 1 {
                    Text("Refined after \(item.timesSeen) looks").font(.caption2).foregroundStyle(.secondary)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 3) {
                Text(item.countText)
                    .font(.title3.weight(.semibold).monospacedDigit())
                    .contentTransition(.numericText())
                if !item.isUnknown {
                    Text(item.confidenceText).font(.caption2).foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 2)
        .listRowBackground(highlighted ? Color.accentColor.opacity(0.12) : nil)
        .accessibilityElement(children: .combine)
    }

    private var evidenceSymbol: String {
        switch item.evidence {
        case .visuallyCounted: return "eye"
        case .labelRecognized: return "textformat"
        case .partiallyObscured: return "eye.trianglebadge.exclamationmark"
        case .notObservable: return "questionmark.circle"
        }
    }
}
