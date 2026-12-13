import Foundation

struct ProductPackage: Codable, Equatable, Identifiable {
    let id: UUID
    let barcode: String
    let size: Int
    var definition: ProductDefinition? = nil
}

struct PackageScan: Equatable {
    let productKey: String
    let name: String
    let pack: ProductPackage

    init(product: InventoryProduct, pack: ProductPackage) {
        productKey = "sku:" + product.sku.lowercased()
        name = product.name
        self.pack = pack
    }

    var detection: Detection {
        Detection(key: "pack:" + pack.id.uuidString, name: name,
                  category: "\(pack.size)-pack", lowCount: nil, highCount: nil,
                  confidence: 1, evidence: .labelRecognized, package: self)
    }
}

/// A barcode identifies packaging, never the number of physical packages.
struct PackageCount: Identifiable, Equatable {
    let id: String
    let name: String
    private(set) var packs: [ProductPackage] = []
    var seen: Set<UUID> { Set(packs.map(\.id)) }
    var sealed: [UUID: Int] = [:]
    var loose = 0
    var openedUnits = 0
    var confirmed = false

    init(scan: PackageScan) {
        id = scan.productKey
        name = scan.name
    }

    mutating func observe(_ pack: ProductPackage) {
        guard !seen.contains(pack.id) else { return }
        packs.append(pack)
        sealed[pack.id] = 1
        confirmed = false
    }

    var units: Int? {
        guard (0...9999).contains(loose), (0...9999).contains(openedUnits) else { return nil }
        var total = loose + openedUnits
        for pack in packs {
            guard (2...1000).contains(pack.size), let n = sealed[pack.id], (0...9999).contains(n) else { return nil }
            total += n * pack.size
        }
        return total
    }
}
