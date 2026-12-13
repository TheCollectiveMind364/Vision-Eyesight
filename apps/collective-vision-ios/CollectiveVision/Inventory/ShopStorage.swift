import Foundation

/// Display names are never storage keys. Offline UUIDs and authenticated tenants
/// occupy separate namespaces, including for matching UUIDs.
enum ShopScope: Hashable {
    case practice
    case local(UUID)
    case business(UUID)

    var key: String {
        switch self {
        case .practice: return "practice"
        case .local(let id): return "local-" + id.uuidString
        case .business(let id): return "business-" + id.uuidString
        }
    }

    var managerAccount: String { self == .practice ? "offline-manager" : "manager-" + key }
    var accessAccount: String { "shop-entry-" + key }

    func directory(root: URL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]) -> URL {
        if self == .practice { return root }
        return root.appendingPathComponent("Shops", isDirectory: true).appendingPathComponent(key, isDirectory: true)
    }

    func inventory(root: URL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]) -> InventoryStore {
        InventoryStore(fileURL: directory(root: root).appendingPathComponent("collective-inventory.json"))
    }
}
