#if os(iOS)
import SwiftUI
import AVFoundation

/// An isolated Counter conversation. Neither the frame, label nor question
/// enters the general chat history, company records, reports or model prompts.
@MainActor final class CameraCounter: ObservableObject {
    @Published private(set) var conversation = CameraConversation()
    @Published private(set) var frame: CheckedProductFrame?
    @Published private(set) var notice = "Starting camera…"
    @Published private(set) var needsAccess = false
    @Published var input = ""
    private let camera = PhoneProductCamera()
    private var permission: Task<Void,Never>?
    private var watchdog: Task<Void,Never>?
    private var lastFrame = 0.0

    var phase: CameraConversation.Phase { conversation.phase }
    var canAsk: Bool { frame != nil && (phase == .preview || phase == .review) }
    var requesting: Bool { permission != nil }

    func start() {
        stop()
        notice = "Starting camera…"
        let id = conversation.start()
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: begin(id)
        case .notDetermined:
            notice = "Allow the rear camera to inspect a product."
            permission = Task { [weak self] in
                let granted = await AVCaptureDevice.requestAccess(for: .video)
                guard !Task.isCancelled, let self, self.conversation.token == id else { return }
                self.permission = nil
                guard granted else { self.deny(); return }
                guard UIApplication.shared.applicationState == .active else {
                    self.stop(message: "Camera allowed. Tap Start camera to continue.")
                    return
                }
                self.begin(id)
            }
        default: deny()
        }
    }

    private func deny() {
        stop(message: "Allow camera access for Inventory Bots in Settings, then start again.")
        needsAccess = true
    }

    private func begin(_ id: UUID) {
        guard id == conversation.token else { return }
        notice = "Point the camera at one product."
        lastFrame = ProcessInfo.processInfo.systemUptime
        camera.start(id) { [weak self] token, event in self?.receive(token, event) }
        watchdog = Task { [weak self] in
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(1)) } catch { return }
                guard let self, self.conversation.token == id else { return }
                let elapsed = ProcessInfo.processInfo.systemUptime - self.lastFrame
                if elapsed > 8 {
                    self.stop(message: "No camera frames arrived. Check camera access and try again.")
                    return
                }
                if elapsed > 2 && self.frame != nil {
                    self.frame = nil
                    self.notice = "Waiting for a fresh frame."
                }
            }
        }
    }

    func stop(message: String = "Camera stopped. The last view was cleared.") {
        permission?.cancel()
        watchdog?.cancel()
        permission = nil
        watchdog = nil
        camera.stop()
        conversation.stop()
        frame = nil
        input = ""
        notice = message
        needsAccess = false
    }

    private func receive(_ id: UUID, _ event: PhoneProductCamera.Event) {
        guard id == conversation.token else { return }
        switch event {
        case .preview(let photo):
            guard phase == .preview else { return }
            frame = photo
            lastFrame = ProcessInfo.processInfo.systemUptime
        case .shielded(let message):
            guard phase == .preview else { return }
            frame = nil
            notice = message
            lastFrame = ProcessInfo.processInfo.systemUptime
        case .failure(let reason): stop(message: reason)
        case .observation(let observation):
            watchdog?.cancel()
            watchdog = nil
            conversation.receive(observation, for: id)
        }
    }

    func ask(_ text: String) {
        let question = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let frame, canAsk, !question.isEmpty, question.utf8.count <= 240 else { return }
        input = ""
        guard let id = conversation.ask(question) else { return }
        watchdog?.cancel()
        watchdog = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(15)) } catch { return }
            guard let self, self.conversation.token == id, self.phase == .reading else { return }
            self.stop(message: "Reading took too long. Try a clearer label.")
        }
        camera.read(frame, for: id) { [weak self] token, event in self?.receive(token, event) }
    }
}

struct AskCamera: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @Environment(\.openURL) private var openURL
    @StateObject private var counter = CameraCounter()
    @FocusState private var typing: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    preview
                    if let answer = counter.conversation.answer {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Counter · Check the label", systemImage: "shippingbox")
                                .font(.subheadline.bold()).foregroundStyle(.secondary)
                            Text(verbatim: answer).frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding().background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18))
                        .accessibilityElement(children: .combine)
                    }
                    actions
                    Text("Practice only. Keep people and private information out of view. Nothing is saved or added to inventory.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .padding()
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Ask camera")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { close() }
                }
                if counter.phase == .preview {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Stop") { typing = false; counter.stop() }
                    }
                }
            }
        }
        .onAppear { if phase == .active { counter.start() } }
        .onDisappear { counter.stop() }
        .onChange(of: phase) { _, state in
            if state == .background || (state == .inactive && !counter.requesting) {
                typing = false
                counter.stop()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .inventorySessionEnded)) { _ in close() }
    }

    private var preview: some View {
        ZStack {
            Color.black
            if phase == .active, let frame = counter.frame {
                Image(decorative: frame.image, scale: 1).resizable().scaledToFit()
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "viewfinder").font(.largeTitle)
                    Text(counter.notice).multilineTextAlignment(.center)
                }.foregroundStyle(.white).padding()
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: typing ? 150 : (counter.phase == .preview ? 336 : 235))
        .overlay(alignment: .topLeading) {
            if counter.frame != nil {
                let live = counter.phase == .preview
                Label(live ? "Live" : "Frozen view", systemImage: live ? "video.fill" : "pause.fill")
                    .font(.caption.bold()).foregroundStyle(.white)
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(.black.opacity(0.76), in: Capsule()).padding(12)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .accessibilityLabel(counter.frame == nil ? counter.notice : "Product view")
    }

    @ViewBuilder private var actions: some View {
        if counter.phase == .off {
            if counter.needsAccess, let url = URL(string: UIApplication.openSettingsURLString) {
                Button("Camera settings") { openURL(url) }.buttonStyle(.bordered)
            }
            Button("Start camera") { counter.start() }.buttonStyle(.borderedProminent)
        } else if counter.phase == .reading {
            ProgressView("Reading this view on your iPhone…")
        } else {
            let review = counter.phase == .review
            Button {
                typing = false
                if review { counter.start() } else { counter.ask(ProductObservation.Question.describe.rawValue) }
            } label: {
                Label(review ? "Scan next product" : "What do you see?",
                      systemImage: review ? "camera.rotate" : "viewfinder")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).controlSize(.large).disabled(!counter.canAsk)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(ProductObservation.Question.allCases.filter { review || $0 != .describe }, id: \.self) { intent in
                        Button(intent.rawValue) { typing = false; counter.ask(intent.rawValue) }
                            .buttonStyle(.bordered)
                    }
                }
            }.disabled(!counter.canAsk)
            HStack {
                TextField(review ? "Ask about this view" : "Ask about this product", text: $counter.input)
                    .focused($typing).textFieldStyle(.roundedBorder).submitLabel(.send)
                    .onSubmit { submit() }
                Button("Ask") { submit() }
                    .disabled(!counter.canAsk || counter.input.isEmpty || counter.input.utf8.count > 240)
            }
            if counter.input.utf8.count > 240 { Text("Shorten your question.").font(.caption) }
        }
    }

    private func submit() { typing = false; counter.ask(counter.input) }
    private func close() { counter.stop(); dismiss() }
}
#endif
