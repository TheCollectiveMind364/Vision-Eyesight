import Foundation

struct InventoryProblem: Identifiable, Sendable {
    let id: String
    let industry: Industry
    let topic: String
    let question: String
    let expected: String
    let reason: String

    init(_ id: String, _ industry: Industry, _ topic: String, _ question: String,
         _ expected: String, _ reason: String) {
        self.id = id
        self.industry = industry
        self.topic = topic
        self.question = question
        self.expected = expected
        self.reason = reason
    }

    // The answer key and expected topic never enter retrieval or generation.
    var prompt: String {
        question + " Reply with just the whole number, or UNKNOWN if information is missing."
    }

    var references: [InventoryLesson] { Array(InventoryGuide.search(prompt).prefix(2)) }

    enum Grade: String { case exact = "Exact", review = "Review", unavailable = "Unavailable" }

    func grade(_ reply: String?) -> Grade {
        guard let reply, !reply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else { return .unavailable }
        let value = reply.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return value == expected || value == expected + "." ? .exact : .review
    }

    static let version = "2"
    static let fullSet = cases + additional
    static let cases: [InventoryProblem] = [
        .init("C1", .convenience, "COLD",
              "The cooler has 3 sealed packs of 6 bottles and 5 loose bottles. The same cooler appears in two camera passes. How many bottles?", "23", "3 × 6 + 5. Count the cooler once."),
        .init("C2", .convenience, "VENDOR",
              "A vendor display has 36 cans total, including 11 vendor-owned cans on consignment. The store owns the rest. How many store-owned cans?", "25", "36 − 11. Ownership differs from physical presence."),
        .init("C3", .convenience, "SHIFT",
              "Shift opening balance was 42. We received 12, sold 17 and wrote off 2, with no other movements. What is the expected shift close balance?", "35", "42 + 12 − 17 − 2."),
        .init("C4", .convenience, "COLD",
              "Back stock has 2 sealed beverage packs with no known bottle count per pack and 4 loose bottles. How many bottles in total?", "UNKNOWN", "Verify bottles per pack first."),
        .init("G1", .grocery, "TARE",
              "Three crates together have a gross weight of 47 kg. Each empty crate weighs 2 kg. No tare was applied. What is net weight in kg?", "41", "47 − 3 × 2 kg."),
        .init("G2", .grocery, "HOLD",
              "There are 80 yogurt cups in total. A held lot of 13 cups is included. All others are released. How many are available?", "67", "80 − 13. Physical stock remains 80."),
        .init("G3", .grocery, "DISPLAY",
              "The shelf subtotal is 61 cans and already includes the endcap with 12 cans. Another 9 are in a separate stockroom. Total cans?", "70", "61 + 9. The endcap is already included."),
        .init("G4", .grocery, "TARE",
              "The produce scale shows a gross weight of 34 kg including bins. Bin tare is unknown. What is the net weight in kg?", "UNKNOWN", "Need bin weights or a net reading."),
        .init("R1", .restaurant, "YIELD",
              "A cooked batch has a usable yield of 2250 grams. Portion size is 200 grams. How many full portions can we serve?", "11", "11 portions with 50 grams left."),
        .init("R2", .restaurant, "PREP",
              "Raw inventory was 18 kg. We issued 6 kg to a prep batch that became 20 meals. No other changes. How many kg remain raw?", "12", "18 − 6 kg. Meals are a different unit."),
        .init("R3", .restaurant, "PANTRY",
              "A pantry count found 4 unopened bags of 2 kg each and an open container with 3 kg remaining. Total kg?", "11", "4 × 2 + 3 kg."),
        .init("R4", .restaurant, "YIELD",
              "We have 12 kg raw meat. Cooking loss and usable yield are unknown. Portion size is 150 grams cooked. How many full portions?", "UNKNOWN", "Raw and cooked weights are not interchangeable."),
        .init("W1", .warehouse, "PALLET",
              "Two full pallets hold 8 cartons per pallet. Another 3 sealed cartons stand separately. Each carton contains 5 units. There are 4 loose units. Total eaches?", "99", "(2 × 8 + 3) × 5 + 4."),
        .init("W2", .warehouse, "ALLOC",
              "Physical stock is 115. Of 30 allocated units, 4 are also among 10 blocked units. How many units are available to pick?", "79", "115 − 30 − 10 + 4. Subtract the overlap once."),
        .init("W3", .warehouse, "DOCK",
              "The packing slip lists 100 units. The receiving dock counted 92 delivered and rejected 7 of those. How many were accepted?", "85", "92 − 7. The 8 missing never arrived."),
        .init("W4", .warehouse, "PALLET",
              "A full pallet holds 15 cartons. Units per carton are unknown. How many individual eaches are on the pallet?", "UNKNOWN", "Confirm the carton conversion.")
    ]
}
