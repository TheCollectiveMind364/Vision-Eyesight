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

    init(wearables: WearablesInterface = Wearables.shared) {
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
        return String(describing: registrationState)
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
}
