import Testing
@testable import BotCore

struct QuantityRoleTests {
    @Test func quantityRoles() {
        let fixtures = [
            ("Cedar tea 330 ml cans: 5 rows, 9 deep plus a sealed case of 16. Total cans?", "61", "cans"),
            ("8 rows of stock, 13 cartons per row. Total cartons?", "104", "cartons"),
            ("How many 125 ml servings can we get from 2.5 liters?", "20", "servings"),
            ("From 9 lb of rice, how many whole 5 oz bags can we fill?", "28", "bags"),
            ("We have 3.6 kg, 150 g per portion. How many portions?", "24", "portions"),
            ("With 2 US quarts, how many full 1.5 fl oz pours?", "42", "pours"),
            ("Received 17 bags weighing 2.25 kg each. Combined weight?", "38.25", "kg"),
            ("5 cartons, 8 dozen per carton. Issued 13 dozen. Eggs remaining?", "324", "eggs"),
            ("72 at opening, 28 sold, 9 donated and 2 dropped. Balance?", "33", "units"),
            ("Prepared 53, served 47 and discarded 6. How many remain?", "0", "units"),
            ("Stocked 160 jars. 28 sold. Percent sold?", "17.5", "%"),
            ("Audited 125 bins, 120 matched. Bin accuracy percentage?", "96", "%"),
            ("The sample rack belongs to the supplier. Our stock is 7 boxes of 11 plus 6 loose jars. Total jars?", "83", "jars")
        ]
        for (question, answer, unit) in fixtures {
            let d = InventorySolver.solve(question)
            #expect(d.response == answer && d.unit == unit, "\(question) \(String(describing: d))")
        }
    }

    @Test func missingInputs() {
        for (question, reason) in [
            ("We stacked 17 rows of cartons. Total cartons?", "cartons per row"),
            ("We stocked 71 jars. Percent sold?", "number sold"),
            ("From 18 lb of lentils, how many bags?", "weight or volume per pack"),
            ("We prepared 9 batches. Total servings?", "batch yield")
        ] {
            let d = InventorySolver.solve(question)
            #expect(d.response == "UNKNOWN" && d.explanation?.contains(reason) == true, "\(question) \(String(describing: d))")
        }
    }

    @Test func avoidUnsafeInferences() {
        for question in [
            "The other store has 8 rows, 6 deep. Total cans?",
            "17 rows of 8 jars per row. What percentage is damaged?",
            "The display belongs to the vendor. 14 cartons of 9 bars. Total bars?",
            "9 rows of jars, 8 deep, counted twice. Total jars?",
            "9 rows of jars, 8 deep. Correction pending. Total jars?",
            "9 rows of jars, 8 deep. The case of 16 is included. Total jars?",
            "3 cartons with 4 dozen per case. Issued 3 dozen. Eggs remaining?",
            "Prepared 20, served 7 and donated some. How many remain?",
            "Prepared 23, served 21 and dropped 4. How many remain?",
            "Stocked 35, sold 49. Percent sold?",
            "With 9 kg, how many full 17 ml portions?",
            "With 2 quarts, how many full 3 fl oz pours?",
            "Received 9 bags at 8 kg each. Total weight in g?",
            "The rack with 15 jars belongs to the vendor. Our stock is 7 cases of 9 jars. Total jars?",
            "6 cartons of 8 jars. Allocation cancelled. Total jars?"
        ] {
            let d = InventorySolver.solve(question)
            #expect(d.unit == nil && (d.response == "UNKNOWN" || d.response == nil), "\(question) \(String(describing: d))")
        }
    }
}
