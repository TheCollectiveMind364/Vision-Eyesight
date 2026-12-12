// Registration and device discovery for Meta Wearables DAT.
// This model deliberately does not start a camera session. Session ownership and
// frame decoding will be added only after the SDK lifecycle is verified.

import MWDATCore
import Observation

@Observable
@MainActor
final class MetaWearablesConnectionModel {
    private(set) var registrationState: RegistrationState
    private(set) var devices: [DeviceIdentifier]
    private(set) var errorMessage: String?
    private(set) var activeDeviceName: String?

    @ObservationIgnored private var registrationTask: Task<Void, Never>?
    @ObservationIgnored private var devicesTask: Task<Void, Never>?
    @ObservationIgnored private var activeDeviceTask: Task<Void, Never>?
    @ObservationIgnored private let deviceSelector: AutoDeviceSelector

    private let wearables: WearablesInterface

    init(wearables: WearablesInterface) {
        self.wearables = wearables
        self.registrationState = wearables.registrationState
        self.devices = wearables.devices
        self.deviceSelector = AutoDeviceSelector(wearables: wearables)

        registrationTask = Task {
            for await state in wearables.registrationStateStream() {
                self.registrationState = state
            }
        }

        devicesTask = Task {
            for await discoveredDevices in wearables.devicesStream() {
                self.devices = discoveredDevices
            }
        }

        // Track the selector's eligible active device separately from the full
        // discovered-device list. Discovery alone does not mean a device is wearable.
        activeDeviceTask = Task {
            for await deviceId in deviceSelector.activeDeviceStream() {
                guard let deviceId, let device = wearables.deviceForIdentifier(deviceId) else {
                    self.activeDeviceName = nil
                    continue
                }
                self.activeDeviceName = device.nameOrId()
            }
        }
    }

    isolated deinit {
        registrationTask?.cancel()
        devicesTask?.cancel()
        activeDeviceTask?.cancel()
    }

    var isRegistered: Bool { registrationState == .registered }
    var isRegistering: Bool { registrationState == .registering }
    var hasActiveDevice: Bool { activeDeviceName != nil }

    var registrationText: String {
        if isRegistered { return "Registered with Meta" }
        if isRegistering { return "Waiting for Meta AI…" }
        switch registrationState {
        case .unavailable: return "Meta AI not available"
        case .available: return "Not registered"
        default: return "Not registered"
        }
    }

    func register() async {
        guard !isRegistering, !isRegistered else { return }
        errorMessage = nil
        do {
            try await wearables.startRegistration()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func dismissError() {
        errorMessage = nil
    }

    // MARK: - Device diagnostics

    /// What Meta's SDK reports about one discovered pair, in plain words.
    struct DeviceDetail: Identifiable, Equatable {
        let id: String
        let name: String
        let link: String
        let compatibility: String
        let needsGlassesUpdate: Bool
        let needsAppUpdate: Bool
        let worn: String
        let arms: String
        let battery: String
    }

    private(set) var deviceDetails: [DeviceDetail] = []

    /// Re-reads each discovered device. Called on a short timer while the card is visible.
    func refreshDeviceDetails() {
        deviceDetails = devices.compactMap { id in
            guard let device = wearables.deviceForIdentifier(id) else { return nil }
            let compat = device.compatibility()
            return DeviceDetail(
                id: device.deviceUUID.uuidString,
                name: device.nameOrId(),
                link: {
                    switch device.linkState {
                    case .connected: return "Connected"
                    case .connecting: return "Connecting…"
                    case .disconnected: return "Not connected"
                    }
                }(),
                compatibility: compat == .compatible ? "Compatible" : compat.displayString,
                needsGlassesUpdate: compat == .deviceUpdateRequired,
                needsAppUpdate: compat == .sdkUpdateRequired,
                worn: {
                    switch device.donState {
                    case .donned: return "On your face"
                    case .doffed: return "Not worn"
                    case .unknown: return "Worn: unknown"
                    }
                }(),
                arms: {
                    switch device.hingeState {
                    case .open: return "Arms open"
                    case .closed: return "Arms folded"
                    case .unknown: return "Arms: unknown"
                    }
                }(),
                battery: device.batteryLevel.map { "Battery \($0)%" } ?? "Battery unknown"
            )
        }
    }

    /// Opens the Meta AI app to update the glasses' firmware.
    func openGlassesUpdate() async {
        do { try await wearables.openFirmwareUpdate() } catch { errorMessage = error.localizedDescription }
    }

    /// Opens the Meta AI app to update the developer-access app on the glasses.
    func openDATAppUpdate() async {
        do { try await wearables.openDATGlassesAppUpdate() } catch { errorMessage = error.localizedDescription }
    }
}
