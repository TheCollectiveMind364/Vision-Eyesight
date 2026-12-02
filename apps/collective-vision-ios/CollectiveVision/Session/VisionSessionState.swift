// Collective Vision — provider-neutral session state.
//
// Swift counterpart of the Android reducer in
// apps/collective-vision-android/app/src/main/java/com/collective/vision/session/VisionSessionState.kt.
// It contains no Meta SDK calls. Keep the two reducers behaviorally identical.

import Foundation

enum VisionSessionState: Equatable {
    case disconnected
    case connected
    case sessionActive
    case previewActive
    case failed(message: String)
}

enum VisionSessionEvent: Equatable {
    case deviceConnected
    case deviceDisconnected
    case sessionStarted
    case sessionEnded
    case previewStarted
    case previewStopped
    case operationFailed(message: String)
}

/// Pure state reducer. Invalid lifecycle events leave the current state unchanged.
///
/// Required order:
///   disconnected -> connected -> sessionActive -> previewActive
///   previewActive -> sessionActive -> connected -> disconnected
func reduceVisionSession(_ current: VisionSessionState, _ event: VisionSessionEvent) -> VisionSessionState {
    switch event {
    case .deviceConnected:
        return current == .disconnected ? .connected : current
    case .deviceDisconnected:
        return current == .connected ? .disconnected : current
    case .sessionStarted:
        return current == .connected ? .sessionActive : current
    case .sessionEnded:
        return current == .sessionActive ? .connected : current
    case .previewStarted:
        return current == .sessionActive ? .previewActive : current
    case .previewStopped:
        return current == .previewActive ? .sessionActive : current
    case .operationFailed(let message):
        return .failed(message: message)
    }
}
