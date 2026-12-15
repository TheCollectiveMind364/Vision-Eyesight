// The approved first screen: Collective Vision, Powered by The Hive.

import MWDATCore
import SwiftUI

struct VisionScreen: View {
    @Bindable var model: VisionViewModel
    let wearables: MetaWearablesConnectionModel?
    @State private var showsFullScreen = false
    @AppStorage(GlassesStreamQuality.storageKey) private var streamQuality: GlassesStreamQuality = .medium

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if let notice = model.notice {
                        NoticeBanner(text: notice) { model.dismissNotice() }
                    }
                    if model.usesPhoneCamera { preview }
                    header
                    cameraSourcePicker
                    if model.usesRealGlasses {
                        metaConnectionCard
                    } else {
                        phoneCameraCard
                    }
                    statusCard
                    if !model.usesPhoneCamera { preview }
                }
                .padding()
            }
            .background(HivePalette.background)
            // Keep the controls visible above the tab bar at all times.
            .safeAreaInset(edge: .bottom) {
                controls
                    .padding(.horizontal)
                    .padding(.vertical, 10)
                    .background(HivePalette.background.opacity(0.98))
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(HivePalette.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
    }

    private var header: some View {
        VStack(spacing: 6) {
            Image("HiveMark")
                .resizable()
                .scaledToFit()
                .frame(width: 64, height: 64)
                .accessibilityHidden(true)
            Text("Collective Vision")
                .font(.system(size: 28, weight: .semibold, design: .rounded))
                .foregroundStyle(HivePalette.text)
            Text("POWERED BY THE HIVE")
                .font(.caption.weight(.semibold))
                .tracking(1.4)
                .foregroundStyle(HivePalette.copper)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }


    private enum CameraSourceChoice: String, CaseIterable, Identifiable {
        case iphone, meta
        var id: String { rawValue }
    }

    private var cameraSourcePicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Camera source", systemImage: "camera")
                .font(.headline)
                .foregroundStyle(HivePalette.text)
            Picker("Camera source", selection: Binding(
                get: { model.usesRealGlasses ? CameraSourceChoice.meta : .iphone },
                set: { choice in
                    switch choice {
                    case .iphone:
                        // Frames from PhoneCameraAdapter stay raw until VisionViewModel submits them to FramePrivacyGate.
                        _ = model.switchAdapter(to: PhoneCameraAdapter())
                    case .meta:
                        if wearables != nil {
                            _ = model.switchAdapter(to: MetaGlassesAdapter(wearables: Wearables.shared))
                        }
                    }
                }
            )) {
                Text("iPhone").tag(CameraSourceChoice.iphone)
                Text("Meta glasses").tag(CameraSourceChoice.meta)
            }
            .pickerStyle(.segmented)
            .disabled(!model.canSwitchAdapter)
            Text("Choose either camera. Both feed the same on-device recognition and inventory pipeline.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(HivePalette.surface, in: RoundedRectangle(cornerRadius: 14))
    }

    private var phoneCameraCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Built-in iPhone camera", systemImage: "camera.fill")
                .font(.headline)
                .foregroundStyle(HivePalette.text)
            Text("Uses the rear iPhone camera. Allow camera access when prompted. Meta registration and Bluetooth are not required.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text("Frames stay on this device and feed the same barcode, label, and physical-item recognition used by the glasses source.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(HivePalette.surface, in: RoundedRectangle(cornerRadius: 14))
    }

    private var metaConnectionCard: some View {
        Group {
            if let wearables {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Label("Meta Wearables", systemImage: "eyeglasses").font(.headline).foregroundStyle(HivePalette.text)
                        Spacer()
                        Text(wearables.registrationText).font(.caption.weight(.medium))
                            .foregroundStyle(wearables.isRegistered ? HivePalette.copper : .secondary)
                    }
                    if wearables.isRegistered {
                        Label("\(wearables.devices.count) device(s) discovered", systemImage: "dot.radiowaves.left.and.right").font(.callout)
                        HStack(spacing: 8) {
                            Circle().fill(wearables.hasActiveDevice ? Color.green : Color.secondary).frame(width: 8, height: 8)
                            Text(wearables.activeDeviceName.map { "Ready: \($0)" } ?? "Waiting for an active pair of glasses").font(.callout)
                        }
                        deviceDiagnostics(wearables)
                    } else {
                        Text("Register through the Meta AI app to discover your glasses.").font(.footnote).foregroundStyle(.secondary)
                        Button { Task { await wearables.register() } } label: {
                            Label(wearables.isRegistering ? "Waiting for Meta AI…" : "Connect Meta Glasses", systemImage: "link")
                                .frame(maxWidth: .infinity, minHeight: 42)
                        }.buttonStyle(.borderedProminent).disabled(wearables.isRegistering)
                    }
                    if wearables.isRegistered && model.usesRealGlasses {
                        qualityPicker
                    }
                    if let error = wearables.errorMessage {
                        HStack(alignment: .top) {
                            Text(error).font(.footnote).foregroundStyle(.orange)
                            Spacer()
                            Button("Dismiss") { wearables.dismissError() }.font(.caption)
                        }
                    }
                    Text("Open Eyes, then Start Vision, streams the glasses camera to this phone. Nothing is recorded or uploaded.")
                        .font(.caption2).foregroundStyle(.secondary)
                }
                .padding().frame(maxWidth: .infinity, alignment: .leading)
                .background(HivePalette.surface, in: RoundedRectangle(cornerRadius: 14))
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Meta Wearables unavailable", systemImage: "eyeglasses").font(.headline)
                    Text("Meta DAT could not initialize in this environment. The rest of Collective Vision remains available.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .padding().frame(maxWidth: .infinity, alignment: .leading)
                .background(HivePalette.surface, in: RoundedRectangle(cornerRadius: 14))
            }
        }
    }

    /// Per-device status from Meta's SDK, so "waiting" always has a visible reason.
    private func deviceDiagnostics(_ wearables: MetaWearablesConnectionModel) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(wearables.deviceDetails) { device in
                VStack(alignment: .leading, spacing: 3) {
                    Text(device.name).font(.callout.weight(.semibold))
                    Text("\(device.link) · \(device.compatibility)").font(.caption)
                        .foregroundStyle(device.compatibility == "Compatible" && device.link == "Connected" ? Color.secondary : Color.orange)
                    Text("\(device.worn) · \(device.arms) · \(device.battery)").font(.caption).foregroundStyle(.secondary)
                    if device.needsGlassesUpdate {
                        Button("Update glasses in Meta AI") { Task { await wearables.openGlassesUpdate() } }
                            .font(.caption.weight(.semibold))
                        Button("Update developer app on glasses") { Task { await wearables.openDATAppUpdate() } }
                            .font(.caption.weight(.semibold))
                    }
                    if device.needsAppUpdate {
                        Text("Collective Vision needs a newer Meta SDK for these glasses.").font(.caption).foregroundStyle(.orange)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .task {
            while !Task.isCancelled {
                wearables.refreshDeviceDetails()
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    /// Video quality for the real glasses. Only changeable while the camera is off.
    private var qualityPicker: some View {
        VStack(alignment: .leading, spacing: 4) {
            Picker("Video quality", selection: $streamQuality) {
                ForEach(GlassesStreamQuality.allCases) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)
            .disabled(model.isCameraLive || model.activity != .idle)
            Text(model.isCameraLive
                 ? "Pause Vision to change video quality."
                 : "Video quality. Medium is the most reliable over Bluetooth; High may need Wi-Fi.")
                .font(.caption2).foregroundStyle(.secondary)
        }
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            StatusRow(
                symbol: model.usesRealGlasses ? "eyeglasses" : "camera",
                title: "Camera source",
                value: model.connectionText
            )
            StatusRow(
                symbol: cameraSymbol,
                title: "Camera",
                value: model.cameraText,
                highlight: model.cameraNeedsIndicator
            )
            if let progress = model.activity.progressText {
                HStack(spacing: 8) {
                    ProgressView()
                    Text(progress).font(.callout)
                }
                .accessibilityElement(children: .combine)
            }
            if let error = model.errorText {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(.callout)
                    .foregroundStyle(.orange)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(HivePalette.surface, in: RoundedRectangle(cornerRadius: 14))
    }

    private var cameraSymbol: String {
        switch model.cameraStatus {
        case .live: return "record.circle.fill"
        case .unconfirmed: return "exclamationmark.triangle.fill"
        case .inactive: return "camera"
        }
    }

    private var preview: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14).fill(HivePalette.surface)
            if let released: ReleasedFrame = model.latestFrame, let frame = released.uiImage, model.isCameraLive {
                Image(uiImage: frame)
                    .resizable()
                    .aspectRatio(contentMode: model.usesPhoneCamera ? .fit : .fill)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .accessibilityLabel("Live camera preview")
            } else {
                VStack(spacing: 6) {
                    Image(systemName: "eye.slash").font(.largeTitle)
                    Text(model.previewHoldText ?? (
                        model.isCameraLive ? "Waiting for camera frames…" :
                        (model.usesPhoneCamera && model.canOpenEyes ? "Tap Open Camera" : "Tap Start Vision")
                    ))
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    Text("Frames stay on this device.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .accessibilityElement(children: .combine)
            }
            if model.isCameraLive {
                VStack {
                    HStack {
                        LiveBadge()
                        if let stats = model.videoStatsText { StatsBadge(text: stats) }
                        Spacer()
                        Button { showsFullScreen = true } label: {
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                                .font(.headline)
                                .padding(8)
                                .background(.black.opacity(0.55), in: Circle())
                                .foregroundStyle(.white)
                        }
                        .accessibilityLabel("Full screen video")
                    }
                    Spacer()
                }
                .padding(10)
            }
        }
        .aspectRatio(9.0 / 16.0, contentMode: .fit)
        .frame(maxHeight: 300)
        .contentShape(Rectangle())
        .onTapGesture { if model.isCameraLive { showsFullScreen = true } }
        .fullScreenCover(isPresented: $showsFullScreen) {
            FullScreenVideoView(model: model)
        }
        // Leave full screen by itself if the camera stops for any reason.
        .onChange(of: model.isCameraLive) { _, isLive in
            if !isLive { showsFullScreen = false }
        }
    }

    private var controls: some View {
        VStack(spacing: 10) {
            ActionButton(title: model.usesRealGlasses ? "Open Eyes" : "Open Camera", symbol: model.usesRealGlasses ? "eye" : "camera", prominent: true, enabled: model.canOpenEyes) {
                await model.openEyes()
                if model.usesPhoneCamera && model.canStartVision {
                    await model.startVision()
                }
            }
            if model.isCameraLive, let phone = model.adapter as? PhoneCameraAdapter {
                Button {
                    phone.rotateClockwise()
                } label: {
                    Label("Rotate 90°", systemImage: "rotate.right")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .accessibilityLabel("Rotate phone camera clockwise")
            }
            if !model.usesPhoneCamera || !model.canOpenEyes {
                HStack(spacing: 10) {
                    ActionButton(title: "Start Vision", symbol: "play.fill", enabled: model.canStartVision) {
                        await model.startVision()
                    }
                    ActionButton(title: "Pause Vision", symbol: "pause.fill", enabled: model.canPauseVision) {
                        await model.pauseVision()
                    }
                }
                ActionButton(title: model.usesRealGlasses ? "Close Eyes" : "Close Camera", symbol: model.usesRealGlasses ? "eye.slash" : "camera", role: .destructive, enabled: model.canCloseEyes) {
                    await model.closeEyes()
                }
            }
        }
    }
}

// MARK: - Pieces

private struct StatusRow: View {
    let symbol: String
    let title: String
    let value: String
    var highlight = false

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .foregroundStyle(highlight ? .red : .secondary)
                .frame(width: 24)
            Text(title).font(.callout.weight(.semibold))
            Spacer()
            Text(value).font(.callout).multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Shows the resolution and frame rate actually arriving from the glasses.
private struct StatsBadge: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.caption2.monospacedDigit().weight(.semibold))
            .padding(.horizontal, 6).padding(.vertical, 3)
            .background(.black.opacity(0.55), in: Capsule())
            .foregroundStyle(.white)
            .accessibilityLabel("Video \(text)")
    }
}

private struct LiveBadge: View {
    var body: some View {
        Label("LIVE", systemImage: "circle.fill")
            .font(.caption.bold())
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(HivePalette.crimson, in: Capsule())
            .foregroundStyle(.white)
            .accessibilityLabel("Camera live")
    }
}

private struct NoticeBanner: View {
    let text: String
    let dismiss: () -> Void

    var body: some View {
        HStack(alignment: .top) {
            Image(systemName: "info.circle")
            Text(text).font(.callout)
            Spacer()
            Button("Dismiss", systemImage: "xmark", action: dismiss)
                .labelStyle(.iconOnly)
        }
        .padding()
        .background(Color.orange.opacity(0.15), in: RoundedRectangle(cornerRadius: 12))
    }
}

private struct ActionButton: View {
    let title: String
    let symbol: String
    var prominent = false
    var role: ButtonRole?
    let enabled: Bool
    let action: () async -> Void

    var body: some View {
        Button(role: role) {
            Task { await action() }
        } label: {
            Label(title, systemImage: symbol)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .modifier(ButtonStyleChoice(prominent: prominent))
        .disabled(!enabled)
    }
}

private struct ButtonStyleChoice: ViewModifier {
    let prominent: Bool
    func body(content: Content) -> some View {
        if prominent {
            content.buttonStyle(.borderedProminent)
        } else {
            content.buttonStyle(.bordered)
        }
    }
}

/// Full-screen glasses video. Double-tap switches between whole frame and fill.
private struct FullScreenVideoView: View {
    let model: VisionViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var fills = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let released: ReleasedFrame = model.latestFrame, let frame = released.uiImage, model.isCameraLive {
                Image(uiImage: frame)
                    .resizable()
                    .aspectRatio(contentMode: fills ? .fill : .fit)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                    .ignoresSafeArea()
                    .accessibilityLabel("Live video from glasses, full screen")
            } else {
                Text("Camera stopped").foregroundStyle(.white)
            }
            VStack {
                HStack {
                    LiveBadge()
                    if let stats = model.videoStatsText { StatsBadge(text: stats) }
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.title3.weight(.semibold))
                            .padding(12)
                            .background(.black.opacity(0.55), in: Circle())
                            .foregroundStyle(.white)
                    }
                    .accessibilityLabel("Exit full screen")
                }
                Spacer()
                Text(fills ? "Double-tap to show the whole frame" : "Double-tap to fill the screen")
                    .font(.caption)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(.black.opacity(0.55), in: Capsule())
                    .foregroundStyle(.white)
            }
            .padding()
        }
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { withAnimation(.snappy) { fills.toggle() } }
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
    }
}

#Preview {
    VisionScreen(model: VisionViewModel(adapter: MockGlassesAdapter()), wearables: nil)
}
