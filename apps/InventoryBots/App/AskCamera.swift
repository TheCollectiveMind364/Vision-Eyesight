#if os(iOS)
import SwiftUI
import AVFoundation

/// An isolated Counter conversation. Neither the frame, label nor question
/// enters the general chat history, company records, reports or model prompts.
@MainActor final class CameraCounter: ObservableObject {
    @Published private(set) var conversation = CameraConversation()
    @Published private(set) var frame: ProductCameraFrame?
    @Published private(set) var notice = "Starting camera…"
    @Published private(set) var needsAccess = false
    @Published var input = ""
    private let camera = PhoneProductCamera()
    private var permission: Task<Void,Never>?
    private var watchdog: Task<Void,Never>?
    private var lastFrame = 0.0

    var canAsk: Bool { frame != nil && conversation.active }
    private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }
    @Published var review: PracticeReview?
    @Published var removal: PracticeProfile?
    @Published var feedback = ""
    private var feedbackUntil = 0.0
    var requesting: Bool { permission != nil }

    private func practiceShelf() -> PracticeShelf? {
        do {
            var folder = URL.applicationSupportDirectory.appendingPathComponent("CounterPractice", isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            var settings = URLResourceValues()
            settings.isExcludedFromBackup = true
            try folder.setResourceValues(settings)
            return try PracticeShelf(directory: folder)
        } catch { return nil }
    }

    func start() {
        stop()
        notice = "Starting camera…"
        let id = conversation.start(shelf: practiceShelf())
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
                let elapsed = self.now - self.lastFrame
                self.conversation.expire(now: self.now)
                if let reading = self.conversation.inFlight, self.now - reading.time > 15 {
                    self.stop(message: "Reading took too long. Start the camera again.")
                    return
                }
                if self.now >= self.feedbackUntil { self.feedback = "" }
                if elapsed > 8 {
                    self.stop(message: "No camera frames arrived. Check camera access and try again.")
                    return
                }
                if elapsed > 2 && self.frame != nil {
                    self.shield()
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
        shield()
        input = ""
        notice = message
        needsAccess = false
    }

    private func shield() {
        frame = nil
        removal = nil
        conversation.shield()
        review = nil
        feedback = ""
    }

    private func receive(_ id: UUID, _ event: PhoneProductCamera.Event) {
        guard id == conversation.token, conversation.active else { return }
        switch event {
        case .preview(let photo):
            frame = photo
            lastFrame = now
            if let request = conversation.preview(photo.scene, now: lastFrame) {
                camera.read(photo, request: request, for: id) { [weak self] token, result in
                    self?.receive(token, result)
                }
            }
        case .shielded(let message):
            shield()
            notice = message
            lastFrame = now
        case .failure(let reason): stop(message: reason)
        case .observation(let request, let observation):
            conversation.receive(observation, for: request, now: now)
        }
        if let review, conversation.review(review.profile.name) != review { self.review = nil }
        if removal != conversation.savedCard { removal = nil }
    }

    func ask(_ text: String) {
        let question = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard canAsk, !question.isEmpty, question.utf8.count <= 240 else { return }
        input = ""
        feedback = ""
        conversation.ask(question)
    }

    func compare(_ code: String) {
        conversation.compare(code, now: now)
        feedback = ""
    }

    func cancelComparison() {
        conversation.cancelComparison()
        review = nil
    }

    func confirm(_ choice: PracticeReview, persist: Bool) {
        let saved = conversation.accept(choice, persist: persist, now: now)
        review = nil
        feedback = saved ? (persist ? "Saved on this phone. Show the barcode to check." : "Confirmed for this session.") :
            "Couldn’t confirm. Check the front again or use this session only."
        feedbackUntil = now + 3
    }

    func forget(_ card: PracticeProfile) {
        removal = nil
        feedback = conversation.forget(card, now: now) ? "Removed from practice." : "Show the saved barcode again."
        feedbackUntil = now + 3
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
                    if counter.canAsk && phase == .active {
                        liveResult
                    }
                    actions
                    if counter.conversation.active {
                        Text(counter.conversation.shelfCount.map { "Practice library · " + String($0) + " of 128 saved on this phone" }
                            ?? "Practice library unavailable · Session only")
                            .font(.footnote.bold())
                    }
                    Text("Practice only. Keep people and private details out of view. Saved labels stay on this phone. Nothing changes stock. No photos are saved.")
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
                if counter.conversation.active {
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
        .frame(height: typing ? 150 : 300)
        .overlay(alignment: .topLeading) {
            if counter.frame != nil {
                Label("Live", systemImage: "video.fill")
                    .font(.caption.bold()).foregroundStyle(.white)
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(.black.opacity(0.76), in: Capsule()).padding(12)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .accessibilityLabel(counter.frame == nil ? counter.notice : "Product view")
    }

    private var liveResult: some View {
        let live = counter.conversation
        return VStack(alignment: .leading, spacing: 10) {
            Label("Counter · " + (live.intent?.rawValue ?? "Ask camera"), systemImage: "shippingbox")
                .font(.subheadline.bold()).foregroundStyle(.secondary)
            if let code = live.comparison {
                Text("Turn this same package to the front. Choose the name only if it matches.")
                Text(verbatim: "Barcode · " + code).font(.caption.monospacedDigit())
                ForEach(live.suggestions, id: \.self) { name in
                    Button { counter.review = live.review(name) } label: {
                        Text(verbatim: name).frame(maxWidth: .infinity, alignment: .leading)
                    }.buttonStyle(.bordered)
                }
                Button("Cancel comparison") { counter.cancelComparison() }
                    .confirmationDialog("Check this practice product", isPresented: Binding(
                        get: { counter.review != nil },
                        set: { if !$0 { counter.review = nil } }
                    ), titleVisibility: .visible, presenting: counter.review) { choice in
                        if let count = live.shelfCount, count < 128 {
                            Button("Remember on this phone") { counter.confirm(choice, persist: true) }
                        }
                        Button("Use name for this session") { counter.confirm(choice, persist: false) }
                        Button("Cancel", role: .cancel) {}
                    } message: { choice in
                        Text(verbatim: choice.profile.summary + "\nBarcode · " + choice.profile.code +
                            "\nSame package? Saved labels are visible to anyone using practice on this phone.")
                    }
            } else {
                Text(verbatim: live.answer ?? (live.inFlight != nil ? "Reading… Keep the label steady." :
                    "Hold one product steady. I’ll read it as you turn it."))
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let card = live.savedCard {
                    Button("Forget this product") { counter.removal = card }
                        .confirmationDialog("Remove this practice product?", isPresented: Binding(
                            get: { counter.removal != nil }, set: { if !$0 { counter.removal = nil } }
                        ), titleVisibility: .visible, presenting: counter.removal) { saved in
                            Button("Forget on this phone", role: .destructive) { counter.forget(saved) }
                            Button("Cancel", role: .cancel) {}
                        } message: { saved in
                            Text(verbatim: saved.summary + "\nBarcode · " + saved.code)
                        }
                }
                if let code = live.comparableCode {
                    Button("Check front label") { typing = false; counter.compare(code) }
                        .buttonStyle(.borderedProminent)
                }
            }
            if !counter.feedback.isEmpty { Text(counter.feedback).font(.footnote) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding().background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18))
    }

    @ViewBuilder private var actions: some View {
        if !counter.conversation.active {
            if counter.needsAccess, let url = URL(string: UIApplication.openSettingsURLString) {
                Button("Camera settings") { openURL(url) }.buttonStyle(.bordered)
            }
            Button("Start camera") { counter.start() }.buttonStyle(.borderedProminent)
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(ProductObservation.Question.allCases, id: \.self) { intent in
                        Button(intent.rawValue) { typing = false; counter.ask(intent.rawValue) }
                            .buttonStyle(.bordered)
                            .tint(counter.conversation.intent == intent ? Color.accentColor : Color.secondary)
                    }
                }
            }.disabled(!counter.canAsk)
            HStack {
                TextField("Ask about this product", text: $counter.input)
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
