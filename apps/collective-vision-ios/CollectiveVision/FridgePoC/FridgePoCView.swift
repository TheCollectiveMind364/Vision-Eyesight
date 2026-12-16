// Christmas fridge proof of concept (Dec 2026): investor demo screen.
// Robbie wears the Meta glasses, looks into the fridge, and the list below fills itself.
// The list is session-local: it is never written to inventory and is gone after Clear or relaunch.

import SwiftUI

struct FridgePoCView: View {
    let vision: VisionViewModel
    @State private var controller: FridgeScanController
    @State private var renamingItem: FridgeItem?
    @State private var renameText = ""
    @State private var showServerSettings = false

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
                    preview
                        .listRowInsets(EdgeInsets())
                    controls
                }
                Section {
                    serverBar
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
            .lineLimit(2)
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
        case .error(let message): return (message, .red)
        }
    }

    // MARK: - Server

    private var serverBar: some View {
        DisclosureGroup(isExpanded: $showServerSettings) {
            TextField(FridgeScanController.defaultServerURL, text: $controller.serverURLText)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .onSubmit { controller.persistServerURL() }
            Button("Test") { Task { await controller.testConnection() } }
            Text("Run python3 server.py on the Mac (same Wi-Fi). Use --fake to test without a model.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        } label: {
            Label("Mac server: \(controller.serverURLText)", systemImage: "desktopcomputer")
                .lineLimit(1)
        }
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
