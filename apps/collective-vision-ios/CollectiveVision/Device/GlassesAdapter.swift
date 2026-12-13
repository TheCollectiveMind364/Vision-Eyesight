// The boundary between the app and a pair of glasses.
//
// The production implementation wraps Meta's Wearables Device Access Toolkit
// (https://github.com/meta/meta-wearables-dat-ios), following Meta's official
// CameraAccess sample. MetaGlassesAdapter is the real implementation; the Vision
// screen lets the wearer choose it or MockGlassesAdapter while disconnected.
// The UI only talks to this protocol, so swapping adapters changes no screens.

import UIKit

enum GlassesAdapterError: Error, Equatable {
    case deviceUnavailable
    case previewFailed
    case teardownFailed

    /// Plain, non-sensitive copy from FIRST_SCREEN_UI_SPEC.md section 6.
    var userMessage: String {
        switch self {
        case .deviceUnavailable: return "Couldn't connect. Check device availability and try again."
        case .previewFailed: return "Camera preview couldn't start. Your device remains connected."
        case .teardownFailed: return "Couldn't safely close the session. Try again."
        }
    }
}

@MainActor
protocol GlassesAdapter: AnyObject {
    /// Runtime capabilities discovered from the active device. Unknown is fail-closed.
    var capabilities: GlassesCapabilitySnapshot { get }

    /// Called with each preview frame while the preview is running.
    var onFrame: (@MainActor (UIImage) -> Void)? { get set }

    /// False while capture is interrupted, reconfiguring, or changing rotation.
    /// True when a new frame may be published. The view model clears the preview
    /// on false and does not restore a raw frame.
    var onSessionStabilityChanged: (@MainActor (Bool) -> Void)? { get set }

    func connect() async throws
    func startSession() async throws
    func startPreview() async throws
    /// Must stop frame delivery, not merely hide frames.
    func stopPreview() async throws
    func endSession() async throws
    func disconnect() async throws

    /// A plain-language detail about the last failure, when the adapter has one.
    var problemDetail: String? { get }
}

extension GlassesAdapter {
    var problemDetail: String? { nil }
}
