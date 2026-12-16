import Foundation

// Specific clarification text for questions Gate refuses. Diagnosis only changes
// the wording of a refusal: it can never produce or alter a number.
extension Gate {
    // Only diagnose a complete clause without a stated remainder. Never
    // infer whether the open container was included in the original count.
    static func openContainerQuestion(_ s: String) -> String? {
        if s.contains("open ") {
            if s.contains("loose"), s.range(of:#"\b(?:might include|might be included|may include|already counted)\b"#,options:.regularExpression) != nil {
                return "Does the loose count include the contents of the open container? Count each item once."
            }
            if s.range(of:#"\bopen one[.?]"#,options:.regularExpression) != nil {
                return "How many items remain in the open container? Are the other containers full?"
            }
            if s.range(of:#"\bone (?:of (?:the [a-z0-9]+|them) )?is open (?:and has|with) [0-9]+ (?:[a-z]+ )?left\."#,options:.regularExpression) != nil {
                return "How many containers are full, excluding the one already open?"
            }
            if s.range(of:#"how many [a-z]+ and [a-z]+\?"#,options:.regularExpression) != nil {
                return "Please confirm the items and pack sizes separately for each product."
            }
        }
        let pattern = #"(?:^|[.,;] | and | plus )(?:one|1|a|an|the) (?:(case|pack|box|carton|crate|bag) (?:is|was|has been) (?:open|opened|partly used|partially used|partly full|partially full)|(?:open|opened|partly used|partially used) (case|pack|box|carton|crate|bag))(?=[.,;] how many |[.?!]?$)"#
        guard let range = s.range(of:pattern, options:.regularExpression),
              let noun = s[range].split(separator:" ").first(where: {
                  ["case","pack","box","carton","crate","bag"].contains($0)
              }) else { return nil }
        return "How many individual items are left in the open \(noun)? Were they already counted elsewhere?"
    }

    // Used only after the evidence ledger has refused a calculation.
    static func duplicateCountQuestion(_ s: String) -> String? {
        guard s.range(of: #"\b(?:(?:counted|scanned|recorded|tallied) (?:it |them |the same (?:items|shelf) )?twice|same (?:shelf|items) twice|duplicate (?:scan|count))\b"#, options:.regularExpression) != nil else { return nil }
        return "What was the count with each item counted once, excluding duplicate scans?"
    }

    // A leftover clause is never permission to recompute the plan.
    static func residualQuestion(_ s: String) -> String? {
        if let duplicate = duplicateCountQuestion(s) { return duplicate }
        func has(_ pattern: String) -> Bool {
            s.range(of:pattern, options:.regularExpression) != nil
        }
        if has(#"\b(?:allocation|reservation)s? (?:was |were |is |are )?(?:cancelled|canceled|voided)\b"#) {
            return "How many units are still allocated after cancellation, and how many of those are blocked?"
        }
        if has(#"\b(?:returned by customers|customer returns?|customers? returned)\b"#) {
            return "How many returned units went back into usable stock, and were they already included in the count?"
        }
        if has(#"\b(?:cases|boxes|cartons|packs) of \d+\b"#),
           has(#"\b(?:case|box|carton|pack) (?:actually |really |now )?(?:holds|contains|fits) \d+\b"#) {
            return "Which pack size applies to the containers you counted?"
        }
        if has(#"\b(?:cases|boxes|cartons|packs) of \d+\b"#),
           has(#"\b(?:case|box|carton|pack) (?:is |was )?open(?:ed)? with \d+(?: [a-z]+)? (?:left|remaining)\b"#) {
            return "Is the open container included in the container count? Are its contents already included in the loose count?"
        }
        return openContainerQuestion(s)
    }

    static let overlapQuestion = "How many units are both allocated and blocked? If none, confirm zero overlap."

    static func diagnose(_ s: String) -> String? {
        func first(_ pattern: String) -> [String]? {
            guard let re = try? NSRegularExpression(pattern: pattern),
                  let m = re.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) else { return nil }
            return (0..<m.numberOfRanges).map { m.range(at: $0).location == NSNotFound ? "" : (s as NSString).substring(with: m.range(at: $0)) }
        }
        if let m = first(#"^(?:we have|i have|the kitchen has) \d+ ml of [a-z]+\. (?:set aside \d+ ml|keep \d+ ml back) for (?:later|staff)\. how many (?:whole|full) (serving|portion|shot|pour)s can (?:we|i) (?:sell|serve)\?\z"#) {
            return "How many mL should go into each \(m[1])?"
        }
        if first(#"^(?:we|i) bought \d+ (?:boxes|cartons|cases|trays|packs) for \$\d+(?:\.\d{1,2})? total, including (?:a )?(?:delivery|shipping) charge\. what's that per [a-z]+ before (?:delivery|shipping) in cents\?\z"#) != nil {
            return "How much of the invoice was the delivery charge?"
        }
        if first(#"^\d+ of the \d+ [a-z]+ (?:here |on hand )?belong to a supplier\. some others belong to a customer\. how many (?:[a-z]+ )?are ours\?\z"#) != nil {
            return "How many belong to the customer, and do we own all remaining items?"
        }
        if s.contains("some were sold"), let m = first(#"^(?:our|the) (?:pastry |bakery |bread )?(?:rack|stand|display|shelf|tray) (?:started|opened) with \d+ ([a-z]+)\. some were sold\. how many \1 (?:are left|remain)\?\z"#) {
            return "How many \(m[1]) were sold?"
        }
        if s.contains("received"), let m = first(#"^(?:we|i) received \d+ (?:sealed |full )?(?:packs|cases|boxes|cartons) of \d+ ([a-z]+) each\. how many \1 are on hand(?: now)?\?\z"#) {
            return "How many \(m[1]) were on hand before the delivery, and what else came in or went out?"
        }
        if let m = first(#"^how many (?:full|whole) (serving|portion|shot|pour)s are left in (?:this|the) \d+(?:\.\d+)? (?:l|ml) (?:pitcher|bottle|jug) of [a-z]+\?\z"#) {
            return "How many mL are left in the container, and how many mL per \(m[1])?"
        }
        if first(#"^(?:we have|we've got|there are) \d+ units, [1-9]\d* held for inspection and [1-9]\d* committed to orders\. how many units are free to ship\?\z"#) != nil {
            return "How many units are both held for inspection and committed to orders? Confirm zero if none."
        }
        // Refusal text only. Match the whole request so an additional fact,
        // location, correction or exception cannot be mistaken for an omission.
        if s.contains(" ml "), let m = first(#"^how many (?:whole|full|complete) (shot|serving|portion|pour)s can (?:we|i) (?:get|make) from \d+ ml of (?:juice|coffee|oil|water|milk|syrup|broth|wine|sauce|stock)\?\z"#) {
            return "How many mL go into each \(m[1])?"
        }
        if s.contains("including"), let m = first(#"^the (?:bag|box|crate|basket) of (onions|pears|apples|potatoes|carrots) weighs \d+ g including the (mesh|packaging|liner)\. how much do (?:just )?the \1 weigh in grams\?\z"#) {
            return "How much does the \(m[2]) weigh in grams without the \(m[1])?"
        }
        if s.contains("same"), let m = first(#"^(?:i|we) counted (\d+) (?:packs|boxes|cases|trays) of (\d+) (pens|books|jars|cans|bars|bottles|units|batteries|labels|pencils) and (\d+) loose \3\. (?:my|our) count for those same \3 was (\d+)\. how many \3 are there\?\z"#),
           let packs = Int(m[1]), let size = Int(m[2]), let loose = Int(m[4]), let stated = Int(m[5]),
           stated <= 1_000_000,
           let total = try? InventoryMath.calculate(.packed(containers:packs,size:size,loose:loose)),
           total.value != stated {
            return "The packs and loose \(m[3]) disagree with the stated count. Can you recount the same items?"
        }
        if s.contains("slip") || s.contains("invoice") || s.contains("manifest"),
           let m = first(#"^(?:the |our )?(?:receiving slip|packing slip|invoice|manifest) (?:says|lists|shows) (\d+) ([a-z]+)\. (?:we|i) counted (\d+) (?:bags|cases|boxes|trays|cartons|packs) (?:of|with) (\d+) \2(?: each)? and no loose (items|units|fruit|\2)(?: in (?:that same|the) (?:delivery|shipment))?\. (?:which count should (?:i|we) (?:enter|use|record)|which count is right|what should (?:i|we) record)\?\z"#),
           InventorySolver.countedProducts.split(separator:"|").contains(Substring(m[2])),
           m[5] != "fruit" || InventorySolver.produceNames.split(separator:"|").contains(Substring(m[2])),
           let listed = Int(m[1]), let groups = Int(m[3]), let size = Int(m[4]),
           listed <= 1_000_000,
           let physical = try? InventoryMath.calculate(.packed(containers:groups,size:size,loose:0)),
           physical.value != listed {
            return "The paperwork lists \(listed) \(m[2]), but the package count gives \(physical.value). Can you recount the delivery and confirm which total is correct?"
        }
        if s.contains("consignment"),
           first(#"^(?:there are |we have )?(?:\d+|[a-z]+) [a-z]+(?: (?:are |sit )?(?:on|in) the (?:counter|shelf|display|cooler|store))?\. some (?:are on consignment|are consigned)\. how many (?:of (?:them|the [a-z]+) |[a-z]+ )?(?:are ours|do we own)\?\z"#) != nil {
            return "How many items are on consignment, and does the remaining stock belong to us?"
        }
        if s.contains("on display"),
           first(#"\b(?:missing from|short (?:at|in)) (?:the |our )?(?:store|shop)\?\z"#) != nil,
           first(#"\b(?:complete|entire|whole|back stock|stockroom|back room|all locations|including|elsewhere|only|full count|total physical)\b"#) == nil {
            return "What is the full physical count for the store, including back stock and all other displays?"
        }
        if s.contains("held for inspection"),
           first(#"^(?:we have |there are )?\d+ units (?:on hand|in stock), [1-9]\d* (?:units )?allocated(?:,| and) [1-9]\d* (?:units )?held for inspection\. how many (?:units )?are (?:free|available|ready) to pick\?\z"#) != nil {
            return "How many units are both allocated and held for inspection? If the groups are separate, confirm zero overlap."
        }
        if s.contains("servings") || s.contains("portions") || s.contains("pours"),
           let m = first(#"^(?:we have|i have|there are) \d+ (?:sealed |full |unopened )?(tubs|jugs|bottles|cans|cartons|containers)(?: of [a-z]+)?\. how many \d+(?:\.\d+)? (ml|fl oz|liters?) (?:servings|portions|pours) (?:can (?:we|i) (?:pour|make|get)(?: from (?:them|these))?|is that)\?\z"#) {
            return "What is the usable volume in each \(m[1].dropLast()), or the total usable volume across all of them?"
        }
        if s.contains("pallet"),
           let m = first(#"^(?:(?:i|we) counted |we have |there are )?\d+ pallets? (?:with|of|holding) \d+ (cartons|cases|boxes|packs|crates) (?:each|per pallet)\. how many (?:individual |single )?([a-z]+) (?:is that|are there|do we have|in total)\?\z"#),
           InventorySolver.countedProducts.split(separator:"|").contains(Substring(m[2])) {
            let container = m[1] == "boxes" ? "box" : String(m[1].dropLast())
            return "How many \(m[2]) are in each \(container)?"
        }
        if first(#"\b(?:one|a single) (?:rack|shelf|display)\b"#) != nil,
           first(#"\bmissing from (?:the |our )?store\b"#) != nil {
            return "What is the complete store count, including other displays and back stock?"
        }
        if let duplicate = duplicateCountQuestion(s) { return duplicate }
        // Do not presume an overlap or discard a second item as irrelevant.
        if first(#"\bavailable to pick\?"#) != nil,
           first(#"\b[1-9]\d* allocated\b"#) != nil,
           first(#"\b[1-9]\d* blocked\b"#) != nil,
           first(#"\boverlap\b"#) == nil ||
           first(#"\boverlap(?: is)? (?:unknown|unclear|missing)\b"#) != nil {
            return overlapQuestion
        }
        if let m = first(#"^(?:(?:we|i) (?:had|started with|opened with)|opening stock) \d+ ([a-z]{2,32})(?:,? and|,) (?:we )?(sold|used|discarded|shipped) \d+ ([a-z]{2,32})\. how many ([a-z]{2,32})(?: are)? (?:left|remaining)\?$"#),
           m[1] == m[4], m[1] != m[3] {
            return "You started with \(m[1]) but \(m[2]) \(m[3]). How many \(m[1]) were \(m[2])?"
        }
        // Reconcile an explicit claim with a breakdown of that same item.
        // These branches only ask a question. They never establish stock.
        if let g = first(#"^(?:(?:we|i) (?:have|counted|found) |there are )?(\d+) (?:full |sealed )?(?:cases|boxes|cartons|packs|crates|trays) (?:of|with) (\d+) ([a-z]+)(?: each)?(?:,? (?:and|plus) (\d+) (?:loose \3|singles))?[.,;] (?:but |so )?(?:(?:the |our )?(?:sheet|system|label|count|total|ticket|report|screen) (?:says|shows|lists|reads|is)|that's|that is|i get|we got|i counted|we counted) (\d+) \3(?: total| altogether| in all)?(?=[.?!](?: |$)|$)"#),
           InventorySolver.Activity.words.contains(g[3]),
           !s.contains(" with ") || s.contains(" each"),
           let count = Int(g[1]), let size = Int(g[2]), let loose = Int(g[4].isEmpty ? "0" : g[4]),
           let stated = Int(g[5]), stated <= 1_000_000,
           let actual = try? InventoryMath.calculate(.packed(containers:count,size:size,loose:loose)),
           stated != actual.value {
            return "The package count gives \(actual.value) \(g[3]) and the stated count is \(stated). Which total should we use?"
        }
        // Two claims about the same named count, in either order. Avoid
        // picking out a substring of a price, fractional count or transaction.
        let source = #"(?:the |our )?(?:register|inventory system|system|app|log|report|screen|sheet|list|scanner|record)"#
        let recorded = source + #" (?:has|lists|reads|says|shows|reports|recorded)"#
        let counted = #"(?:we |i )?(?:counted|found|recorded|logged|recounted)"#
        let link = #"[.,;] (?:but |yet |while |and )?"#
        let same = #" ([0-9]+) ([a-z]+)"#
        let end = #" ([0-9]+)(?: \2)?(?=[.?!;](?: |$)|$)"#
        if let g = first("^" + recorded + same + link + counted + end)
            ?? first("^" + counted + same + link + recorded + end),
           InventorySolver.Activity.words.contains(g[2]),
           let a = Int(g[1]), let b = Int(g[3]), a != b,
           a <= 1_000_000, b <= 1_000_000 {
            return "The counts disagree. Is it \(a) or \(b) \(g[2])? Please verify with a recount."
        }
        // A stated count before its supporting breakdown is just as important.
        let groups = #" ([0-9]+) (?:sealed |full )?(?:crates|cartons|packs|trays|cases|boxes) of ([0-9]+) \2(?: each)?(?: (?:and|plus) ([0-9]+) loose(?: \2)?)?(?=[.?!;](?: |$)|$)"#
        if let g = first("^" + recorded + same + link + counted + groups),
           InventorySolver.Activity.words.contains(g[2]),
           let stated = Int(g[1]), stated <= 1_000_000, let quantity = Int(g[3]), let size = Int(g[4]),
           let loose = Int(g[5].isEmpty ? "0" : g[5]),
           let result = try? InventoryMath.calculate(.packed(containers:quantity,size:size,loose:loose)),
           result.value != stated {
            return "The recorded total is \(stated) \(g[2]). The package breakdown gives \(result.value). Which total is correct?"
        }
        // 1. A stated total that contradicts its own breakdown: "5 boxes of 88, so 400 total".
        if let g = first(#"(\d+) ([a-z]+) of (\d+)(?: [a-z]+)?,? (?:so |which is |which comes to |that's |that is |for )?(\d+)(?: [a-z]+)? total"#)
            ?? first(#"(\d+) ([a-z]+) of (\d+)(?: [a-z]+)?, so (\d+)(?=[.!?;]|$)"#),
           let a = Int(g[1]), let b = Int(g[3]), let c = Int(g[4]), a <= 1_000_000, b <= 1_000_000, a * b != c {
            return "Conflicting counts: \(a) \(g[2]) of \(b) is \(a * b), but the question says \(c). Which is right?"
        }
        // A count noun can end a restatement without the word "total".
        // Never compare unlike units, decimal fragments or a later movement.
        if let g = first(#"(?<![\d.,-])(\d+) (boxes|cases|trays|bundles|crates|sleeves|packs|cartons|pallets|bags) (?:of|with) (\d+)(?: ([a-z]+))?(?: each)?[,;.]? (?:so|that is|that's|which makes|which comes to) (\d+) ([a-z]+)(?=[.?!;]|$)"#),
           (g[4].isEmpty || g[4] == g[6]), g[2] != g[6],
           !["left","sold","missing","damaged","more","remaining","available","removed","shipped","short","extra"].contains(g[6]),
           let n = Int(g[1]), let size = Int(g[3]), let stated = Int(g[5]),
           n <= 1_000_000, size <= 1_000_000, n * size != stated {
            return "Conflicting counts: \(n) \(g[2]) of \(size) give \(n * size) \(g[6]), but the stated count is \(stated). Which is right?"
        }
        if let question = openContainerQuestion(s) { return question }
        // Ask for demand only when the request explicitly calls for a forecast.
        if first(#"\b(?:forecast|projected demand|expected sales|anticipated usage|expected demand)\b"#) != nil,
           first(#"\b(?:order|reorder|restock|need|buy|prepare|stock up|bring in)\b"#) != nil,
           first(#"\b(?:forecast|projected demand|expected sales|anticipated usage|expected demand)(?: is| of|:| for)? \d+|\b\d+(?: [a-z]+)? (?:forecast|expected|projected)\b"#) == nil {
            return "What demand do you forecast for the period you want to cover?"
        }
        // A vague event needs an amount, not the following connector as a noun.
        if let m = first(#"\b(sold|received|used|served|shipped|discarded|tossed|donated) (?:some|several|a few|a bunch)(?:\b|$)"#) {
            return "How many were \(m[1])?"
        }
        if first(#"\b(?:allocated|reserved|set aside|on hold)\b.*\b(?:allocated|reserved|set aside|on hold)\b"#) != nil,
           first(#"\b(?:available|can (?:we|i) (?:sell|pick))\b"#) != nil {
            return "How many items are included in both holds? Confirm the total held without counting any twice."
        }
        // 2. A vague amount where a count is needed.
        if let g = first(#"\b(?:a couple of|a few|several|some|a bunch of|a stack of|lots of|a handful of)\s+(?!(?:were|was|are|is|removed|pulled|taken)\b)([a-z]+)"#) {
            guard InventorySolver.Activity.words.contains(g[1]) else {
                return "What is the exact quantity for the unspecified group?"
            }
            return "Confirm exactly how many \(g[1]) there are."
        }
        // Capacity evidence must refer to the container in question.
        let amount = #"(?:\d+(?:\.\d+)?|(?:a |one )?dozen|zero|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|thirteen|fourteen|fifteen|sixteen|seventeen|eighteen|nineteen|twenty|thirty|forty|fifty|sixty|seventy|eighty|ninety|hundred)\b"#
        func hasCapacity(_ noun: String, _ plural: String) -> Bool {
            let container = "(?:\(noun)|\(plural))"
            return first("\\b\(container) (?:of|with|holds?|contains?|has|have|holding|containing) \(amount)") != nil ||
                first("\\b\(amount)(?:[ -][a-z]+){0,3} (?:per|to a|in a|in each) \(noun)\\b") != nil ||
                first("\\b\(plural)[,:]? \(amount)(?: [a-z]+)? each\\b") != nil ||
                first("\\b\(plural)(?: of [a-z]+)?[,:;.]? (?:at |weighing |weigh |holding |containing )?\(amount) (?:lbs?|pounds?|kg|kilograms?|g|grams?|ounces?|oz|ml|liters?) (?:each|apiece)\\b") != nil
        }
        if let g = first(#"\b(?:a|the) full ([a-z]+(?: (?:pan|tray|bin|rack|drawer|cart))?)\b"#),
           !hasCapacity(g[1],g[1]+"s") {
            return "Confirm how many a full \(g[1]) holds."
        }
        if let g = first(#"(\d+) (flats|bundles|sleeves|crates|cases|packs|boxes|trays|rolls|pallets|layers|rows|batches|bags)\b"#),
           let t = first(#"\bhow many ([a-z]+)"#) {
            let noun = String(g[2].dropLast(["boxes","batches"].contains(g[2]) ? 2 : 1))
            if first("\\b(?:pulled|removed|taken) from each \(noun)\\b") != nil &&
                first("\\b\(amount)(?: [a-z]+)? (?:were )?(?:pulled|removed|taken) from each \(noun)\\b") == nil {
                return "Confirm how many were removed from each \(noun)."
            }
            // A rate may be in another sentence or separated from its noun by
            // a product description. Never ask for a weight already present.
            // Unknown attachment can only support a question, never a number.
            let measures = Set(["lb","lbs","pounds","kilograms","kg","grams","g","ounces","oz","ml","liters"])
            if measures.contains(t[1]),
               first(#"\b[0-9]+(?:\.[0-9]+)?[ -]?(?:lbs?|pounds?|kg|kilograms?|g|grams?|ounces?|oz|ml|liters?)\b"#) != nil {
                if first(#"\b(?:lost|missing|damaged|spoiled|discarded|wasted|threw out)\b"#) != nil {
                    return "How many \(g[2]) were affected? Include any partial losses separately."
                }
                if first(#"\b(?:each|apiece|per)\b"#) != nil {
                    return "Which \(g[2]) does the stated rate cover? Confirm how many to include and any partial amounts."
                }
                return "Does the stated measurement apply to one \(noun) or the entire group?"
            }
            if t[1] != noun && t[1] != g[2] && !hasCapacity(noun,g[2]) {
                let filler = ["of","do","did","does","are","is","were","have","should","can","will","would","more","in","on","the","to","per","for"]
                let item = filler.contains(t[1]) ? "individual items" : t[1]
                return "Confirm how many \(item) are in each \(noun)."
            }
        }
        // 5. A time or rate target with no rate.
        if s.range(of: #"\bhow many (?:hours|minutes|days)\b|\bdays of supply\b"#, options: .regularExpression) != nil,
           s.range(of: #"\bper (?:hour|minute|day)\b|\ban (?:hour|day)\b"#, options: .regularExpression) == nil {
            return "Confirm the rate per hour or per day (for example, daily usage or picks per hour)."
        }
        // 6. A refill or order amount with no current quantity.
        if s.range(of: #"\b(?:bring down|order|reorder|fill it|top up|restock)\b"#, options: .regularExpression) != nil,
           s.range(of: #"\b(?:now|currently|right now|on hand|in it|left)\b"#, options: .regularExpression) == nil {
            return "Confirm how many are there right now."
        }
        return nil
    }
}
