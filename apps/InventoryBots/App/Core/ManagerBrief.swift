import Foundation

extension StockSnapshot {
    // Only approved offline snapshot data. No estimates of demand or incoming orders.
    func managerBrief(for companyID: UUID) throws -> String {
        try validate(for: companyID)
        var depleted = [String](), low = [String](), reconcile = [String]()
        for item in items.sorted(by: { $0.barcode < $1.barcode }) {
            let count = try item.units()
            let gap = item.minimum - count
            let delta = count - item.expected
            guard gap > 0 || delta != 0 else { continue }
            var detail = [
                "\(item.product) · \(item.barcode)",
                "\(item.sealed) × \(item.perPack) + \(item.loose) loose = \(count) units"
            ]
            if gap > 0 {
                detail.append("\(gap) below minimum of \(item.minimum).")
            }
            if delta != 0 {
                detail.append("Recount · \(abs(delta)) \(delta < 0 ? "below" : "above") expected \(item.expected).")
            }
            let text = detail.joined(separator:"\n")
            if count == 0 && gap > 0 { depleted.append(text) }
            else if gap > 0 { low.append(text) }
            else { reconcile.append(text) }
        }
        let flagged = depleted.count + low.count + reconcile.count
        var parts = ["Offline snapshot \(revision) · \(flagged) of \(items.count) products flagged"]
        if flagged == 0 {
            parts.append("All listed counts match expectations and meet their minimums.")
        } else {
            parts.append("Verify counts first. Check incoming deliveries before ordering.")
            for (title, entries) in [("Out of stock",depleted),("Below minimum",low),
                                     ("Other count differences",reconcile)] where !entries.isEmpty {
                parts.append(title + "\n" + entries.joined(separator:"\n\n"))
            }
        }
        return parts.joined(separator:"\n\n")
    }
}
