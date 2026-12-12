import Foundation

/// Coarse, ephemeral location context for a user-started foreground count session.
/// Raw coordinates are converted immediately to a coarse cell and are not retained.
struct CountLocationContext: Equatable {
    let areaKey: String?
    let accuracyMeters: Double?
    let capturedAt: Date

    var isUsable: Bool { areaKey != nil }
}

enum CountLocationContextFactory {
    /// Poor indoor GPS must never block counting.
    static let maximumAccuracyMeters = 75.0

    /// Uses a deliberately coarse ~100 m cell; this is context, not navigation.
    static func fromFix(latitude: Double?,
                        longitude: Double?,
                        accuracyMeters: Double?,
                        capturedAt: Date) -> CountLocationContext {
        guard let latitude, let longitude, let accuracyMeters,
              latitude.isFinite, longitude.isFinite, accuracyMeters.isFinite,
              (-90.0...90.0).contains(latitude),
              (-180.0...180.0).contains(longitude),
              accuracyMeters >= 0,
              accuracyMeters <= maximumAccuracyMeters else {
            return CountLocationContext(areaKey: nil,
                                        accuracyMeters: accuracyMeters,
                                        capturedAt: capturedAt)
        }

        let latitudeCell = Int(floor(latitude * 1_000))
        let longitudeCell = Int(floor(longitude * 1_000))
        return CountLocationContext(areaKey: "cell:\(latitudeCell):\(longitudeCell)",
                                    accuracyMeters: accuracyMeters,
                                    capturedAt: capturedAt)
    }
}
