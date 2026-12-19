import Foundation

extension InventoryMath {
    static func percentOf(_ n: Int, _ d: Int) throws -> Result {
        guard (0...1_000_000).contains(n), (1...1_000_000).contains(d) else { throw Problem.missing("positive denominator") }
        return try ratio(n * 100, d, unit:"%")
    }

    // Exact integer arithmetic. Inputs are nonnegative, <= 10^6 and factors
    // have at most six decimals. No binary floating point or implicit rounding.
    static func portions(_ stock: Int, _ size: Int, cue: String) throws -> Result {
        guard (0...1_000_000).contains(stock), (1...1_000_000).contains(size) else {
            throw Problem.invalid("Check stock and portion size.")
        }
        let whole = stock / size, rest = stock % size
        let n: Int
        switch cue {
        case "full","complete","whole": n = whole
        case "needed","round up","order enough": n = whole + (rest == 0 ? 0 : 1)
        case "nearest":
            guard rest * 2 != size else { throw Problem.missing("a tie-breaking rule") }
            n = whole + (rest * 2 > size ? 1 : 0)
        case "": return try ratio(stock, size, unit: "portions")
        default: throw Problem.missing("a rounding rule")
        }
        return Result(value:n, equation:"\(stock) ÷ \(size) (\(cue)) = \(n)", unit:"portions")
    }

    static func scaled(_ n: Int, factor: String?, reference: Int, unit: String) throws -> Result {
        let raw = factor ?? String(reference)
        let parts = raw.split(separator: ".", omittingEmptySubsequences: false)
        guard raw.range(of: #"^[0-9]{1,6}(?:\.[0-9]{1,6})?$"#, options:.regularExpression) != nil,
              let f = Int(parts.joined()), f > 0, (0...1_000_000).contains(n),
              (1...1_000_000).contains(reference) else { throw Problem.invalid("Check conversion factor.") }
        let scale = parts.count == 2 ? parts[1].reduce(1) { x,_ in x * 10 } : 1
        let note = factor == nil ? "standard" : "supplied factor"
        guard f == reference * scale else { throw Problem.invalid("Invalid exact factor.") }
        let result = try ratio(n * f, scale, unit:unit)
        return Result(value:result.value, equation:"\(n) × \(raw) (\(note)) = \(result.answer)",
                      unit:unit, divisor:result.divisor)
    }
}

extension Gate {
    // An accepted sentence must be entirely covered by a rule. Numeric labels
    // are one occurrence, even when their internal notation has several digits.
    static func index(_ s: String) throws -> [NSRange] {
        let pattern = #"#\d+ can\b|\b(?:\d+w-\d+|\d+% milk|(?:sku|bin) (?=[a-z0-9-]*[0-9])[a-z0-9-]+|q[1-4]|\d+ oz bottle|(?:one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve)(?= (?:(?:flats|trays|crates) of |full \d+ ml bottles|full (?:bottles?|packs?) belongs? to ))|one(?= was a duplicate scan)|(?:one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve)(?= identical (?:trays|cases|boxes|cartons|jars|bottles|packs|units)\b)|a dozen|(?:two|three|four|five)(?= (?:full pallets|pallets|bins|crates|camera passes))|(?:a|another)(?= (?:sealed |full )?(?:pack|case|carton)\b)|\d+(?:\.\d+)?)\b|\b\d+(?:\.\d+)?(?=ml\b)"#
        // Independently index whole words, including the longest dozen
        // phrase. The quantity still has to match an exact grammar capture.
        let written = #"\b(?:a half[- ]dozen|half a dozen|half-dozen|a dozen|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve)\b|"#
        let spellings = InventorySolver.shelfRelations(s) || InventorySolver.Activity.cue(s)
        let counted = InventorySolver.Activity.cue(s)
            ? "\\b(?:" + InventorySolver.Activity.numberPattern + ")\\b|" : ""
        // A measured open container is its own count in a mass or pour
        // request. Preserve the established implicit article in bottle-volume plans.
        let measuredOpen = s.contains("one open ") &&
            s.range(of:#"\b(?:lb|lbs|pounds?|kg|grams?|kilograms?|pours)\b"#,options:.regularExpression) != nil
        let inventoryPattern = (measuredOpen ? #"\bone(?= open [a-z]+ )|"# : "") +
            (spellings ? counted + written + pattern : pattern)
        let spans = try NSRegularExpression(pattern:inventoryPattern).matches(in:s, range:NSRange(s.startIndex...,in:s)).map(\.range)
        // In "N items a carton" the article marks a rate, not another container.
        // Keep articles on their own, after "plus", and before "full" or "sealed".
        let text = s as NSString
        return spans.filter { span in
            guard text.substring(with:span) == "a",
                  text.substring(from:NSMaxRange(span)).range(of:#"^ (?:case|pack|carton)\b"#,options:.regularExpression) != nil
            else { return true }
            if text.substring(to:span.location).range(of:#"\$[0-9]+(?:\.[0-9]{1,2})? $"#,options:.regularExpression) != nil { return false }
            return text.substring(to:span.location).range(of:#"\b\d+ (?:cans|jars|bars|units|bottles) $"#,options:.regularExpression) == nil
        }
    }

    static func additional(_ s: String, _ spans: [NSRange]) throws -> Plan? {
        let ns = s as NSString
        func match(_ pattern: String) throws -> NSTextCheckingResult? {
            try NSRegularExpression(pattern:"^" + pattern + "$").firstMatch(in:s, range:NSRange(location:0,length:ns.length))
        }
        func field(_ m: NSTextCheckingResult, _ i: Int) -> String {
            m.range(at:i).location == NSNotFound ? "" : ns.substring(with:m.range(at:i))
        }
        func bind(_ m: NSTextCheckingResult, _ groups: [Int], _ roles: [String]) throws -> [Fact] {
            guard groups.count == roles.count, groups.map({m.range(at:$0)}) == spans else {
                throw Failure("Unmatched quantity or label.")
            }
            return try roles.enumerated().map { i,role in
                let literal = field(m,groups[i])
                let implied = ["a","another"].contains(literal) || InventorySolver.shelfPhrases[literal] != nil
                let n: Int
                if role == "label" || role == "conversionFactor" { n = 0 }
                else if implied { n = InventorySolver.shelfPhrases[literal] ?? 1 }
                else if role == "duplicateScan", literal == "one" { n = 1 }
                else if ["grossKg","unitDollars","totalDollars"].contains(role) {
                    guard let scaled = InventorySolver.scaledAmount(literal,places:role == "grossKg" ? 3 : 2),
                          scaled <= 1_000_000 else { throw Failure("Check amount or precision.") }
                    n = scaled
                }
                else if (["containerCount","otherFull","purchased"].contains(role) ||
                         InventorySolver.shelfRelations(s) && ["packSize","fullCount","openCount","groupTotal","openRemainder","includedItems","loose"].contains(role)),
                        let value = InventorySolver.smallCounts[literal] { n = value }
                else if let value = Int(literal), value <= 1_000_000 { n = value }
                else { throw Failure("Verify quantity.") }
                return Fact(span:spans[i], value:n, implicit:implied, role:role, owner:"unknown",
                            status:"unknown", partOf:nil, correction:nil)
            }
        }
        func build(_ facts:[Fact], _ unit:String, _ scope:String = "physical",
                   _ calculate:@escaping () throws -> InventoryMath.Result) -> Plan {
            Plan(source:s,scope:scope,facts:facts,calculate:calculate,unit:unit)
        }
        if let request = try InventorySolver.lotRequest(s) {
            let roles: [String]
            var scope = "physical"
            switch request.kind {
            case .capacityFirst: roles = ["packSize","containerCount","loose"]
            case .breakdown: roles = ["containerCount","packSize","openCount","openRemainder","fullCount"]
            case .overlappingLoose: roles = ["containerCount","packSize","openRemainder","includedItems","loose"]
            case .partialGroup:
                roles = ["containerCount","packSize","openCount","groupTotal","openRemainder"] +
                    (request.groups.count == 6 ? ["fullCount"] : [])
            case .openExtra: roles = ["containerCount","packSize","openRemainder"]
            case .openIncluded: roles = ["containerCount","packSize","includedRemainder"]
            case .insideSealed: roles = ["containerCount","packSize","insidePack"]
            case .openEmpty: roles = ["emptyContainer","packSize"]
            case .restock: roles = ["opening","received"]
            case .ownedPacks: scope = "owned"; roles = ["containerCount","packSize","loose","otherFull"]
            case .soldFirst: roles = ["sold","opening"]
            case .ownership(let askSupplier,let statedSupplier):
                scope = askSupplier ? "supplier" : "owned"
                roles = ["physical",statedSupplier ? "otherShare" : "storeShare"]
            case .tareFirst: roles = ["tare","grossKg"]
            case .shareFirst: scope = "owned"; roles = ["otherShare","physical"]
            case .pricePerItem(let first):
                scope = "unitCost"
                roles = first ? ["totalDollars","purchased"] : ["purchased","totalDollars"]
            case .correctedScan:
                let f = try bind(request.match,request.groups,["opening","scanned","duplicateScan","sold"])
                return build(f,request.unit) {
                    do { return try request.calculate(f.map(\.value)) }
                    catch { throw Failure(InventorySolver.LotRequest.scanQuestion) }
                }
            case .kgNet: roles = ["grossKg","tare"]
            case .markdown: roles = ["opening","discounted","sold"]
            case .reservedPortions: roles = ["stockMeasure","held","portionMeasure"]
            case .batch: roles = ["opening","staffUse","sold","discarded"]
            case .sale: roles = ["opening","sold"]
            case .purchase: roles = ["containerCount","unitDollars"]
            case .owned:
                let f = try bind(request.match,request.groups,["physical","physical"])
                let other = Fact(span:f[1].span,value:f[1].value,implicit:false,role:"physical",
                                 owner:"other",status:"unknown",partOf:0,correction:nil)
                return build([f[0],other],request.unit,"owned") { try request.calculate(f.map(\.value)) }
            case .produce: roles = ["containerCount","packSize","loose"]
            case .combinedContents: roles = ["containerCount","physical","loose"]
            case .net: roles = ["gross","tare"]
            case .servings: roles = ["portionMeasure","stockMeasure"]
            case .stockFirst: roles = ["stockMeasure","portionMeasure"]
            case .ownedVolume:
                scope = "owned"
                roles = ["containerCount","stockMeasure","loose","otherFull"]
            case .delivery: roles = ["containerCount","packSize","issued"]
            case .unreserved: scope = "available"; roles = ["physical","available"]
            case .soldOut: roles = ["soldAll"]
            case .volume: roles = ["containerCount","stockMeasure","loose"]
            case .empty: roles = ["opening","outflow"]
            case .reserved: scope = "available"; roles = ["held"]
            }
            let facts = try bind(request.match,request.groups,roles)
            return build(facts,request.unit,scope) { try request.calculate(facts.map(\.value)) }
        }
        let product = "(" + InventorySolver.countedProducts + ")"
        if s.contains("loose"),
           let m = try match(#"(?:we've got|i've got|we have|i counted|there are) (\d+) (?:sealed|unopened|full) (?:cartons|trays|cases|boxes|packs) (?:with|of) (\d+) "# + product + #"(?: each)?(?: plus| and|\. (?:we|i) (?:found|also have|also counted)) (\d+) loose \3\. (?:how many \3 (?:altogether|in total|do we have)|what's (?:the|my) ([a-z]+) count)\?"#) {
            let item = field(m,3)
            guard field(m,5).isEmpty || field(m,5) == InventorySolver.singleItem(item) else {
                throw Failure("Which product should I count?")
            }
            let f = try bind(m,[1,2,4],["containerCount","packSize","loose"])
            return build(f,item) {
                try InventoryMath.calculate(.packed(containers:f[0].value,size:f[1].value,loose:f[2].value))
            }
        }
        if s.contains(". all "),
           let m = try match(#"(?:our|the) (?:rack|tray|shelf|stand|cooler|display) (?:opened|started) with (\d+) "# + product + #"\. all (\d+) (?:were removed|were sold|sold|went out)\. how many \2 (?:are left|remain)\?"#) {
            let f = try bind(m,[1,3],["opening","outflow"])
            guard f[0].value == f[1].value else { throw Failure("Reconcile the opening count and the stated full outflow.") }
            return build(f,field(m,2)) {
                try InventoryMath.calculate(.exclude(total:f[0].value,excluded:f[1].value))
            }
        }
        if s.hasPrefix("bin "),
           let m = try match(#"bin ([a-z]) (?:held|started with|had) (\d+) "# + product + #"\. (?:i|we) (?:transferred|moved) (\d+) to bin ([a-z]), then (?:brought back|returned|moved back) (\d+) of (?:them|those) to (?:bin )?\1\. how many \3 (?:remain in|are left in|are in) (?:bin )?\1(?: now)?\?"#) {
            let f = try bind(m,[2,4,6],["opening","transferredOut","returnedToSource"])
            guard field(m,1) != field(m,5) else { throw Failure("Confirm distinct source and destination bins.") }
            guard f[1].value <= f[0].value, f[2].value <= f[1].value else {
                throw Failure("Check the opening count, transfer and quantity returned from that transfer.")
            }
            return build(f,field(m,3),"sourceBalance") {
                try InventoryMath.calculate(.shift(opening:f[0].value,receipts:f[2].value,sales:f[1].value,losses:0))
            }
        }
        if s.contains("served"),
           let m = try match(#"(?:we|(?:the )?(?:bakery|deli|pastry station)) (?:began|opened|started) with (\d+) ("# + InventorySolver.serviceItems + #")\. we served (\d+)(?: and|, then) (?:tossed|discarded|scrapped|binned) (\d+)\. (?:how many \2 are left|what is left|what's left)\?"#) {
            let f = try bind(m,[1,3,4],["opening","served","discarded"])
            return build(f,field(m,2)) {
                try InventoryMath.calculate(.shift(opening:f[0].value,receipts:0,sales:f[1].value,losses:f[2].value))
            }
        }
        if s.contains("same empty"),
           let m = try match(#"(?:we|i) put (\d+) "# + product + #" out, then (?:added|brought) another (\d+) to the same empty (?:shelf|display|stand|rack)\. none sold\. how many \2 are there\?(?: (?:it was empty )?before the (first|second)(?: placement)?, (?:nothing|none) (?:was )?removed\.?)?"#) {
            let timing = field(m,4)
            let f = try bind(m,[1,3],[timing == "second" ? "priorPlacement" : "opening","received"])
            guard !timing.isEmpty else { throw Failure(InventorySolver.timingQuestion) }
            return build(f,field(m,2)) {
                try InventoryMath.calculate(.shift(opening:timing == "first" ? f[0].value : 0,
                                                   receipts:f[1].value,sales:0,losses:0))
            }
        }
        if s.contains("belong") || s.contains("owned by") {
            let place = #"(in|on) (?:the|this) (bin|stockroom|cooler|shelf|rack)"#
            let owner = #"(?:belong to|are owned by) (?:the|a) (vendor|supplier|customer)"#
            if let m = try match(#"there are (\d+) "# + product + " " + place + #"\. some "# + owner + #"\. how many \2 do we own\?"#) {
                _ = try bind(m,[1],["physical"])
                throw Failure("How many of the \(field(m,1)) \(field(m,2)) belong to the \(field(m,5)), and are the rest ours?")
            }
            if let m = try match(#"of (\d+) "# + product + " " + place + #", (\d+) "# + owner + #"( and the rest are ours)?\. how many \2 (are physically \3 (?:this|the) \4|do we own)\?"#) {
                guard (field(m,3) == "on") == ["shelf","rack"].contains(field(m,4)) else {
                    throw Failure("Confirm the location.")
                }
                let f = try bind(m,[1,5],["physical","physical"])
                let owned = field(m,8) == "do we own"
                guard f[1].value <= f[0].value else { throw Failure("The owner's share exceeds the total. Which count is correct?") }
                guard !owned || !field(m,7).isEmpty else { throw Failure("Does the entire remainder belong to us?") }
                let subset = Fact(span:f[1].span,value:f[1].value,implicit:false,role:"physical",
                                  owner:"other",status:"unknown",partOf:0,correction:nil)
                return build([f[0],subset],field(m,2),owned ? "owned" : "physical") {
                    try InventoryMath.calculate(.exclude(total:f[0].value,excluded:owned ? subset.value : 0))
                }
            }
        }
        if s.contains("cents") && s.contains("cost") {
            let priced = #"(\d+) "# + product + #" (?:costing|at a cost of) (\d+) cents (?:apiece|each)\. "#
            for (scope,role,pattern) in [
                ("inventoryCost","physical",#"we (?:stock|hold|have) "# + priced + #"what is the inventory cost in cents\?"#),
                ("wasteCost","discarded",#"we (?:tossed|discarded|scrapped) "# + priced + #"what was the waste cost in cents\?"#)
            ] {
                if let m = try match(pattern) {
                    let f = try bind(m,[1,3],[role,"unitCents"])
                    return build(f,"cents",scope) {
                        try InventoryMath.calculate(.totalCost(quantity:f[0].value,unitCents:f[1].value))
                    }
                }
            }
            if let m = try match(#"(?:i|we) paid (\d+) cents for (\d+) "# + product + #"\. what is the cost per ([a-z]+) in cents\?"#) {
                let f = try bind(m,[1,2],["totalCents","purchased"])
                guard InventorySolver.singleItem(field(m,3)) == field(m,4) else { throw Failure("Confirm the item purchased.") }
                guard f[1].value > 0 else { throw Failure("How many items were purchased?") }
                return build(f,"cents","unitCost") {
                    do { return try InventoryMath.calculate(.unitCost(totalCents:f[0].value,quantity:f[1].value)) }
                    catch InventoryMath.Problem.missing(_) { throw Failure("How should the fractional cent be rounded?") }
                }
            }
            if let m = try match(#"we (?:have|stock) (\d+) "# + product + #" with a selling price of (\d+) cents each\. what did these \2 cost us\?"#) {
                _ = try bind(m,[1,3],["physical","sellingPrice"])
                throw Failure("What did you pay per \(InventorySolver.singleItem(field(m,2))) in cents?")
            }
        }
        if s.contains("both"),
           let m = try match(#"(?:(?:our|the) )?(?:sales floor|front display|shelf|cooler) (?:has|holds|contains) (\d+) "# + product + #" and (?:(?:our|the) )?(?:stockroom|back room) (?:contains|holds|has) (\d+) (?:additional|more) \2\. how many \2 (?:in|across) both (?:locations|areas)\?"#) {
            let f = try bind(m,[1,3],["shelf","backStock"])
            return build(f,field(m,2)) {
                try InventoryMath.calculate(.display(shelf:f[0].value,endcap:0,included:false,back:f[1].value))
            }
        }
        if s.contains(" net "),
           let m = try match(#"(?:the|a) (bin|crate|basket|tray) of ("# + InventorySolver.produceNames + #") weighs (\d+) (kilograms|grams) including the \1\. (?:the empty \1 weighs (\d+) \4\. )?how many net \4 of \2\?"#) {
            guard m.range(at:5).location != NSNotFound else {
                _ = try bind(m,[3],["gross"])
                throw Failure("How much does the empty \(field(m,1)) weigh in \(field(m,4))?")
            }
            let f = try bind(m,[3,5],["gross","tare"])
            return build(f,field(m,4) == "grams" ? "g" : "kg") {
                try InventoryMath.calculate(.net(gross:f[0].value,containers:1,tare:f[1].value))
            }
        }
        if s.contains("expected"),
           let m = try match(#"(?:(?:our|the) )?(?:complete|full) count was (\d+) "# + product + #" against (\d+) expected\. how many \2 short are we\?"#) {
            let f = try bind(m,[1,3],["counted","expected"])
            return build(f,field(m,2),"shortage") {
                try InventoryMath.calculate(.exclude(total:f[1].value,excluded:f[0].value))
            }
        }
        if s.contains("served"),
           let m = try match(#"we (?:made|baked|prepared) (\d+) "# + product + #", served (\d+) and (?:tossed|discarded|scrapped) (the last )?(\d+)\. how many \2 (?:are left|remain)\?"#) {
            let f = try bind(m,[1,3,5],["opening","served","discarded"])
            let final = m.range(at:4).location != NSNotFound
            return build(f,field(m,2),"physical") {
                let r = try InventoryMath.calculate(.shift(opening:f[0].value,receipts:0,sales:f[1].value,losses:f[2].value))
                guard !final || r.value == 0 else { throw Failure("Reconcile the last items with the batch total.") }
                return r
            }
        }
        if s.contains("days") {
            if let m = try match(#"we (?:use|issue) (\d+) "# + product + #" (?:per day|daily) and have (\d+) free\. how many (?:complete|full) days will (?:that|those \2) cover\?"#) {
                let f = try bind(m,[1,3],["dailyUse","freeStock"])
                guard f[0].value > 0 else { throw Failure("Confirm a positive daily usage rate.") }
                return build(f,"days","fullDays") {
                    try InventoryMath.calculate(.portions(usable:f[1].value,size:f[0].value))
                }
            }
            if let m = try match(#"we have (\d+) "# + product + #" (?:ready to sell|available|free)\. how many days of supply is that\?"#) {
                _ = try bind(m,[1],["freeStock"])
                throw Failure("How many \(field(m,2)) are used or sold per day?")
            }
        }
        if s.contains("target"),
           let m = try match(#"(?:(?:the|our) )?target is (\d+) "# + product + #" and (\d+) are usable\. no commitments or receipts due\. how many \2 below target are we\?"#) {
            let f = try bind(m,[1,3],["target","usable"])
            return build(f,field(m,2),"shortfall") {
                try InventoryMath.calculate(.exclude(total:f[0].value,excluded:f[1].value))
            }
        }
        if s.contains("ships"),
           let m = try match(#"we need (\d+) more "# + product + #"\. (?:(?:our|the) )?supplier only ships (boxes|packs|cartons|cases|trays) of (\d+)\. how many whole \3 (?:should|must) we (?:order|buy)\?"#) {
            let f = try bind(m,[1,4],["netNeed","packSize"])
            guard f[1].value > 0 else { throw Failure("Confirm a positive supplier pack size.") }
            return build(f,field(m,3),"orderPacks") {
                try InventoryMath.calculate(.orderPacks(needed:f[0].value,size:f[1].value))
            }
        }
        if s.contains("accept") {
            if let m = try match(#"(?:the )?receiving dock counted (\d+) delivered, (\d+) rejected\. accepted units\?"#) {
                let f = try bind(m,[1,2],["delivered","rejected"])
                return build(f,"units","accepted") {
                    try InventoryMath.calculate(.exclude(total:f[0].value,excluded:f[1].value))
                }
            }
            let item = "(" + InventorySolver.countedProducts + ")"
            let target = #"\. how many \2 did we accept\?"#
            if let m = try match(#"of (?:the )?(\d+) "# + item + #" (?:delivered|unloaded),? we (?:rejected|refused) (\d+)"# + target) {
                let f = try bind(m,[1,3],["delivered","rejected"])
                return build(f,field(m,2),"accepted") {
                    try InventoryMath.calculate(.exclude(total:f[0].value,excluded:f[1].value))
                }
            }
            if let m = try match(#"all (\d+) "# + item + #" in (?:this|the|today's) delivery were rejected"# + target) {
                let f = try bind(m,[1],["rejected"])
                return build(f,field(m,2),"accepted") {
                    try InventoryMath.calculate(.exclude(total:f[0].value,excluded:f[0].value))
                }
            }
        }
        // Bind full bottles, capacity and the separately measured remainder.
        if s.contains("bottles"), s.contains("ml") {
            let start = #"(?:i have |we have )?(\d+) (?:sealed|full|unopened) "#
            let sizes = [#"(\d+) ?ml bottles"#, #"bottles (?:at |of )?(\d+) ?ml each"#]
            let extra = #"(?: (?:plus|and) (?:an|one) open bottle (?:containing|with) (\d+) ?ml(?: remaining| left)?)?"#
            let request = #"\. (?:total ml|how many milliliters|how many ml(?: in total)?)\?"#
            for size in sizes {
                if let m = try match(start + size + extra + request) {
                    let open = m.range(at:3).location != NSNotFound
                    let f = try bind(m,open ? [1,2,3] : [1,2],open ? ["containerCount","stockMeasure","loose"] : ["containerCount","stockMeasure"])
                    return build(f,"mL") {
                        try InventoryMath.calculate(.packed(containers:f[0].value,size:f[1].value,loose:0,openedRemainder:open ? f[2].value : 0))
                    }
                }
            }
            if s.range(of:#"\b(?:one|an) open bottle\. (?:total ml|how many ml(?: in total)?|how many milliliters)\?"#,options:.regularExpression) != nil {
                throw Failure("How many mL remain in the open bottle?")
            }
        }
        if let m = try match(#"(#\d+ can|\d+w-\d+|\d+% milk|(?:sku|bin) (?=[a-z0-9-]*[0-9])[a-z0-9-]+|q[1-4]|\d+ oz bottle): (\d+) units on hand\. total units\?"#) {
            let f = try bind(m,[1,2],["label","physical"])
            return build(f,"units") { try InventoryMath.calculate(.exclude(total:f[1].value, excluded:0)) }
        }
        if let m = try match(#"(\d+) (case|carton)s of (\d+|a dozen) units(?: plus (another) \2 of the same size)?\. total units\?"#) {
            let extra = m.range(at:4).location != NSNotFound
            let f = try bind(m,extra ? [1,3,4] : [1,3],extra ? ["containerCount","packSize","containerCount"] : ["containerCount","packSize"])
            return build(f,"units") {
                let n = try InventoryMath.calculate(.shift(opening:f[0].value,receipts:extra ? f[2].value : 0,sales:0,losses:0))
                return try InventoryMath.calculate(.packed(containers:n.value,size:f[1].value,loose:0))
            }
        }
        if let m = try match(#"(\d+) (g|ml|fl oz) stock, (\d+) \2 per portion\. how many (?:(full|complete|whole) )?portions(?: (needed|round up|order enough|nearest))?\?"#) {
            let f = try bind(m,[1,3],["stockMeasure","portionMeasure"])
            let cues = [field(m,4),field(m,5)].filter { !$0.isEmpty }
            guard cues.count <= 1 else { throw Failure("Conflicting rounding cues.") }
            return build(f,"portions") { try InventoryMath.portions(f[0].value, f[1].value, cue:cues.first ?? "") }
        }
        if let m = try NSRegularExpression(pattern:InventoryMath.conversionPattern).firstMatch(in:s,range:NSRange(location:0,length:ns.length)),
           let converted = try InventoryMath.conversionRequest(s) {
            let supplied = m.range(at:4).location != NSNotFound
            let f = try bind(m,supplied ? [1,4] : [1],supplied ? ["stockMeasure","conversionFactor"] : ["stockMeasure"])
            return build(f,converted.unit) { converted }
        }
        if let m = try match(#"(\d+) (liters|quarts) of (olive|corn|canola|sunflower) oil and (\d+) \2 of (olive|corn|canola|sunflower) oil\. total \2 of (?:all |both )?oils?\?"#) {
            let f = try bind(m,[1,4],["stockMeasure","stockMeasure"])
            guard field(m,3) != field(m,5) else { throw Failure("Confirm distinct quantities.") }
            return build(f,field(m,2)) { try InventoryMath.calculate(.shift(opening:f[0].value,receipts:f[1].value,sales:0,losses:0)) }
        }
        if let m = try match(#"(\d+) (cases|cartons) of (\d+) units, (\d+) loose units\. stated total (\d+) units\. total units\?"#) {
            let f = try bind(m,[1,3,4,5],["containerCount","packSize","loose","statedTotal"])
            return build(f,"units") {
                let r = try InventoryMath.calculate(.packed(containers:f[0].value,size:f[1].value,loose:f[2].value))
                guard r.value == f[3].value else { throw Failure("Stated total conflicts with the breakdown.") }
                return r
            }
        }
        // Scope comes from the target. Ownership, status and presence are
        // independent attributes. A subset is subtracted at most once.
        if let m = try match(#"physical stock (\d+) units, (\d+) (?:of those|of which) (are held|are damaged|are committed|belong to the vendor)\. how many units (are physically present|are available|are sellable|do we own)\?"#) {
            let cue = field(m,3)
            let vendor = cue == "belong to the vendor"
            let scope = ["are physically present":"physical","are available":"available",
                         "are sellable":"sellable","do we own":"owned"][field(m,4)]!
            guard scope == "physical" || (vendor && scope == "owned") ||
                  (!vendor && scope == "available") || (cue == "are damaged" && scope == "sellable") else {
                throw Failure("Confirm eligibility of this subset for the requested scope.")
            }
            var f = try bind(m,[1,2],["physical","physical"])
            guard f[1].value <= f[0].value else { throw Failure("Subset exceeds physical count.") }
            f[1] = Fact(span:f[1].span,value:f[1].value,implicit:false,role:"physical",
                        owner:vendor ? "other" : "unknown",status:vendor ? "unknown" : String(cue.dropFirst(4)),
                        partOf:0,correction:nil)
            let values = f
            return build(values,"units",scope) {
                try InventoryMath.calculate(.exclude(total:values[0].value,excluded:scope == "physical" ? 0 : values[1].value))
            }
        }
        if let m = try match(#"(\d+) units (received at|on hand at) ([a-z]+), (\d+) units (received at|on hand at) ([a-z]+)\. how many units (received at|on hand at) ([a-z]+)\?"#) {
            guard field(m,3) != field(m,6), field(m,2) == field(m,5), field(m,5) == field(m,7),
                  let selected = [field(m,3),field(m,6)].firstIndex(of:field(m,8)) else {
                throw Failure("Confirm the destination and receipt status.")
            }
            let received = field(m,7) == "received at"
            let role = received ? "received" : "physical"
            var f = try bind(m,[1,4],[role,role])
            f[0].location = field(m,3)
            f[1].location = field(m,6)
            let values = f
            return build(values,"units",received ? "receivedAt" : "atLocation") {
                try InventoryMath.calculate(.exclude(total:values[selected].value,excluded:0))
            }
        }
        // Only an explicit unique reference can cancel a movement without a number.
        if let m = try match(#"opening stock (\d+), received (\d+)\. (?:cancel|void) that receipt\. closing balance\?"#) {
            var f = try bind(m,[1,2],["opening","received"])
            f[1].event = "voidReceipt"
            let values = f
            return build(values,"units") { try InventoryMath.calculate(.exclude(total:values[0].value,excluded:0)) }
        }
        if let m = try match(#"(\d+) (kg|g|ml|liters) (?:of stock|available), (\d+) (g|ml) per (portion|serving)\. how many (full|complete|whole) (portions|servings)\?"#) {
            let f = try bind(m,[1,3],["stockMeasure","portionMeasure"])
            let from = field(m,2), to = field(m,4), unit = field(m,7), cue = field(m,6)
            guard field(m,5) + "s" == unit, (from == "kg" && to == "g") ||
                  (from == "liters" && to == "ml") || from == to else { throw Failure("Incompatible dimensions.") }
            return build(f,unit) {
                let converted = try InventoryMath.scaled(f[0].value,factor:nil,reference:from == to ? 1 : 1000,unit:to)
                return try InventoryMath.portions(converted.value,f[1].value,cue:cue)
            }
        }
        if let m = try match(#"(?:counted|found) (\d+) units, expected (\d+) units\. (?:what )?percent of expected\?"#) {
            let f = try bind(m,[1,2],["numerator","denominator"])
            return build(f,"%") { try InventoryMath.percentOf(f[0].value,f[1].value) }
        }
        return nil
    }
}

// Bind each value to an adjacent cue. Matches are always made against the
// original normalized source so removing one phrase cannot join two others.
extension Gate {
    private struct Bindings {
        let source: String
        let spans: [NSRange]
        var records: [Int: Fact] = [:]
        var covered = IndexSet()

        static func quantity(_ literal: String) -> Int? {
            Int(literal) ?? ["two":2,"three":3,"four":4,"five":5][literal]
        }

        func matches(_ pattern: String) throws -> [NSTextCheckingResult] {
            let re = try NSRegularExpression(pattern: #"(?<![\p{L}\d])(?:"# + pattern + #")(?![\p{L}\d])"#)
            return re.matches(in:source,range:NSRange(source.startIndex...,in:source))
        }

        mutating func take(_ expression: String, _ roles: String...) throws -> [Int]? {
            let found = try matches(expression)
            guard let m = found.first else { return nil }
            let range = m.range.location..<NSMaxRange(m.range)
            guard found.count == 1, !covered.intersects(integersIn:range),
                  m.numberOfRanges == roles.count + 1 else { throw Failure("Confirm repeated or overlapping evidence.") }
            covered.insert(integersIn:range)
            var values = [Int]()
            for (i, role) in roles.enumerated() {
                let span = m.range(at:i+1)
                guard let id = spans.firstIndex(of:span), records[id] == nil,
                      let n = Self.quantity((source as NSString).substring(with:span)), (0...1_000_000).contains(n) else {
                    throw Failure("Confirm the numeric value and unit for " + role + ".")
                }
                records[id] = Fact(span:span,value:n,implicit:false,role:role,
                    owner:role == "consigned" ? "other" : "unknown",
                    status:role == "held" ? "held" : "unknown",partOf:nil,correction:nil)
                values.append(n)
            }
            return values
        }

        mutating func value(_ pattern:String, _ role:String) throws -> Int? {
            try take(pattern,role)?.first
        }

        mutating func massInGrams(_ prefix:String, _ role:String) throws -> Int? {
            if let kg = try value(prefix + #"(\d+) (?:kg|kilograms?)"#,role) {
                return try InventoryMath.scaled(kg,factor:nil,reference:1000,unit:"g").value
            }
            return try value(prefix + #"(\d+) (?:g|grams?)"#,role)
        }

        func finish(_ op:InventoryMath.Operation, _ unit:String = "units", _ scope:String = "physical") throws -> Plan {
            let residual = NSMutableString(string:source)
            for r in covered.rangeView.reversed() {
                residual.replaceCharacters(in:NSRange(r),with:" ")
            }
            let extra = String(residual).replacingOccurrences(of:#"\b(?:and|plus|then|also|we|with)\b|[ .,;:]"#,
                                                              with:"",options:.regularExpression)
            guard extra.isEmpty, records.count == spans.count else {
                throw Failure(Gate.residualQuestion(source) ?? "Confirm the unbound quantity or scope in this count.")
            }
            return Plan(source:source,scope:scope,facts:spans.indices.compactMap { records[$0] },
                        calculate:{ try InventoryMath.calculate(op) },unit:unit)
        }
    }

    static func boundPlan(_ s:String) throws -> Plan? {
        guard s.range(of:#"[-+]\s*\d|[.,/]\d|\d[.,]\d"#,options:.regularExpression) == nil else { return nil }
        var b = try Bindings(source:s, spans:index(s))
        if let slots = try b.take(#"physical stock (?:is )?(\d+)\. of (\d+) allocated units, (\d+) are also among (\d+) blocked units\. (?:how many units are )?available to pick\?$"#,"physical","allocated","overlap","blocked") {
            return try b.finish(.available(physical:slots[0],allocated:slots[1],blocked:slots[3],overlap:slots[2]),"units","available")
        }
        if let counts = try b.take(#"receiving dock rejected (\d+) of (\d+) delivered\. accepted units\?$"#,"rejected","delivered") {
            return try b.finish(.exclude(total:counts[1],excluded:counts[0]),"units","accepted")
        }
        if try b.take(#"(?:how many |what is |what is the )?(?:units (?:are )?)?available to pick\?$"#) != nil,
           let stock = try b.value(#"physical stock(?: is)? (\d+)"#,"physical"),
           let reserved = try b.value(#"(\d+) allocated"#,"allocated"),
           let blocked = try b.value(#"(\d+) blocked"#,"blocked") {
            let shared = try b.value(#"overlap(?: is)? (\d+)"#,"overlap")
            let none = try b.take("no overlap") != nil
            guard !(none && shared != nil), none || shared != nil || min(reserved,blocked) == 0 else {
                if none && shared != nil { throw Failure("Please confirm a single overlap count for units that are both allocated and blocked.") }
                throw Failure(overlapQuestion)
            }
            return try b.finish(.available(physical:stock,allocated:reserved,blocked:blocked,overlap:shared ?? 0),"units","available")
        }
        if try b.take(#"(?:how many (?:units )?(?:were )?accepted|accepted units)\?$"#) != nil,
           let delivered = try b.value(#"(?:the )?receiving dock (?:counted )?(\d+) delivered"#,"delivered"),
           let rejected = try b.value(#"rejected (\d+)(?: of those)?"#,"rejected") {
            _ = try b.value(#"(?:the )?packing slip(?: lists)? (\d+)(?: units)?"#,"documentCount")
            return try b.finish(.exclude(total:delivered,excluded:rejected),"units","accepted")
        }
        if try b.take(#"(?:how many )?full portions(?: can we serve)?\?$"#) != nil {
            let grams = #"(\d+) (?:g|grams?)"#
            guard let usable = try b.massInGrams("(?:a cooked batch has a )?usable yield(?: of| is)? ","stockMeasure"),
                  let portion = try b.value(#"(?:a )?portion size(?: of| is)? "# + grams,"portionMeasure") else { return nil }
            return try b.finish(.portions(usable:usable,size:portion),"portions")
        }
        if try b.take(#"(?:total eaches|total units|how many units)\?$"#) != nil, s.contains("pallet"),
           let pallets = try b.value(#"(\d+|two|three|four|five) (?:full )?pallets?(?: hold)?"#,"pallets"),
           let cartons = try b.value(#"(\d+) cartons per pallet"#,"cartonsPerPallet") {
            let size = try b.value(#"each carton contains (\d+) units"#,"packSize") ??
                b.value(#"(\d+) units per carton"#,"packSize")
            guard let size else { throw Failure("Confirm units per carton.") }
            let noExtra = try b.take("no extras") != nil
            let extra = try b.value(#"(?:another )?(\d+) (?:extra|sealed) cartons?(?: stand separately)?"#,"extraCartons")
            let loose = try b.value(#"(?:there are )?(\d+) loose units?"#,"loose")
            guard noExtra ? (extra == nil && loose == nil) : (extra != nil && loose != nil) else {
                throw Failure("Confirm separate cartons and loose units.")
            }
            return try b.finish(.pallet(pallets:pallets,cartons:cartons,extra:extra ?? 0,size:size,loose:loose ?? 0))
        }
        if try b.take(#"(?:what is the )?(?:expected )?(?:closing balance|shift close(?: balance)?)\?$"#) != nil,
           let start = try b.value(#"(?:shift opening(?: balance)?|opening stock|opening balance)(?: was)? (\d+)"#,"opening") {
            let received = try b.value(#"received (\d+)"#,"received")
            let sold = try b.value(#"sold (\d+)"#,"sold")
            let loss = try b.value(#"(?:wrote off|discarded|scrapped) (\d+)"#,"discarded")
            let complete = try b.take(#"(?:with )?no other movements"#) != nil
            guard complete || (received != nil && sold != nil && loss != nil) else { return nil }
            return try b.finish(.shift(opening:start,receipts:received ?? 0,sales:sold ?? 0,losses:loss ?? 0))
        }
        if s.hasSuffix("remaining raw grams?"),
           let start = try b.massInGrams("raw inventory(?: was| of)? ","opening"),
           let used = try b.massInGrams("(?:issued|used) ","issued"),
           try b.take("(?:to prep[., ]+)?remaining raw grams\\?$") != nil {
            return try b.finish(.exclude(total:start,excluded:used),"g")
        }
        return try itemPlan(s) ?? stockPlan(s)
    }

    // Derive a single item noun from count phrases. Multiple concrete nouns
    // make the operation ambiguous, even when the arithmetic happens to work.
    private static func itemPlan(_ s:String) throws -> Plan? {
        var b = try Bindings(source:s,spans:index(s))
        let names = ["cans","bottles","bars","jars","eggs","items","units","cartons","cups","filters","gaskets"]
        let mentioned = try names.filter { try !b.matches($0).isEmpty }
        let named = mentioned.filter { !["items","units"].contains($0) }
        guard named.count <= 1 else { return nil }
        let noun = named.first ?? mentioned.first ?? "units"
        if s.contains("store-owned") || s.contains("store owned") {
            guard try b.take("(?:how many store[ -]owned \(noun)|store[ -]owned \(noun)|what is (?:our )?store[ -]owned(?: count)?|how many are ours)\\?$") != nil else { return nil }
            guard try !b.matches(#"including|among|of \d+"#).isEmpty,
                  try b.matches("plus|and").isEmpty else { return nil }
            _ = try b.take("store[ -]owned count needed")
            _ = try b.take("the store owns the rest")
            let total = try b.value("(?:of |(?:a )?shelf holds |(?:a )?vendor display has |among )?(\\d+) \(noun)(?: total)?","physical")
            let other = try b.value("(?:including |we have )?(\\d+) (?:are )?(?:vendor[ -]owned|consigned|on consignment)(?: \(noun))?(?: on consignment)?","consigned")
            guard let total, let other else { return nil }
            return try b.finish(.exclude(total:total,excluded:other),noun,"owned")
        }
        if s.contains("packs") || s.contains("cases") {
            guard try b.take("(?:total(?: \(noun))?|how many \(noun)(?: do we have)?)\\?$") != nil else { return nil }
            _ = try b.take(#"^we've got(?= \d+ (?:cases|packs) of )"#)
            _ = try b.take(#"^(?:the )?(?:cooler|back stock|shelf)(?: count)?(?: has| holds|:)"#)
            _ = try b.take("a second scan saw the same shelf")
            _ = try b.value("the same cooler appears in (\\d+|two|three) camera passes","viewCount")
            guard let pair = try b.take("(\\d+) (?:full |sealed )?(?:cases|packs) of (\\d+)(?: \(noun))?","containerCount","packSize"),
                  let loose = try b.value("(\\d+) (?:loose(?: \(noun))?|singles)","loose") else { return nil }
            return try b.finish(.packed(containers:pair[0],size:pair[1],loose:loose),noun)
        }
        if s.contains("hold") || s.contains("held") {
            guard try b.take(#"(?:how many (?:are )?available|available units)\?$"#) != nil else { return nil }
            if let count = try b.value("all (\\d+) \(noun) are on hold","held") {
                return try b.finish(.exclude(total:count,excluded:count),noun,"available")
            }
            if let count = try b.value("^of (\\d+) \(noun)","physical"),
               let held = try b.value(#"(\d+) are on hold"#,"held") {
                return try b.finish(.exclude(total:count,excluded:held),noun,"available")
            }
            if let count = try b.value("there are (\\d+) (?:yogurt )?\(noun) in total","physical"),
               let held = try b.value("(?:a )?held lot of (\\d+) \(noun) is included","held"),
               try b.take("all others are released") != nil {
                return try b.finish(.exclude(total:count,excluded:held),noun,"available")
            }
        }
        if s.contains("endcap"), try b.take("total \(noun)\\?$") != nil,
           let shelf = try b.value("(?:the )?shelf subtotal (?:is )?(\\d+) \(noun)","shelf"),
           let display = try b.value("(?:already )?includes the endcap with (\\d+) \(noun)","display"),
           let back = try b.value("another (\\d+) are in a separate stockroom","backStock") {
            return try b.finish(.display(shelf:shelf,endcap:display,included:true,back:back),noun)
        }
        return nil
    }

    private static func stockPlan(_ s:String) throws -> Plan? {
        var b = try Bindings(source:s,spans:index(s))
        if try b.take(#"(?:how many (?:units )?available|available units)\?$"#) != nil {
            if let ready = try b.value(#"(\d+) available units"#,"available"),
               try b.value(#"already exclude (?:the )?(\d+) held units"#,"held") != nil {
                return try b.finish(.exclude(total:ready,excluded:0),"units","available")
            }
            if let all = try b.value(#"all (\d+) units are on hold"#,"held") {
                return try b.finish(.exclude(total:all,excluded:all),"units","available")
            }
            let total = try b.value(#"(\d+) units total"#,"physical") ?? b.value(#"physical stock (\d+)"#,"physical")
            let held = try b.value(#"(?:including )?(\d+) (?:held units|are on hold)"#,"held") ??
                b.value(#"(?:a )?held lot of (\d+) is included in"#,"held")
            if let total, let held { return try b.finish(.exclude(total:total,excluded:held),"units","available") }
            return nil
        }
        if s.contains("endcap"), try b.take(#"total(?: units)?\?$"#) != nil,
           let shelf = try b.value(#"shelf subtotal(?: is)? (\d+)"#,"shelf") {
            let included = s.contains("includes")
            let relation = included ? "includes " : "excludes "
            let display = try b.value(relation + #"(?:an? |the )?endcap with (\d+)(?: units)?"#,"display") ??
                b.value(relation + #"(\d+) on the endcap"#,"display")
            let back = try b.value(#"another (\d+)(?: units)? in (?:the stockroom|back)"#,"backStock") ??
                b.value(#"(?:the )?stockroom has (\d+)(?: units)?"#,"backStock")
            guard let display, let back else { return nil }
            return try b.finish(.display(shelf:shelf,endcap:display,included:included,back:back))
        }
        for (unit,weight) in [("kg","(?:kg|kilograms?)"),("g","(?:g|grams?)")] {
            let amount = #"(\d+) "# + weight
            if try b.take("(?:what is (?:the )?)?net weight in " + weight + #"\?$"#) != nil {
                if let net = try b.value(#"(?:the )?(?:produce )?scale shows "# + amount + " net after tare","net") {
                    _ = try b.value(#"(?:the )?crate weighs "# + amount,"tare")
                    return try b.finish(.net(gross:net,containers:0,tare:0),unit)
                }
                guard let gross = try b.value(#"(?:a |the )?(?:produce scale )?gross weight(?: of)? "# + amount,"gross") else { return nil }
                if let total = try b.value("total tare(?: is)? " + amount,"tare") {
                    return try b.finish(.net(gross:gross,containers:1,tare:total),unit)
                }
                _ = try b.take("no tare was applied")
                for container in ["bin","crate"] {
                    if let count = try b.value(#"(?:across |includes )?(\d+|two|three|four|five) "# + container + "s?(?: together)?(?: have)?","containerCount"),
                       let tare = try b.value("tare(?: is)? " + amount + " per " + container,"tare") ??
                        b.value("each empty " + container + " weighs " + amount,"tare") ??
                        b.value("tare(?: is)? " + amount + " each","tare") {
                        return try b.finish(.net(gross:gross,containers:count,tare:tare),unit)
                    }
                }
                return nil
            }
            if unit == "g", s.contains("unopened bags"),
               let bags = try b.take(#"(?:pantry count[: ]+)?(\d+) unopened bags of (\d+) (?:kg|kilograms?) each"#,"containerCount","stockMeasure"),
               let remainder = try b.value(amount + " remaining","loose"),
               try b.take("total " + weight + #"\?$"#) != nil {
                let grams = try InventoryMath.scaled(bags[1],factor:nil,reference:1000,unit:"g").value
                return try b.finish(.packed(containers:bags[0],size:grams,loose:remainder),unit)
            }
            if try b.take("total " + weight + #"\?$"#) != nil,
               let bag = try b.take(#"(?:(?:a )?pantry count(?: found)?[: ]+|add )?(\d+) unopened bags of "# + amount + "(?: each)?","containerCount","stockMeasure"),
               let open = try b.value("(?:an open container (?:has|with) )?" + amount + #" remaining(?: in (?:an? |the )?open (?:container|bag))?"#,"loose") {
                return try b.finish(.packed(containers:bag[0],size:bag[1],loose:open),unit)
            }
            if try b.take("(?:remaining raw " + weight + "|how many " + weight + #" remain raw)\?$"#) != nil,
               let initial = try b.value("(?:from )?raw inventory(?: was| of)? " + amount,"opening"),
               let used = try b.value("(?:a prep batch )?(?:issued|used) " + amount + "(?: to (?:a )?prep(?: batch)?)?","issued") {
                _ = try b.take("no other changes")
                _ = try b.value(#"(?:(?:the |a prep )?batch (?:produced|made)|that became) (\d+) meals"#,"finishedMeals")
                return try b.finish(.exclude(total:initial,excluded:used),unit)
            }
        }
        return nil
    }
}

extension Gate {
    // Re-read every amount from its original span. Never trust a value or
    // position supplied by the interpreter, and never drop a superseded one.
    static func activityPlan(_ s:String, _ reading:InventorySolver.Activity) throws -> Plan {
        let spans = try index(s)
        let ns = s as NSString
        guard spans.count == reading.entries.count else { throw Failure("Confirm every movement and count.") }
        let facts: [Fact] = try spans.enumerated().map { i,span in
            let e = reading.entries[i]
            let raw = ns.substring(with:span)
            guard e.span == span, let amount = InventorySolver.Activity.integer(raw),
                  amount == e.value, (0...1_000_000).contains(amount) else {
                throw Failure("Confirm the amount and unit for each stock movement.")
            }
            if e.correction {
                guard i > 0, !reading.entries[i-1].correction, reading.entries[i-1].role == e.role else {
                    throw Failure("Which previous movement does the correction replace?")
                }
            }
            return Fact(span:span,value:amount,implicit:false,role:e.role.rawValue,owner:"unknown",
                        status:"unknown",partOf:nil,correction:e.correction ? "replaceValue" : nil)
        }
        return Plan(source:s,scope:reading.sellThrough ? "percent" : (reading.available ? "available" : "physical"),
                    facts:facts,calculate:{ try reading.result() },unit:reading.sellThrough ? "%" : reading.item,
                    activity:reading.operation,product:reading.item)
    }
}

extension Gate {
    // Re-index the unmodified normalized request, including leading requests.
    // An SKU, a written count or a decimal at a different offset cannot be
    // mistaken for one of the quantities in the relationship.
    static func relationPlan(_ s:String, _ relation:InventorySolver.Relation) throws -> Plan {
        let spans = try index(s)
        guard spans == relation.fields.map(\.span) else {
            throw Failure("Confirm every amount and distinguish labels from stock.")
        }
        let ns = s as NSString
        let facts = try relation.fields.map { field in
            Fact(span:field.span,value:try field.value(ns.substring(with:field.span)),
                 implicit:false,role:field.role,owner:"unknown",status:"unknown",partOf:nil,correction:nil)
        }
        return Plan(source:s,scope:relation.kind.rawValue,facts:facts,
                    calculate:{ try relation.result(s) }, unit:relation.unit)
    }
}
