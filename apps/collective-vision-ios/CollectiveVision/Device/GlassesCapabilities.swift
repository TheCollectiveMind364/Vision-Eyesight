import Foundation

/// Capabilities exposed by a connected glasses device.
///
/// This is deliberately capability-based rather than model-name-based:
/// devices may expose different features depending on firmware, region,
/// permissions, and DAT version.
enum GlassesCapability: String, CaseIterable, Codable, Hashable, Sendable, Identifiable {
    case cameraStream
    case photoCapture
    case microphoneInput
    case audioOutput
    case displayOutput
    case touchInput
    case gestureInput
    case motionSensors

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .cameraStream: return "Camera stream"
        case .photoCapture: return "Photo capture"
        case .microphoneInput: return "Microphone"
        case .audioOutput: return "Audio output"
        case .displayOutput: return "Glasses display"
        case .touchInput: return "Touch input"
        case .gestureInput: return "Gesture input"
        case .motionSensors: return "Motion sensors"
        }
    }
}

/// A point-in-time capability snapshot reported by the active device adapter.
/// Unknown is not treated as supported; callers must fail closed.
struct GlassesCapabilitySnapshot: Equatable, Codable, Sendable {
    enum Availability: String, Codable, Sendable {
        case unknown
        case available
        case unavailable
        case permissionRequired
    }

    private(set) var availability: [GlassesCapability: Availability]

    init(availability: [GlassesCapability: Availability] = [:]) {
        self.availability = availability
    }

    func state(for capability: GlassesCapability) -> Availability {
        availability[capability] ?? .unknown
    }

    func supports(_ capability: GlassesCapability) -> Bool {
        state(for: capability) == .available
    }

    mutating func set(_ state: Availability, for capability: GlassesCapability) {
        availability[capability] = state
    }

    static let unknown = GlassesCapabilitySnapshot()
}