// The boundary between the app and a pair of glasses.
//
// The production implementation wraps Meta's Wearables Device Access Toolkit
// (https://github.com/meta/meta-wearables-dat-ios), following Meta's official
// CameraAccess sample. The SDK package is linked and bootstrapped, but the Vision
// screen intentionally remains on MockGlassesAdapter until the native session and
// compressed-frame decoding lifecycle is implemented and verified.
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

    func connect() async throws
    func startSession() async throws
    func startPreview() async throws
    /// Must stop frame delivery, not merely hide frames.
    func stopPreview() async throws
    func endSession() async throws
    func disconnect() async throws
}
