import Foundation

/// Platform-neutral lifecycle shared conceptually with the Android implementation.
enum VisionSessionState: Equatable {
    case disconnected
    case connected
    case sessionActive
    case previewActive
    case failed(String)
}

enum VisionSessionEvent {
    case connected
    case disconnected
    case sessionStarted
    case sessionEnded
    case previewStarted
    case previewStopped
    case failed(String)
}

func reduceVisionSession(_ state: VisionSessionState, _ event: VisionSessionEvent) -> VisionSessionState {
    switch event {
    case .connected:
        return state == .disconnected ? .connected : state
    case .disconnected:
        return state == .connected ? .disconnected : state
    case .sessionStarted:
        return state == .connected ? .sessionActive : state
    case .sessionEnded:
        return state == .sessionActive ? .connected : state
    case .previewStarted:
        return state == .sessionActive ? .previewActive : state
    case .previewStopped:
        return state == .previewActive ? .sessionActive : state
    case .failed(let message):
        return .failed(message)
    }
}
