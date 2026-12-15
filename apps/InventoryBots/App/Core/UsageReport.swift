import Foundation

/// Offline practice evidence. Each array is seven complete consecutive days
/// of consumption, oldest first. Losses and transfers are not consumption.
struct UsageInputs: Codable, Equatable {
    let revision: Int
    var recentWeek: [Int?]?
    var previousWeek: [Int?]?
    var usable: Int?                 // already excludes blocked stock
    var committedFromUsable: Int?    // not part of future demand
    var leadDays: Int?
    var confirmedInboundByArrival: Int?
    var orderMultiple: Int?
    var minimumIsReserve: Bool?
    // Each entry becomes usable after that day's demand. The schedule
    // explains the confirmed total and must never be added to it again.
    var inboundAtDayEnd: [Int]? = nil

    static let example = UsageInputs(revision:1, recentWeek:[2,3,4,3,2,4,3],
        previousWeek:[2,2,2,2,2,2,2], usable:14, committedFromUsable:2,
        leadDays:5, confirmedInboundByArrival:6, orderMultiple:6, minimumIsReserve:true)

    func validate(revision current: Int, count: Int) throws {
        guard current == revision else { throw BotError.invalid }
        for week in [recentWeek, previousWeek].compactMap({ $0 }) {
            guard week.count == 7, week.compactMap({ $0 }).allSatisfy({ (0...1_000_000).contains($0) })
            else { throw BotError.invalid }
        }
        if let usable, !(0...count).contains(usable) { throw BotError.invalid }
        if let committedFromUsable, !(0...(usable ?? count)).contains(committedFromUsable) { throw BotError.invalid }
        if let leadDays, !(0...365).contains(leadDays) { throw BotError.invalid }
        if let confirmedInboundByArrival, !(0...1_000_000).contains(confirmedInboundByArrival) { throw BotError.invalid }
        if let inboundAtDayEnd {
            guard let leadDays, let confirmedInboundByArrival,
                  inboundAtDayEnd.count == leadDays,
                  inboundAtDayEnd.allSatisfy({ (0...1_000_000).contains($0) }),
                  inboundAtDayEnd.reduce(0,+) == confirmedInboundByArrival
            else { throw BotError.invalid }
        }
        if let orderMultiple, !(1...1_000_000).contains(orderMultiple) { throw BotError.invalid }
    }

    private func total(_ week: [Int?]?) -> Int? {
        guard let week, week.count == 7, !week.contains(nil) else { return nil }
        return week.compactMap { $0 }.reduce(0,+)
    }

    // Use cumulative consumption so fractional daily rates round only once.
    // This is the largest temporary deficit, not additional purchase demand.
    private func timing(week: Int, free: Int, days: Int) -> String? {
        guard days > 0, week > 0 else { return nil }
        if inboundAtDayEnd == nil && confirmedInboundByArrival != 0 {
            guard (week * days + 6) / 7 > free else { return nil }
            return "Stock may run out before arrival. Without receipts, the first uncovered day is day \(free * 7 / week + 1). Confirm when deliveries become usable."
        }
        var available = free
        var first: Int?
        var peak = 0
        for day in 1...days {
            let shortage = (week * day + 6) / 7 - available
            if shortage > 0 {
                if first == nil { first = day }
                peak = max(peak,shortage)
            }
            available += inboundAtDayEnd?[day - 1] ?? 0
        }
        guard let first else { return "Projected demand is covered through day \(days) at this rate." }
        let noun = peak == 1 ? "unit" : "units"
        return "First projected shortfall on day \(first). Up to \(peak) \(noun) would be needed earlier. Check delivery timing before ordering."
    }

    fileprivate func summary(count: Int, expected: Int, minimum: Int) -> String {
        guard let used = total(recentWeek) else {
            return "Provide seven complete days of usage. Enter zero only for confirmed days without usage."
        }
        let average = String(format:"%.2f",locale:Locale(identifier:"en_US_POSIX"),Double(used)/7)
        var lines = ["Used \(used) units over 7 days · Average \(average) units/day"]
        if let before = total(previousWeek) {
            let trend = before == used ? "unchanged" : "\(abs(used-before)) " + (used > before ? "more" : "fewer") + " units"
            lines.append("Previous 7 days · \(before) units · \(trend)")
        } else {
            lines.append("Trend unavailable. Provide the previous seven days for comparison.")
        }
        var missing: [String] = []
        if count != expected { missing.append("a recount to resolve the stock difference") }
        if usable == nil { missing.append("usable units") }
        if committedFromUsable == nil { missing.append("commitments against usable stock") }
        if leadDays == nil { missing.append("supplier lead time in days") }
        if confirmedInboundByArrival == nil { missing.append("confirmed inbound units due by arrival") }
        if orderMultiple == nil { missing.append("supplier order multiple") }
        if minimumIsReserve != true { missing.append("approval to use the minimum as the arrival reserve") }
        if count == expected, let usable, let committedFromUsable {
            let free = usable - committedFromUsable
            lines.append("Free stock · \(usable) usable − \(committedFromUsable) committed = \(free) units")
            if used > 0 {
                lines.append("About \(free * 7 / used) full days at this rate before deliveries.")
            } else {
                lines.append("No recent usage. Days of supply unknown.")
            }
            if let schedule = inboundAtDayEnd, schedule.contains(where: { $0 > 0 }) {
                let deliveries = schedule.enumerated().compactMap { index, units in
                    units == 0 ? nil : "day \(index + 1) (+\(units))"
                }
                lines.append("Confirmed receipts after daily usage · " + deliveries.joined(separator:", "))
            }
            if let leadDays, let alert = timing(week:used,free:free,days:leadDays) {
                lines.append(alert)
            }
        }
        if !missing.isEmpty { lines.append("Before estimating an order, confirm " + missing.joined(separator:", ") + ".") }
        guard missing.isEmpty, let usable, let committedFromUsable, let leadDays,
              let inbound = confirmedInboundByArrival, let multiple = orderMultiple
        else { return lines.joined(separator:"\n") }
        let free = usable - committedFromUsable
        // Keep the daily rate rational until rounding demand up to whole units.
        let demand = (used * leadDays + 6) / 7
        let gap = max(0, demand + minimum - free - inbound)
        let lots = (gap + multiple - 1) / multiple
        lines.append("Projected use · \(leadDays) days · Rounded-up units: \(demand)")
        lines.append("Target \(demand) + reserve \(minimum) − free \(free) − confirmed inbound \(inbound) · Gap \(gap) units")
        lines.append("For review · \(lots) × \(multiple) = \(lots * multiple) units")
        return lines.joined(separator:"\n")
    }
}

extension StockSnapshot {
    static func usageExample(company: UUID) -> StockSnapshot {
        var plan = UsageInputs.example
        plan.inboundAtDayEnd = [0,0,0,0,6]
        return StockSnapshot(company:company,revision:1,items:[
            StockLine(barcode:"00421",product:"Practice filters",sealed:2,perPack:6,loose:2,
                      expected:14,minimum:16,planning:plan)
        ])
    }

    func usageReport(for companyID: UUID) throws -> String {
        try validate(for:companyID)
        var parts = ["Offline snapshot \(revision) · Usage and replenishment",
                     "Estimates assume the latest week's rate continues. Review demand and deliveries before ordering. No orders placed."]
        for item in items.sorted(by:{ $0.barcode < $1.barcode }) {
            let count = try item.units()
            let details = item.planning?.summary(count:count,expected:item.expected,minimum:item.minimum)
                ?? "Provide seven days of usage and replenishment details for this revision."
            parts.append("\(item.product) · \(item.barcode)\n" + details)
        }
        return parts.joined(separator:"\n\n")
    }
}
