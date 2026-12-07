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

    @ObservationIgnored private var registrationTask: Task<Void, Never>?
    @ObservationIgnored private var devicesTask: Task<Void, Never>?

    private let wearables: WearablesInterface

    init(wearables: WearablesInterface = Wearables.shared) {
        self.wearables = wearables
        self.registrationState = wearables.registrationState
        self.devices = wearables.devices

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
    }

    isolated deinit {
        registrationTask?.cancel()
        devicesTask?.cancel()
    }

    var isRegistered: Bool { registrationState == .registered }
    var isRegistering: Bool { registrationState == .registering }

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
