import CoreLocation
import Foundation
import Observation

/// Requests permission only after an explicit user action. Location updates run
/// only while a count session is active and are stopped on pause/finish.
@MainActor
@Observable
final class CountLocationManager: NSObject {
    private let manager = CLLocationManager()
    private(set) var permissionGranted = false
    private(set) var statusText = "Off. Location is optional; camera recognition remains primary."
    private var sessionActive = false
    private var userEnabled = false

    override init() {
        super.init()
        manager.delegate = self
        refreshAuthorization()
    }

    func requestPermission() {
        userEnabled = true
        switch manager.authorizationStatus {
        case .notDetermined:
            statusText = "Waiting for your location permission choice."
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            permissionGranted = true
            statusText = "Permission allowed. Location starts only during an active count."
            if sessionActive { startUpdatesIfAllowed() }
        case .denied, .restricted:
            permissionGranted = false
            statusText = "Location is disabled. Counting continues with camera-only context."
        @unknown default:
            permissionGranted = false
            statusText = "Location permission status is unavailable. Camera-only mode remains active."
        }
    }

    func startForActiveSession() {
        sessionActive = true
        guard userEnabled else { return }
        startUpdatesIfAllowed()
    }

    func stop() {
        sessionActive = false
        manager.stopUpdatingLocation()
        latestContext = nil
        if userEnabled && permissionGranted {
            statusText = "Location paused with the count."
        }
    }

    private(set) var latestContext: CountLocationContext?

    private func refreshAuthorization() {
        let status = manager.authorizationStatus
        permissionGranted = status == .authorizedWhenInUse || status == .authorizedAlways
    }

    private func startUpdatesIfAllowed() {
        guard sessionActive, userEnabled else { return }
        guard permissionGranted else {
            statusText = "Location not allowed. Camera-only context remains active."
            return
        }
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        manager.distanceFilter = 20
        manager.startUpdatingLocation()
        statusText = "Location assistance active for this count only."
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        refreshAuthorization()
        if permissionGranted {
            statusText = "Permission allowed. Location starts only during an active count."
            if sessionActive && userEnabled { startUpdatesIfAllowed() }
        } else if manager.authorizationStatus == .denied || manager.authorizationStatus == .restricted {
            statusText = "Location is disabled. Counting continues with camera-only context."
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard sessionActive, userEnabled, let fix = locations.last else { return }
        let context = CountLocationContextFactory.fromFix(
            latitude: fix.coordinate.latitude,
            longitude: fix.coordinate.longitude,
            accuracyMeters: fix.horizontalAccuracy,
            capturedAt: fix.timestamp
        )
        latestContext = context
        statusText = context.isUsable
            ? "Coarse area context available for this count."
            : "Location accuracy is too low here. Camera-only context remains active."
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        latestContext = nil
        statusText = "Location unavailable. Counting continues with camera-only context."
    }
}


extension CountLocationManager: @preconcurrency CLLocationManagerDelegate {}
