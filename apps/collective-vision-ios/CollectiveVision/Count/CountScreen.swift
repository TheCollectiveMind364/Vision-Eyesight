// Live count: watch the inventory list build itself while you walk a storage area.

import SwiftUI

struct CountScreen: View {
    @Bindable var session: CountSessionViewModel
    let vision: VisionViewModel
    let inventory: InventoryScreenModel
    @State private var linkingPack = false
    @State private var learning: DetectedItem?
    @State private var resumeAfterLearning = false
    @State private var savedName: String?
    @State private var selected: StorageLocation? = StorageLocation.wholeStore
    @State private var confirmerName = ""
    @State private var locationAssistant = CountLocationManager()
    private var unmatched: [DetectedItem] {
        session.identifiedItems.filter { $0.id.hasPrefix("barcode:") }
    }

    private var identified: [DetectedItem] {
        session.identifiedItems.filter { !$0.id.hasPrefix("barcode:") }
    }

    @ViewBuilder private var barcodeReview: some View {
        if !unmatched.isEmpty {
            Section {
                ForEach(unmatched) { item in
                    VStack(alignment: .leading, spacing: 10) {
                        Label(String(item.id.dropFirst("barcode:".count)), systemImage: "barcode")
                            .font(.body.monospacedDigit())
                        if let draft = session.drafts[item.id], !draft.title.isEmpty {
                            Text(draft.title).font(.headline)
                        }
                        HStack {
                            Button("Verify product") { selectCode(item, pack: false) }
                            Button("Link pack") { selectCode(item, pack: true) }
                        }.buttonStyle(.bordered)
                    }
                }
            } header: {
                Text("Unmatched barcodes · \(unmatched.count)")
            } footer: {
                Text("Each row is a different code. These codes don’t match a unique saved product and add zero units to your count.")
            }
        }
    }

    private func selectCode(_ item: DetectedItem, pack: Bool) {
        linkingPack = pack
        resumeAfterLearning = session.phase == .running
        if resumeAfterLearning { session.pause() }
        learning = item
    }

    @ViewBuilder private var packaging: some View {
        ForEach(session.packageCounts.values.sorted { $0.id < $1.id }) { count in
            PackageReview(count: count) { session.confirmPackage($0) }
        }
    }

    private var productCount: Int {
        session.countedItems.count + session.packageCounts.values.filter { $0.confirmed && ($0.units ?? 0) > 0 }.count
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
            .sheet(item: $learning, onDismiss: {
                if resumeAfterLearning && vision.isCameraLive { session.resume(cameraLive: true) }
                resumeAfterLearning = false
            }) { item in
                if linkingPack {
                    LinkPackageSheet(code: String(item.id.dropFirst("barcode:".count)), inventory: inventory, vision: vision, draft: session.drafts[item.id] ?? .empty) { scan in
                        session.learned(item.id)
                        session.observePackage(scan)
                        savedName = nil
                    }
                } else {
                    ProductLearningSheet(code: String(item.id.dropFirst("barcode:".count)),
                                         vision: vision, location: session.location?.name ?? "Local",
                                         inventory: inventory, saved: { product in
                        session.learned(item.id)
                        savedName = product.name
                        if let pack = product.package(for: String(item.id.dropFirst("barcode:".count))) {
                            session.observePackage(.init(product: product, pack: pack))
                        }
                    }, draft: session.drafts[item.id] ?? .empty)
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
                Text("Scan a barcode, tap Verify product and show the front label. Review the draft before locking. Use Link pack for an outer barcode.")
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
                    savedName = nil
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


            packaging
            Section {
                if session.countedItems.isEmpty && session.identifiedItems.isEmpty && session.packageCounts.isEmpty {
                    Text("Looking for items…").foregroundStyle(.secondary)
                } else if session.countedItems.isEmpty && session.packageCounts.isEmpty {
                    Text("No visual counts yet.").foregroundStyle(.secondary)
                }
                ForEach(session.countedItems) { item in
                    ItemRow(item: item, highlighted: item.id == session.lastChangedID)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            } header: {
                Text("Seen so far · \(productCount) products · \(session.visibleUnitsText) units")
            }

            if let savedName {
                Label("Saved \(savedName). Show the front or scan the barcode again.", systemImage: "checkmark.circle")
                    .font(.subheadline).foregroundStyle(.green)
            }
            if !session.suggestions.isEmpty && session.phase == .running {
                Section {
                    ForEach(session.suggestions.keys.sorted(), id: \.self) { key in
                        Text("Looks like \(key) · \(session.suggestions[key] ?? 0) possible")
                    }
                } header: { Text("In view now") }
                footer: { Text("Visual estimates only. Show each barcode to verify. These numbers do not add to the total.") }
            }
            barcodeReview
            if !identified.isEmpty {
                Section {
                    ForEach(identified) { item in
                        ItemRow(item: item, highlighted: item.id == session.lastChangedID)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }
                } header: {
                    Text("Identified · \(identified.count) products")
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
                Text("Saved inventory only").font(.caption.weight(.semibold))
                Text("Only verified products can add units. This scan does not change inventory.")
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
                if let image = vision.latestFrame?.uiImage, vision.isCameraLive {
                    Image(uiImage: image).resizable().scaledToFill()
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                } else {
                    VStack(spacing: 4) {
                        Image(systemName: "eye.slash").font(.title2).foregroundStyle(.secondary)
                        if let hold = vision.previewHoldText {
                            Text(hold).font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center)
                        }
                    }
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
            packaging
            Section("Session confirmation") {
                if let confirmation = session.sessionConfirmation {
                    Text("Confirmed by \(confirmation.confirmerName). This session count is not an official inventory record.")
                        .font(.subheadline)
                } else {
                    TextField("Your name", text: $confirmerName)
                        .textInputAutocapitalization(.words)
                    Button("Confirm this session count") {
                        _ = session.confirmSession(named: confirmerName)
                    }
                    .disabled(confirmerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    Text("A name records who checked this session. It does not change stock.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Section("Totals") {
                LabeledContent("Location", value: session.location.map { "\($0.name) (\($0.id))" } ?? "—")
                LabeledContent("Coverage", value: session.areaComplete ? "Scan source completed" : "Stopped early · review remaining area")
                LabeledContent("Products counted", value: "\(productCount)")
                LabeledContent("Visible units", value: session.visibleUnitsText)
                LabeledContent("Identified (count needed)", value: "\(identified.count)")
                LabeledContent("Couldn't see", value: session.unknownItems.count == 1 ? "1 spot" : "\(session.unknownItems.count) spots")
                LabeledContent("Time", value: Duration.seconds(session.activeDuration(at: .now))
                    .formatted(.time(pattern: .minuteSecond)))
            }
            Section("Items") {
                ForEach(session.countedItems) { ItemRow(item: $0, highlighted: false) }
            }
            barcodeReview
            if !identified.isEmpty {
                Section("Identified · count needed") {
                    ForEach(identified) { ItemRow(item: $0, highlighted: false) }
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
