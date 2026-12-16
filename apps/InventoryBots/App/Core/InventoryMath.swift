import Foundation

/// Read-only operations on whole counts or whole weights in a common unit.
/// Every input is bounded so even the largest three-factor product fits Int64.
enum InventoryMath {
    enum Problem: Error, Equatable {
        case missing(String)
        case invalid(String)
    }

    struct Result: Equatable {
        let value: Int
        let equation: String
        var unit: String = "units"
        var divisor = 1
        var answer: String { (Decimal(value) / Decimal(divisor)).description }
    }

    // Exact finite decimals only. The parser bounds the numerator and denominator.
    static func ratio(_ numerator: Int, _ denominator: Int, unit: String) throws -> Result {
        guard numerator >= 0, denominator > 0 else { throw Problem.invalid("Check the conversion inputs.") }
        var a = numerator, b = denominator
        while b != 0 { (a, b) = (b, a % b) }
        var reduced = denominator / a
        for factor in [2, 5] {
            while reduced.isMultiple(of: factor) { reduced /= factor }
        }
        guard reduced == 1 else { throw Problem.missing("the rounding precision for this result") }
        let answer = Decimal(numerator) / Decimal(denominator)
        return Result(value: numerator / a, equation: "\(numerator) ÷ \(denominator) = \(answer)",
                      unit: unit, divisor: denominator / a)
    }

    static func soldShare(sold:Int, opening:Int) throws -> Result {
        guard (1...1_000_000).contains(opening), (0...opening).contains(sold) else {
            throw Problem.invalid("Check the opening count and sales for this batch.")
        }
        let share = try ratio(sold * 100, opening, unit:"%")
        return Result(value:share.value, equation:"\(sold) of \(opening) sold = \(share.answer)%",
                       unit:"%",divisor:share.divisor)
    }

    enum Operation: Equatable {
        case packed(containers: Int, size: Int, loose: Int, openedRemainder: Int = 0)
        case combinedContents(packed: Int, loose: Int)
        case exclude(total: Int, excluded: Int)
        case shift(opening: Int, receipts: Int, sales: Int, losses: Int)
        case net(gross: Int, containers: Int, tare: Int)
        case display(shelf: Int, endcap: Int, included: Bool, back: Int)
        case totalCost(quantity: Int, unitCents: Int)
        case unitCost(totalCents: Int, quantity: Int)
        case orderPacks(needed: Int, size: Int)
        case portions(usable: Int, size: Int)
        case pallet(pallets: Int, cartons: Int, extra: Int, size: Int, loose: Int)
        case available(physical: Int, allocated: Int, blocked: Int, overlap: Int)
    }

    static func calculate(_ operation: Operation) throws -> Result {
        func validate(_ values: Int...) throws {
            guard values.allSatisfy({ (0...1_000_000).contains($0) }) else {
                throw Problem.invalid("Use whole quantities from 0 through 1,000,000 per input.")
            }
        }
        func finish(_ value: Int, _ expression: String) throws -> Result {
            guard value >= 0 else { throw Problem.invalid("The result is negative. Reconcile the quantities.") }
            return Result(value: value, equation: "\(expression) = \(value)")
        }
        switch operation {
        case let .packed(count, size, loose, remaining):
            try validate(count, size, loose, remaining)
            guard size > 0 else { throw Problem.invalid("Pack size must be positive.") }
            guard remaining < size else { throw Problem.invalid("Check the remainder of the opened pack.") }
            let extra = remaining == 0 ? "" : " + \(remaining)"
            return try finish(count * size + loose + remaining, "\(count) × \(size) + \(loose)" + extra)
        case let .combinedContents(packed, loose):
            try validate(packed, loose)
            return try finish(packed + loose, "\(packed) + \(loose)")
        case let .exclude(total, excluded):
            try validate(total, excluded)
            return try finish(total - excluded, "\(total) − \(excluded)")
        case let .shift(opening, receipts, sales, losses):
            try validate(opening, receipts, sales, losses)
            return try finish(opening + receipts - sales - losses,
                              "\(opening) + \(receipts) − \(sales) − \(losses)")
        case let .net(gross, containers, tare):
            try validate(gross, containers, tare)
            return try finish(gross - containers * tare, "\(gross) − (\(containers) × \(tare))")
        case let .display(shelf, endcap, included, back):
            try validate(shelf, endcap, back)
            guard !included || endcap <= shelf else { throw Problem.invalid("Check the included subtotal.") }
            return try finish(shelf + (included ? 0 : endcap) + back,
                              included ? "\(shelf) + \(back) (endcap included)" : "\(shelf) + \(endcap) + \(back)")
        case let .totalCost(quantity, unitCents):
            try validate(quantity, unitCents)
            return Result(value:quantity * unitCents, equation:"\(quantity) × \(unitCents) = \(quantity * unitCents)", unit:"cents")
        case let .unitCost(totalCents, quantity):
            try validate(totalCents, quantity)
            guard quantity > 0 else { throw Problem.invalid("Confirm a positive purchase quantity.") }
            return try ratio(totalCents, quantity, unit:"cents")
        case let .orderPacks(needed, size):
            try validate(needed, size)
            guard size > 0 else { throw Problem.invalid("Pack size must be positive.") }
            return try finish(needed / size + (needed % size == 0 ? 0 : 1), "ceil(\(needed) ÷ \(size))")
        case let .portions(usable, size):
            try validate(usable, size)
            guard size > 0 else { throw Problem.invalid("Portion size must be positive.") }
            return try finish(usable / size, "floor(\(usable) ÷ \(size))")
        case let .pallet(pallets, cartons, extra, size, loose):
            try validate(pallets, cartons, extra, size, loose)
            guard cartons > 0, size > 0 else { throw Problem.invalid("Check pallet and carton conversions.") }
            return try finish((pallets * cartons + extra) * size + loose,
                              "(\(pallets) × \(cartons) + \(extra)) × \(size) + \(loose)")
        case let .available(physical, allocated, blocked, overlap):
            try validate(physical, allocated, blocked, overlap)
            guard overlap <= min(allocated, blocked) else { throw Problem.invalid("Overlap exceeds a group.") }
            return try finish(physical - allocated - blocked + overlap,
                              "\(physical) − \(allocated) − \(blocked) + \(overlap)")
        }
    }
}

// Supplied factors are data, not permission to redefine a unit. Keep exact
// ratios within a system separate from rounded cross-system reference values.
extension InventoryMath {
    static let conversionPattern = #"^(?:convert )?(\d{1,7}) (kg|g|lb|oz|us quarts?|us qt|us fl oz|fl oz|l|liters?|ml|dozen|units) to (kg|g|lb|oz|us quarts?|us qt|fl oz|us fl oz|l|liters?|ml|units|dozen)(?: (?:using|use) (\d{1,6}(?:\.\d{1,10})?) \3 per \2)?[.?]?$"#

    static func conversionRequest(_ source: String) throws -> Result? {
        let ns = source as NSString
        guard let m = try NSRegularExpression(pattern:conversionPattern)
            .firstMatch(in:source,range:NSRange(location:0,length:ns.length)) else { return nil }
        func field(_ i: Int) -> String { ns.substring(with:m.range(at:i)) }
        func canonical(_ u: String) -> String {
            ["us quarts":"us qt","us quart":"us qt","us fl oz":"fl oz","liter":"l","liters":"l"][u] ?? u
        }
        let from = canonical(field(2)), to = canonical(field(3))
        guard let n = Int(field(1)), n <= 1_000_000 else { throw Problem.invalid("Quantity exceeds bounds.") }
        let exact = ["kg/g":1000,"lb/oz":16,"us qt/fl oz":32,"l/ml":1000,"dozen/units":12]
        let cross: [String:Decimal] = ["lb/kg":Decimal(string:"0.45359237")!, "fl oz/ml":Decimal(string:"29.5735295625")!]
        let key = from + "/" + to, inverse = to + "/" + from
        let unit = ["ml":"mL","l":"L"][to] ?? to
        let given = m.range(at:4).location != NSNotFound
        if !given {
            if let f = exact[key] { return try ratio(n * f,1,unit:unit) }
            if let f = exact[inverse] { return try ratio(n,f,unit:unit) }
            throw Problem.missing("an explicit cross-system factor")
        }
        let raw = field(4)
        guard let f = Decimal(string:raw,locale:Locale(identifier:"en_US_POSIX")), f > 0 else {
            throw Problem.invalid("Nonpositive factor.")
        }
        let valid: Bool
        if let k = exact[key] { valid = f == Decimal(k) }
        else if let k = exact[inverse] { valid = f * Decimal(k) == 1 }
        else if let k = cross[key] { valid = abs(f - k) * 100 <= k }
        else if let k = cross[inverse] { valid = abs(f * k - 1) * 100 <= 1 }
        else { valid = false }
        guard valid, let numerator = Int(raw.replacingOccurrences(of:".",with:"")) else {
            throw Problem.invalid("Supplied factor conflicts with the reference.")
        }
        let denominator = raw.split(separator:".").dropFirst().first?.reduce(1) { d,_ in d * 10 } ?? 1
        let (product, overflow) = n.multipliedReportingOverflow(by:numerator)
        guard !overflow else { throw Problem.invalid("Measurement exceeds bounds.") }
        let r = try ratio(product, denominator, unit:unit)
        let note = exact[key] != nil || exact[inverse] != nil ? "verified" : "approximation"
        return Result(value:r.value,equation:"\(n) × \(raw) (supplied factor, \(note)) = \(r.answer)",unit:unit,divisor:r.divisor)
    }
}

// Values have already been bound to text. Currency uses integer cents and
// measurements use thousandths of the stated unit. Never round a stock answer.
extension InventoryMath {
    enum Relationship: String {
        case spend, packSpend, value, profit, discount, weightedCost, lotAverage, fifo
        case foodPercent, fillPercent, soldPercent, unsoldPercent, reorder
        case packs, extraOpen, grossWeight, consumed, netStock, openWeight, pours, portions, kits, nested, order
        case short, forSale, afterReturns, parOrder

        func evaluate(_ amounts:[String:Int], unit:String) throws -> Result {
            let invalid = Problem.invalid("Check the quantities, units and scope of this calculation.")
            // Only portion stock may have been converted into a smaller
            // measure. No later multiplication uses the scaled-up amount.
            guard amounts.allSatisfy({ pair in
                let limit = self == .portions && pair.key == "stock" ? 1_000_000_000 : 1_000_000
                return (0...limit).contains(pair.value)
            }) else { throw invalid }
            func get(_ role:String) throws -> Int {
                guard let v = amounts[role] else { throw invalid }
                return v
            }
            func positive(_ role:String) throws -> Int {
                let v = try get(role)
                guard v > 0 else { throw invalid }
                return v
            }
            func answer(_ n:Int, _ d:Int = 1, _ work:String) throws -> Result {
                guard n >= 0, d > 0 else { throw invalid }
                let r = try InventoryMath.ratio(n,d,unit:unit)
                return Result(value:r.value,equation:"\(work) = \(r.answer) \(unit)",unit:unit,divisor:r.divisor)
            }
            func dollars(_ cents:Int, _ work:String) throws -> Result {
                try answer(cents,100,work + " cents")
            }
            switch self {
            case .spend, .value:
                let qty = try get("quantity"), price = try get("unitCost")
                return try dollars(qty * price,"\(qty) × \(price)")
            case .packSpend:
                let n = try get("containerCount"), size = try positive("packSize"), price = try get("unitCost")
                return try dollars(n*size*price,"\(n) × \(size) × \(price)")
            case .profit:
                let qty = try get("quantity"), price = try get("unitPrice"), cost = try get("unitCost")
                return try dollars(qty * (price - cost),"\(qty) × (\(price) − \(cost))")
            case .discount:
                let price = try get("unitPrice"), pct = try get("discount")
                guard pct <= 100, (price * pct) % 100 == 0 else { throw invalid }
                return try dollars(price * (100-pct) / 100,"\(price) × (100 − \(pct)) ÷ 100")
            case .weightedCost, .lotAverage, .fifo:
                let a = try positive("firstQuantity"), b = try positive("secondQuantity")
                let x = try get("firstCost"), y = try get("secondCost")
                if self == .fifo {
                    let sold = try get("sold")
                    guard sold <= a+b else { throw invalid }
                    let fromFirst = min(a,sold), fromSecond = sold-fromFirst
                    return try dollars(fromFirst*x + fromSecond*y,"\(fromFirst) × \(x) + \(fromSecond) × \(y)")
                }
                let cost = self == .lotAverage ? x+y : a*x+b*y
                return try answer(cost,100*(a+b),"\(cost) cents ÷ \(a+b) items ÷ 100")
            case .foodPercent, .fillPercent, .soldPercent, .unsoldPercent:
                let base = try positive("base"), part = try get("part")
                guard part <= base else { throw invalid }
                let numerator = self == .unsoldPercent ? base-part : part
                return try answer(numerator*100,base,"\(numerator) ÷ \(base) × 100")
            case .reorder:
                let demand = try get("demand"), lead = try positive("leadTime"), buffer = try get("buffer")
                return try answer(demand*lead + buffer,1,"\(demand) × \(lead) + \(buffer)")
            case .packs, .extraOpen:
                let n = try get("containerCount"), size = try positive("packSize")
                let r = try InventoryMath.calculate(.packed(containers:n,size:size,
                    loose:self == .packs ? get("loose") : 0,
                    openedRemainder:self == .extraOpen ? get("openRemainder") : 0))
                return .init(value:r.value,equation:r.equation + " " + unit,unit:unit)
            case .consumed:
                let n = try get("containerCount"), size = try positive("capacity")
                let orders = try get("quantity"), usage = try positive("portion")
                return try answer(n*size-orders*usage,1000,"(\(n) × \(size) − \(orders) × \(usage)) ÷ 1000")
            case .grossWeight, .netStock, .openWeight, .pours:
                let n = try get("containerCount"), size = try positive("capacity")
                let extra:Int
                if self == .grossWeight { extra = try get("tare") }
                else if self == .netStock { extra = -(try get("sold")) }
                else {
                    if let open = amounts["openCount"], open != 1 { throw invalid }
                    extra = try get("remainder")
                    guard extra < size else { throw invalid }
                }
                let total = n*size + extra
                if self == .pours {
                    let pour = try positive("portion")
                    return try answer(total/pour,1,"floor(\(total) ÷ \(pour)) in common units")
                }
                return try answer(total,1000,"(\(n) × \(size) + (\(extra))) ÷ 1000")
            case .portions, .kits:
                let stock = try get("stock"), size = try positive("portion")
                return try answer(stock/size,1,"floor(\(stock) ÷ \(size)) in common units")
            case .nested:
                let n = try get("containerCount"), per = try positive("innerCount"), size = try positive("packSize")
                return try answer(n*per*size,1,"\(n) × \(per) × \(size)")
            case .order:
                let count = try get("quantity"), per = try positive("usage"), size = try positive("packSize")
                let r = try InventoryMath.calculate(.orderPacks(needed:count*per,size:size))
                return .init(value:r.value,equation:r.equation + " " + unit,unit:unit)
            case .afterReturns:
                let n = try get("opening"), sold = try get("sold"), returned = try get("restocked")
                guard returned <= sold, sold <= n else { throw invalid }
                return try answer(n-sold+returned,1,"\(n) − \(sold) + \(returned)")
            case .short, .forSale, .parOrder:
                let total = try get("total"), part = try get("part")
                return try answer(total-part,1,"\(total) − \(part)")
            }
        }
    }
}
