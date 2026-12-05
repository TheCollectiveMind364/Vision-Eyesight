import SwiftUI

@MainActor
@Observable
final class VisionScreenModel {
    private(set) var state: VisionSessionState = .disconnected
    private(set) var isBusy = false
    private(set) var notice: String?
    private(set) var isSimulated = true

    var connectionLabel: String {
        switch state {
        case .disconnected: "Disconnected"
        case .connected: "Connected"
        case .sessionActive: "Session ready"
        case .previewActive: "Preview active"
        case .failed: "Needs attention"
        }
    }

    var cameraLabel: String {
        state == .previewActive ? "Preview active — simulated only" : "Camera inactive"
    }

    var canConnect: Bool { !isBusy && state == .disconnected }
    var canStart: Bool { !isBusy && (state == .connected || state == .sessionActive) }
    var canPause: Bool { !isBusy && state == .previewActive }
    var canClose: Bool { !isBusy && state != .disconnected }

    func connect() async {
        guard canConnect else { return }
        await perform {
            self.state = reduceVisionSession(self.state, .connected)
        }
    }

    func start() async {
        guard canStart else { return }
        await perform {
            if self.state == .connected {
                self.state = reduceVisionSession(self.state, .sessionStarted)
            }
            self.state = reduceVisionSession(self.state, .previewStarted)
        }
    }

    func pause() async {
        guard canPause else { return }
        await perform {
            self.state = reduceVisionSession(self.state, .previewStopped)
        }
    }

    func close() async {
        guard canClose else { return }
        await perform {
            if self.state == .previewActive {
                self.state = reduceVisionSession(self.state, .previewStopped)
            }
            if self.state == .sessionActive {
                self.state = reduceVisionSession(self.state, .sessionEnded)
            }
            if self.state == .connected {
                self.state = reduceVisionSession(self.state, .disconnected)
            }
        }
    }

    private func perform(_ operation: @escaping @MainActor () -> Void) async {
        guard !isBusy else { return }
        isBusy = true
        notice = nil
        do {
            try await Task.sleep(for: .milliseconds(250))
            operation()
        } catch {
            notice = "The operation could not be completed."
        }
        isBusy = false
    }
}

struct VisionScreen: View {
    @State private var model = VisionScreenModel()

    var body: some View {
        ZStack {
            HiveBackdrop()
            VStack(spacing: 18) {
                VStack(spacing: 5) {
                    Text("THE COLLECTIVE")
                        .font(.caption.weight(.bold))
                        .tracking(4)
                        .foregroundStyle(.cyan)
                    Text("Collective Vision")
                        .font(.largeTitle.bold())
                    Text("POWERED BY THE HIVE")
                        .font(.caption.weight(.semibold))
                        .tracking(2)
                        .foregroundStyle(.white.opacity(0.65))
                }
                .padding(.top, 24)

                VStack(spacing: 14) {
                    statusRow("GLASSES LINK", value: model.connectionLabel, symbol: "eyeglasses")
                    statusRow("CAMERA", value: model.cameraLabel, symbol: "viewfinder")
                    Label("SIMULATED DEVICE — no real glasses connected", systemImage: "info.circle")
                        .font(.caption)
                        .foregroundStyle(.yellow)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(18)
                .background(.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(.cyan.opacity(0.35)))

                ZStack {
                    RoundedRectangle(cornerRadius: 20)
                        .fill(.black.opacity(0.5))
                    VStack(spacing: 10) {
                        Image(systemName: model.state == .previewActive ? "viewfinder.circle.fill" : "eye.slash")
                            .font(.system(size: 54, weight: .light))
                            .foregroundStyle(.cyan)
                        Text(model.state == .previewActive ? "SIMULATED PREVIEW" : "VISION STANDBY")
                            .font(.headline.monospaced())
                        Text(model.state == .previewActive
                             ? "This confirms the UI flow only. No camera frames are being received."
                             : "Camera remains off until you start Vision.")
                            .font(.footnote)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.white.opacity(0.65))
                    }
                    .padding()
                }
                .frame(maxHeight: 220)
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(.cyan.opacity(0.25)))

                if let notice = model.notice {
                    Text(notice).font(.footnote).foregroundStyle(.orange)
                }

                VStack(spacing: 10) {
                    action("Open Eyes", symbol: "eye", enabled: model.canConnect, prominent: true) {
                        await model.connect()
                    }
                    HStack(spacing: 10) {
                        action("Start Vision", symbol: "play.fill", enabled: model.canStart) {
                            await model.start()
                        }
                        action("Pause Vision", symbol: "pause.fill", enabled: model.canPause) {
                            await model.pause()
                        }
                    }
                    action("Close Eyes", symbol: "eye.slash", enabled: model.canClose, destructive: true) {
                        await model.close()
                    }
                }
                Spacer(minLength: 0)
                Text("LOCAL UI PROTOTYPE  •  HARDWARE ADAPTER NOT CONNECTED")
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.45))
                    .padding(.bottom, 8)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
    }

    private func statusRow(_ title: String, value: String, symbol: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol).foregroundStyle(.cyan).frame(width: 24)
            Text(title).font(.caption.weight(.bold)).tracking(1)
            Spacer()
            Text(value).font(.caption).multilineTextAlignment(.trailing)
        }
    }

    private func action(
        _ title: String,
        symbol: String,
        enabled: Bool,
        prominent: Bool = false,
        destructive: Bool = false,
        operation: @escaping () async -> Void
    ) -> some View {
        Button {
            Task { await operation() }
        } label: {
            Label(title, systemImage: symbol)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 48)
        }
        .buttonStyle(.borderedProminent)
        .tint(destructive ? .red : (prominent ? .cyan : .blue))
        .disabled(!enabled)
    }
}

private struct HiveBackdrop: View {
    var body: some View {
        GeometryReader { geometry in
            Canvas { context, size in
                let radius: CGFloat = 28
                let width = radius * 1.75
                let height = radius * 1.52
                let columns = Int(size.width / width) + 2
                let rows = Int(size.height / height) + 2
                for row in 0..<rows {
                    for column in 0..<columns {
                        let x = CGFloat(column) * width + (row.isMultiple(of: 2) ? 0 : width / 2)
                        let y = CGFloat(row) * height
                        var hex = Path()
                        for point in 0..<6 {
                            let angle = CGFloat(point) * .pi / 3 - .pi / 6
                            let p = CGPoint(x: x + radius * cos(angle), y: y + radius * sin(angle))
                            if point == 0 { hex.move(to: p) } else { hex.addLine(to: p) }
                        }
                        hex.closeSubpath()
                        context.stroke(hex, with: .color(.cyan.opacity(0.10)), lineWidth: 1)
                    }
                }
            }
            LinearGradient(
                colors: [.black.opacity(0.88), .blue.opacity(0.24), .black.opacity(0.96)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        .ignoresSafeArea()
        .background(.black)
    }
}
