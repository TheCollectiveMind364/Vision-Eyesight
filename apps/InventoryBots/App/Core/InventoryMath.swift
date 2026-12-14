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

    enum Operation: Equatable {
        case packed(containers: Int, size: Int, loose: Int, openedRemainder: Int = 0)
        case exclude(total: Int, excluded: Int)
        case shift(opening: Int, receipts: Int, sales: Int, losses: Int)
        case net(gross: Int, containers: Int, tare: Int)
        case display(shelf: Int, endcap: Int, included: Bool, back: Int)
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
