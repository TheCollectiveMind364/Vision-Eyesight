// Christmas fridge proof of concept (Dec 2026): investor demo screen.
// Robbie wears the Meta glasses, looks into the fridge, and the list below fills itself.
// Default mode is Direct Free Cloud (No Mac): frames go straight to Google's Gemini API over HTTPS,
// so it works on cellular or any Wi-Fi. Local Mac Server stays available as the second option.
// The list is session-local: it is never written to inventory and is gone after Clear or relaunch.

import SwiftUI

struct FridgePoCView: View {
    let vision: VisionViewModel
    @State private var controller: FridgeScanController
    @State private var renamingItem: FridgeItem?
    @State private var renameText = ""
    @State private var showSettings = true
    @State private var keyDraft = ""

    init(vision: VisionViewModel) {
        self.vision = vision
        _controller = State(initialValue: FridgeScanController(frameProvider: { [vision] in
            vision.isCameraLive ? vision.latestFrame : nil
        }))
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Mode", selection: Binding(
                        get: { controller.mode },
                        set: { controller.setMode($0) }
                    )) {
                        ForEach(FridgeScanMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                Section {
                    preview
                        .listRowInsets(EdgeInsets())
                    controls
                }
                Section {
                    settingsBar
                }
                Section {
                    if controller.merger.items.isEmpty {
                        Text("Look into the fridge. Items appear after they've been seen twice.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(controller.merger.items) { item in
                        row(for: item)
                    }
                    .onDelete { controller.remove(atOffsets: $0) }
                    if !controller.merger.pendingNames.isEmpty {
                        Text("Checking: " + controller.merger.pendingNames.joined(separator: ", "))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    listHeader
                }
            }
            .navigationTitle("Fridge")
            .alert("Rename item", isPresented: Binding(
                get: { renamingItem != nil },
                set: { if !$0 { renamingItem = nil } }
            )) {
                TextField("Item name", text: $renameText)
                Button("Save") {
                    if let item = renamingItem { controller.rename(id: item.id, to: renameText) }
                    renamingItem = nil
                }
                Button("Cancel", role: .cancel) { renamingItem = nil }
            }
            .onDisappear { controller.stop() }
        }
    }

    // MARK: - Preview and controls

    private var preview: some View {
        ZStack(alignment: .topLeading) {
            if let frame = vision.latestFrame, vision.isCameraLive {
                Image(uiImage: frame)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: 280)
                    .background(Color.black)
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "eyeglasses").font(.largeTitle)
                    Text("Glasses camera is off").font(.headline)
                    if let notice = vision.notice ?? vision.errorText {
                        Text(notice).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 180)
                .padding()
                .background(Color.secondary.opacity(0.12))
            }
            statusPill.padding(10)
        }
    }

    private var controls: some View {
        VStack(spacing: 10) {
            if !vision.isCameraLive {
                Button {
                    Task {
                        if vision.canOpenEyes { await vision.openEyes() }
                        if vision.canStartVision { await vision.startVision() }
                    }
                } label: {
                    Label(vision.activity.progressText ?? "Start glasses camera", systemImage: "eyeglasses")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(vision.activity != .idle || !(vision.canOpenEyes || vision.canStartVision))
            }
            Button {
                if controller.isScanning { controller.stop() } else { controller.start() }
            } label: {
                Label(controller.isScanning ? "Stop Fridge Scan" : "Start Fridge Scan",
                      systemImage: controller.isScanning ? "stop.circle.fill" : "play.circle.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(controller.isScanning ? .red : .green)
        }
        .padding(.vertical, 4)
    }

    private var statusPill: some View {
        let info = statusInfo
        return Text(info.text)
            .font(.caption.weight(.semibold))
            .lineLimit(3)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Capsule().fill(info.color.opacity(0.9)))
            .foregroundStyle(.white)
    }

    private var statusInfo: (text: String, color: Color) {
        switch controller.status {
        case .idle: return ("Idle", .gray)
        case .checking: return ("Checking…", .orange)
        case .connected(let detail): return ("Connected · \(detail)", .blue)
        case .scanning:
            if let ms = controller.lastLatencyMs { return ("Scanning · \(ms) ms", .green) }
            return ("Scanning", .green)
        case .waitingForCamera: return ("Waiting for glasses camera", .orange)
        case .paused(let message): return (message, .orange)
        case .error(let message): return (message, .red)
        }
    }

    // MARK: - Settings

    private var settingsBar: some View {
        DisclosureGroup(isExpanded: $showSettings) {
            switch controller.mode {
            case .directCloud: directCloudSettings
            case .localMac: macSettings
            }
            Picker("Seconds between frames", selection: Binding(
                get: { controller.intervalSeconds },
                set: { controller.setInterval($0) }
            )) {
                ForEach(intervalOptions, id: \.self) { seconds in
                    Text(String(format: "%.1f s", seconds)).tag(seconds)
                }
            }
        } label: {
            Label(settingsLabel, systemImage: controller.mode == .directCloud ? "cloud" : "desktopcomputer")
                .lineLimit(1)
        }
    }

    private var intervalOptions: [Double] {
        var options = FridgeScanMode.intervalChoices
        if !options.contains(controller.intervalSeconds) { options.append(controller.intervalSeconds) }
        return options.sorted()
    }

    private var settingsLabel: String {
        switch controller.mode {
        case .directCloud:
            return controller.hasGeminiKey ? "Gemini · key saved" : "Gemini · no key yet"
        case .localMac:
            return "Mac server: \(controller.serverURLText)"
        }
    }

    @ViewBuilder
    private var directCloudSettings: some View {
        Text(keyStatusText)
            .font(.caption)
            .foregroundStyle(.secondary)
        SecureField("Paste Google AI Studio key", text: $keyDraft)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
        HStack {
            Button("Save Key") {
                if controller.saveGeminiKey(keyDraft) { keyDraft = "" }
            }
            .disabled(keyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            Spacer()
            Button("Clear Key", role: .destructive) {
                controller.clearGeminiKey()
                keyDraft = ""
            }
            .disabled(controller.keySource != .keychain)
        }
        .buttonStyle(.borderless)
        TextField(FridgeGemini.defaultModel, text: $controller.geminiModelText)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .onSubmit { controller.persistGeminiModel() }
        Button("Test") {
            controller.persistGeminiModel()
            Task { await controller.testConnection() }
        }
        .buttonStyle(.borderless)
        Text("Frames go from this phone to Google's Gemini API over HTTPS. Get a free key at aistudio.google.com. The key is kept in this phone's Keychain.")
            .font(.caption2)
            .foregroundStyle(.secondary)
    }

    private var keyStatusText: String {
        switch controller.keySource {
        case .keychain: return "Key saved in the Keychain."
        case .buildSetting: return "Using the key from this build's local settings."
        case .none: return "No key yet."
        }
    }

    @ViewBuilder
    private var macSettings: some View {
        TextField(FridgeScanController.defaultServerURL, text: $controller.serverURLText)
            .keyboardType(.URL)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .onSubmit { controller.persistServerURL() }
        Button("Test") { Task { await controller.testConnection() } }
            .buttonStyle(.borderless)
        Text("Run python3 server.py on the Mac (same Wi-Fi). Use --fake to test without a model.")
            .font(.caption2)
            .foregroundStyle(.secondary)
    }

    // MARK: - List

    private var listHeader: some View {
        HStack {
            Text("\(controller.merger.itemCount) items · \(controller.merger.totalCount) total")
                .font(.headline)
                .textCase(nil)
            Spacer()
            Button("Clear", role: .destructive) { controller.clear() }
                .disabled(controller.merger.items.isEmpty && controller.merger.pendingNames.isEmpty)
                .textCase(nil)
        }
    }

    private func row(for item: FridgeItem) -> some View {
        HStack(spacing: 12) {
            Button {
                renameText = item.name
                renamingItem = item
            } label: {
                Text(item.name)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
            Button { controller.decrement(id: item.id) } label: {
                Image(systemName: "minus.circle").font(.title2)
            }
            .buttonStyle(.borderless)
            .disabled(item.count <= 1)
            .accessibilityLabel("Fewer \(item.name)")
            Text("\(item.count)")
                .font(.title2.monospacedDigit().bold())
                .frame(minWidth: 36)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Capsule().fill(Color.accentColor.opacity(0.18)))
            Button { controller.increment(id: item.id) } label: {
                Image(systemName: "plus.circle").font(.title2)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("More \(item.name)")
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    FridgePoCView(vision: VisionViewModel(adapter: MockGlassesAdapter()))
}
