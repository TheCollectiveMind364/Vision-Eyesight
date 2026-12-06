import Foundation

enum POSProvider: String, Codable, CaseIterable, Identifiable {
    case square
    var id: String { rawValue }
    var displayName: String { "Square" }
}

enum POSConnectionStatus: String, Codable {
    case notConnected, connecting, connected, reauthRequired, error
}

/// Stores non-secret connection metadata only. OAuth tokens belong on a secure backend.
struct POSConnection: Codable, Equatable {
    var provider: POSProvider = .square
    var merchantID: String?
    var locationID: String?
    var status: POSConnectionStatus = .notConnected
    var lastCatalogSync: Date?
    var lastError: String?
}

struct POSCatalogItem: Codable, Equatable, Identifiable {
    var externalID: String
    var name: String
    var sku: String?
    var barcode: String?
    var itemDescription: String?
    var quantity: Int?
    var id: String { externalID }
}

struct POSImportPreview: Equatable {
    var items: [POSCatalogItem]
    var newCount: Int
    var updateCount: Int
    var unchangedCount: Int
    var conflictCount: Int
}

/// Planning record only; live vendor/carrier feeds are a later integration.
struct VendorDeliverySchedule: Codable, Equatable, Identifiable {
    var id: UUID = UUID()
    var vendorName: String
    var deliveryDate: Date
    var deliveryWindow: String?
    var referenceNumber: String?
    var notes: String?
    var trackingURL: URL?
    var vendorURL: URL?

    func validate() throws {
        guard !vendorName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw VendorScheduleError.missingVendor
        }
        for link in [trackingURL, vendorURL].compactMap({ $0 }) {
            guard link.scheme?.lowercased() == "https", link.host != nil else {
                throw VendorScheduleError.insecureLink
            }
        }
    }
}

enum VendorScheduleError: Error {
    case missingVendor
    case insecureLink
}
