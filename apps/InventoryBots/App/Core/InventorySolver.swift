import Foundation

/// Only the current question crosses this boundary. No scenario ID, expected
/// answer, guide example, transcript or customer data is supplied to the parser.
enum InventorySolver {
    enum Refusal: Equatable { case safetyObjection, parseMiss }
    enum Decision: Equatable {
        case computed(InventoryMath.Result)
        case clarify(kind: Refusal = .safetyObjection, _ reason: String)
        case unsupported

        var unit: String? {
            if case .computed(let result) = self { return result.unit }
            return nil
        }

        var response: String? {
            switch self {
            case .computed(let result): result.answer
            case .clarify: "UNKNOWN"
            case .unsupported: nil
            }
        }
        var explanation: String? {
            switch self {
            case .computed(let result): result.equation
            case .clarify(_, let reason): "UNKNOWN · " + reason
            case .unsupported: nil
            }
        }
    }

    static func ambiguousContents(_ s: String) -> String? {
        // A seal or a full box describes condition, not the scope of a number.
        guard s.contains(" with "), s.contains(" loose "),
              s.range(of:#"\b(?:boxes|cases|packs|cartons|trays|crates) with [0-9]+ [a-z]+,? (?:and|plus) [0-9]+ loose\b"#,options:.regularExpression) != nil
        else { return nil }
        return "Is the packaged quantity for each container or the total across all containers?"
    }

    /// A number is only shown when every word of the question is either known to
    /// this calculator's grammar or is the item noun the question itself asks for.
    /// Unknown words (time, location, negation, ownership phrasing it cannot bind)
    /// refuse instead of being silently ignored.
    static func solve(_ question: String) -> Decision {
        let normalized = question.lowercased().replacingOccurrences(of:"’",with:"'")
        if let detail = ambiguousContents(normalized) { return .clarify(detail) }
        if let request = try? lotRequest(normalized) {
            let ns = normalized as NSString
            let inputs = request.groups.enumerated().compactMap { position, i -> Int? in
                let raw = ns.substring(with:request.match.range(at:i))
                if let places = request.precision(at:position) { return scaledAmount(raw,places:places) }
                return Int(raw) ?? smallCounts[raw] ?? shelfPhrases[raw]
            }
            do { return .computed(try request.calculate(inputs)) }
            catch {
                if case InventoryMath.Problem.missing(let reason) = error, reason == fullQuestion {
                    return .clarify(reason)
                }
                if case .correctedScan = request.kind { return .clarify(LotRequest.scanQuestion) }
                switch request.kind {
                case .overlappingLoose:
                    return .clarify("Confirm the open remainder and how many of those items are already in the loose count.")
                case .breakdown, .partialGroup:
                    return .clarify("Check that the full and open containers account for the entire group and the remainder fits.")
                case .openExtra, .openIncluded:
                    return .clarify("Check the pack size and the number remaining in the open container. Count a full container with the full ones.")
                case .insideSealed:
                    return .clarify("Recheck the visible count against the contents of the sealed containers.")
                case .kgNet, .tareFirst, .net:
                    return .clarify("Check the gross and empty weights. The empty container cannot weigh more than the loaded one.")
                default: return .clarify("Check the amounts, container capacity and count.")
                }
            }
        }
        if let reading = conversationalCount(question) { return reading }
        if let placement = displayPlacement(question) { return placement }
        if let scoped = locationOwnership(question) { return scoped }
        if let cost = costDecision(question) { return cost }
        if let stock = areaOrProduce(question) { return stock }
        if let loss = lossBalance(question) { return loss }
        if let supply = replenishment(question) { return supply }
        if let receipt = acceptedReceipt(question) { return receipt }
        if let bottles = bottleVolume(question) { return bottles }
        let activity = Activity.read(normalized)
        let relation = activity == nil ? Relation.read(normalized) : nil
        let decision = interpret(question,activity:activity,relation:relation)
        guard case .computed(let earlier) = decision else { return decision }
        if let activity {
            // If the spoken grammar also matched, require the same result.
            guard let result = try? activity.result(), earlier.value == result.value,
                  earlier.divisor == result.divisor, earlier.unit == result.unit else {
                return .clarify("The balance and the earlier calculation disagree. Please confirm each movement.")
            }
            return .computed(result)
        }
        if let relation {
            guard let result = try? relation.result(normalized), result.answer == earlier.answer,
                  result.unit == earlier.unit else { return .clarify("Confirm the quantities and their units.") }
            return .computed(result)
        }
        let unknown = unverifiedWords(spoken(question.lowercased())?.canonical ?? question)
        guard unknown.isEmpty else {
            return .clarify(kind: .parseMiss, "Confirm the meaning of: " + unknown.prefix(4).joined(separator: ", ") + ".")
        }
        return decision
    }

    static let serviceItems = countedProducts + "|croissants|scones|biscuits|brownies|cupcakes|portions|meals|slices"

    // Complete statements only. An estimate, extra movement or unbound
    // qualifier cannot be discarded while constructing a numeric result.
    private static func conversationalCount(_ input:String) -> Decision? {
        guard input.utf8.count <= 500 else { return nil }
        let s = input.lowercased().replacingOccurrences(of:"’",with:"'")
        let ns = s as NSString
        func fields(_ body:String) -> [String]? {
            guard let re = try? NSRegularExpression(pattern:"^" + body + #"\z"#),
                  let m = re.firstMatch(in:s,range:NSRange(location:0,length:ns.length)) else { return nil }
            return (1..<m.numberOfRanges).map { ns.substring(with:m.range(at:$0)) }
        }
        func known(_ noun:String) -> Bool {
            countedProducts.split(separator:"|").contains(Substring(noun))
        }
        func answer(_ op:InventoryMath.Operation,_ item:String) -> Decision {
            guard var r = try? InventoryMath.calculate(op) else { return .clarify("Reconcile the counts.") }
            r.unit = item
            return .computed(r)
        }
        if s.contains("loose"),
           let f = fields(#"(?:there are|we have|we've got|i counted|i've got) (\d+) (?:full|sealed|unopened) (?:boxes|cases|cartons|packs|trays) (?:of|with) (\d+) ([a-z]+)(?: each)?(?:\. (?:i|we) (?:also counted|also have|found)| plus| and) (\d+) loose \3\. (.+)\?"#) {
            let item = f[2]
            let valid = ["how many \(item) altogether","how many \(item) in total","how many \(item) do we have",
                         "what's my \(singleItem(item)) count","what's the \(singleItem(item)) count"]
            guard known(item), valid.contains(f[4]), let packs = Int(f[0]), let size = Int(f[1]),
                  let loose = Int(f[3]) else { return .clarify("Verify the packaged item, loose item and target.") }
            return answer(.packed(containers:packs,size:size,loose:loose),item)
        }
        if s.contains(". all "),
           let f = fields(#"(?:the|our) (?:stand|shelf|display|rack|tray|cooler) (?:started|opened) with (\d+) ([a-z]+)\. all (\d+) (?:went out|were sold|were removed|sold)\. how many \2 (?:remain|are left)\?"#) {
            guard known(f[1]), let start = Int(f[0]), start == Int(f[2]) else {
                return .clarify("The opening count and the quantity described as all must agree.")
            }
            return answer(.exclude(total:start,excluded:start),f[1])
        }
        if s.hasPrefix("bin "),
           let f = fields(#"bin ([a-z]) (?:had|started with|held) (\d+) ([a-z]+)\. (?:we|i) (?:moved|transferred) (\d+) to bin ([a-z]), then (?:returned|moved back|brought back) (\d+) of (?:those|them) to (?:bin )?\1\. how many \3 (?:are in|are left in|remain in) (?:bin )?\1(?: now)?\?"#) {
            guard known(f[2]), f[0] != f[4], let start = Int(f[1]), let moved = Int(f[3]),
                  let back = Int(f[5]), back <= moved, moved <= start else {
                return .clarify("Verify the two bins, opening count, transfer and returned subset.")
            }
            return answer(.shift(opening:start,receipts:back,sales:moved,losses:0),f[2])
        }
        if s.contains("served"),
           let f = fields(#"(?:we|the bakery|bakery|pastry station|the pastry station|deli|the deli) (?:started|opened|began) with (\d+) ([a-z]+)\. we served (\d+)(?:, then| and) (?:binned|scrapped|discarded|tossed) (\d+)\. (?:what's left|what is left|how many \2 are left)\?"#) {
            guard serviceItems.split(separator:"|").contains(Substring(f[1])), let opening = Int(f[0]), let served = Int(f[2]),
                  let waste = Int(f[3]) else { return .clarify("Verify the item and movements.") }
            return answer(.shift(opening:opening,receipts:0,sales:served,losses:waste),f[1])
        }
        return nil
    }

    static let timingQuestion = "Was it empty before the first or second placement? Were any items removed after that? For example, “Before the first, none removed.”"

    private static func displayPlacement(_ input:String) -> Decision? {
        guard input.utf8.count <= 500 else { return nil }
        let s = input.lowercased()
        guard s.contains("same empty") else { return nil }
        let ns = s as NSString
        let pattern = #"^(?:i|we) put (\d+) ([a-z]+) out, then (?:brought|added) another (\d+) to the same empty (?:stand|rack|display|shelf)\. none sold\. how many \2 are there\?(?: (?:it was empty )?before the (first|second)(?: placement)?, (?:none|nothing) (?:was )?removed\.?)?\z"#
        guard let re = try? NSRegularExpression(pattern:pattern),
              let m = re.firstMatch(in:s,range:NSRange(location:0,length:ns.length)) else { return nil }
        func field(_ i:Int) -> String { ns.substring(with:m.range(at:i)) }
        guard countedProducts.split(separator:"|").contains(Substring(field(2))),
              let first = Int(field(1)), let second = Int(field(3)),
              first <= 1_000_000, second <= 1_000_000 else { return .clarify("Verify both placements and the item.") }
        guard m.range(at:4).location != NSNotFound else { return .clarify(timingQuestion) }
        guard var result = try? InventoryMath.calculate(.shift(opening:field(4) == "first" ? first : 0,
                        receipts:second,sales:0,losses:0)) else { return .clarify("Confirm both placements.") }
        result.unit = field(2)
        return .computed(result)
    }

    // Physical presence does not change with title. The remainder is ours
    // only when the speaker explicitly assigns it to us.
    private static func locationOwnership(_ input:String) -> Decision? {
        guard input.utf8.count <= 500 else { return nil }
        let s = input.lowercased()
        guard s.contains("belong") || s.contains("owned by") else { return nil }
        let ns = s as NSString
        let pattern = #"^of (\d+) ([a-z]+) (in (?:this|the) (bin|cooler|stockroom)|on (?:this|the) (shelf|rack)), (\d+) (?:belong to|are owned by) (?:a|the) (?:supplier|customer|vendor)( and the rest are ours)?\. how many \2 (are physically (?:in|on) (?:the|this) [a-z]+|do we own)\?\z"#
        guard let re = try? NSRegularExpression(pattern:pattern),
              let m = re.firstMatch(in:s,range:NSRange(location:0,length:ns.length)) else { return nil }
        func field(_ i:Int) -> String { ns.substring(with:m.range(at:i)) }
        let owned = field(8) == "do we own"
        let place = field(3).replacingOccurrences(of:" this ",with:" the ")
        guard countedProducts.split(separator:"|").contains(Substring(field(2))),
              let total = Int(field(1)), let share = Int(field(6)), share <= total else {
            return .clarify("Confirm the item, total count and other owner's share.")
        }
        if owned && m.range(at:7).location == NSNotFound { return .clarify("Does the entire remaining count belong to us?") }
        guard owned || field(8).replacingOccurrences(of:" this ",with:" the ") == "are physically " + place,
              var r = try? InventoryMath.calculate(.exclude(total:total,excluded:owned ? share : 0)) else {
            return .clarify("Verify the location and quantities.")
        }
        r.unit = field(2)
        return .computed(r)
    }

    // Explicit currency and acquisition basis only. Do not infer costs from retail.
    static func singleItem(_ plural:String) -> String {
        let irregular = ["loaves":"loaf","batteries":"battery","pastries":"pastry","peaches":"peach",
                         "tomatoes":"tomato","potatoes":"potato","sandwiches":"sandwich"]
        return irregular[plural] ?? String(plural.dropLast())
    }

    private static func costDecision(_ input:String) -> Decision? {
        guard input.utf8.count <= 500 else { return nil }
        let s = input.lowercased()
        guard s.contains("cents"), s.contains("cost") else { return nil }
        let ns = s as NSString
        let forms = [
            #"^we (?:have|stock|hold) (\d+) ([a-z]+) (?:at a cost of|costing) (\d+) cents (?:each|apiece)\. what is the inventory cost in cents\?\z"#,
            #"^we (?:discarded|scrapped|tossed) (\d+) ([a-z]+) (?:at a cost of|costing) (\d+) cents (?:each|apiece)\. what was the waste cost in cents\?\z"#,
            #"^(?:we|i) paid (\d+) cents for (\d+) ([a-z]+)\. what is the cost per ([a-z]+) in cents\?\z"#,
            #"^we (?:stock|have) (\d+) ([a-z]+) with a selling price of (\d+) cents each\. what did these \2 cost us\?\z"#
        ]
        for (i,form) in forms.enumerated() {
            guard let re = try? NSRegularExpression(pattern:form),
                  let m = re.firstMatch(in:s,range:NSRange(location:0,length:ns.length)) else { continue }
            func field(_ j:Int) -> String { ns.substring(with:m.range(at:j)) }
            let item = field(i == 2 ? 3 : 2)
            guard countedProducts.split(separator:"|").contains(Substring(item)),
                  i != 2 || singleItem(item) == field(4),
                  let a = Int(field(1)), let b = Int(field(i == 2 ? 2 : 3)) else {
                return .clarify("Verify the item, quantity and cost in cents.")
            }
            if i == 3 { return .clarify("What did you pay per \(singleItem(item)) in cents?") }
            do {
                return .computed(try InventoryMath.calculate(i == 2 ? .unitCost(totalCents:a,quantity:b) :
                    .totalCost(quantity:a,unitCents:b)))
            } catch InventoryMath.Problem.missing(_) {
                return .clarify("How should the fractional cent be rounded?")
            } catch { return .clarify("Verify the purchase quantity and cost in cents.") }
        }
        return nil
    }

    static let produceNames = "plums|pears|apples|grapes|lemons|limes|peaches|tomatoes|potatoes|oranges|berries|cherries|peppers|strawberries"

    private static func areaOrProduce(_ input: String) -> Decision? {
        guard input.utf8.count <= 500 else { return nil }
        let s = input.lowercased()
        let ns = s as NSString
        let net = s.contains(" net ")
        guard net || s.contains("both") else { return nil }
        let pattern = net
            ? #"^(?:a|the) (tray|basket|crate|bin) of ([a-z]+) weighs (\d+) (grams|kilograms) including the \1\. (?:the empty \1 weighs (\d+) \4\. )?how many net \4 of \2\?\z"#
            : #"^(?:the |our )?(?:cooler|shelf|front display|sales floor) (?:holds|has|contains) (\d+) ([a-z]+) and (?:the |our )?(?:back room|stockroom) (?:has|holds|contains) (\d+) (?:more|additional) \2\. how many \2 (?:across|in) both (?:areas|locations)\?\z"#
        guard let re = try? NSRegularExpression(pattern:pattern),
              let m = re.firstMatch(in:s,range:NSRange(location:0,length:ns.length)) else { return nil }
        func field(_ i:Int) -> String { ns.substring(with:m.range(at:i)) }
        guard (net ? produceNames : countedProducts).split(separator:"|").contains(Substring(field(2))) else {
            return .clarify("Confirm the product.")
        }
        if net && m.range(at:5).location == NSNotFound {
            return .clarify("How much does the empty \(field(1)) weigh in \(field(4))?")
        }
        guard let a = Int(field(net ? 3 : 1)), let b = Int(field(net ? 5 : 3)),
              var r = try? InventoryMath.calculate(net ? .net(gross:a,containers:1,tare:b) :
                    .display(shelf:a,endcap:0,included:false,back:b)) else {
            return .clarify("Verify both measurements or counts.")
        }
        r.unit = net ? (field(4) == "grams" ? "g" : "kg") : field(2)
        return .computed(r)
    }

    private static func lossBalance(_ input: String) -> Decision? {
        guard input.utf8.count <= 500 else { return nil }
        let s = input.lowercased()
        guard s.contains("served") || s.contains("expected") else { return nil }
        let ns = s as NSString
        let shortage = s.contains("expected")
        let pattern = shortage
            ? #"^(?:the |our )?(?:full|complete) count was (\d+) ([a-z]+) against (\d+) expected\. how many \2 short are we\?\z"#
            : #"^we (?:prepared|made|baked) (\d+) ([a-z]+), served (\d+) and (?:scrapped|discarded|tossed) (the last )?(\d+)\. how many \2 (?:remain|are left)\?\z"#
        guard let re = try? NSRegularExpression(pattern:pattern),
              let m = re.firstMatch(in:s,range:NSRange(location:0,length:ns.length)) else { return nil }
        func field(_ i:Int) -> String { ns.substring(with:m.range(at:i)) }
        guard countedProducts.split(separator:"|").contains(Substring(field(2))),
              let n = Int(field(1)), let k = Int(field(3)) else { return .clarify("Confirm counts and item.") }
        var result: InventoryMath.Result?
        if shortage {
            result = try? InventoryMath.calculate(.exclude(total:k,excluded:n))
        } else if let waste = Int(field(5)) {
            result = try? InventoryMath.calculate(.shift(opening:n,receipts:0,sales:k,losses:waste))
            if m.range(at:4).location != NSNotFound && result?.value != 0 {
                return .clarify("Reconcile the last items with the prepared and served counts.")
            }
        }
        guard var answer = result else { return .clarify("Reconcile the quantities.") }
        answer.unit = field(2)
        return .computed(answer)
    }

    // A shortfall is not an order. Require explicit rounding and a net
    // requirement before translating a shortage into supplier packs.
    private static func replenishment(_ question: String) -> Decision? {
        guard question.utf8.count <= 500 else { return nil }
        let s = question.lowercased()
        guard s.contains("target") || s.contains("days") || s.contains("ships") else { return nil }
        let ns = s as NSString
        let forms = [
            #"^(?:our |the )?target is (\d+) ([a-z]+) and (\d+) are usable\. no commitments or receipts due\. how many \2 below target are we\?\z"#,
            #"^we (?:issue|use) (\d+) ([a-z]+) (?:daily|per day) and have (\d+) free\. how many (?:full|complete) days will (?:those \2|that) cover\?\z"#,
            #"^we need (\d+) more ([a-z]+)\. (?:the |our )?supplier only ships (trays|cases|cartons|packs|boxes) of (\d+)\. how many whole \3 (?:must|should) we (?:buy|order)\?\z"#
        ]
        for (i,form) in forms.enumerated() {
            guard let re = try? NSRegularExpression(pattern:form),
                  let m = re.firstMatch(in:s,range:NSRange(location:0,length:ns.length)) else { continue }
            func field(_ j:Int) -> String { ns.substring(with:m.range(at:j)) }
            guard countedProducts.split(separator:"|").contains(Substring(field(2))),
                  let a = Int(field(1)), let b = Int(field(i == 2 ? 4 : 3)) else {
                return .clarify("Verify the item and whole quantities.")
            }
            let op: InventoryMath.Operation
            let unit: String
            switch i {
            case 0: op = .exclude(total:a,excluded:b); unit = field(2)
            case 1: op = .portions(usable:b,size:a); unit = "days"
            default: op = .orderPacks(needed:a,size:b); unit = field(3)
            }
            guard var r = try? InventoryMath.calculate(op) else { return .clarify("Check stock, target and rate or pack size.") }
            r.unit = unit
            return .computed(r)
        }
        return nil
    }

    // Only complete receipt clauses can establish acceptance. An invoice
    // or an order is never a substitute for a delivery count.
    private static func acceptedReceipt(_ question: String) -> Decision? {
        guard question.utf8.count <= 500 else { return nil }
        let s = question.lowercased().replacingOccurrences(of:"’",with:"'")
        guard s.contains("accept") else { return nil }
        let ns = s as NSString
        let patterns = [
            #"^(?:the )?receiving dock counted (\d+) delivered, (\d+) rejected\. accepted units\?\z"#,
            #"^of (?:the )?(\d+) ([a-z]+) (?:unloaded|delivered),? we (?:refused|rejected) (\d+)\. how many \2 did we accept\?\z"#,
            #"^all (\d+) ([a-z]+) in (?:today's|the|this) delivery were rejected\. how many \2 did we accept\?\z"#
        ]
        for (i,pattern) in patterns.enumerated() {
            guard let re = try? NSRegularExpression(pattern:pattern),
                  let m = re.firstMatch(in:s,range:NSRange(location:0,length:ns.length)) else { continue }
            let unit = i == 0 ? "units" : ns.substring(with:m.range(at:2))
            guard countedProducts.split(separator:"|").contains(Substring(unit)),
                  let delivered = Int(ns.substring(with:m.range(at:1))),
                  let rejected = Int(ns.substring(with:m.range(at:[2,3,1][i]))),
                  var result = try? InventoryMath.calculate(.exclude(total:delivered,excluded:rejected))
            else { return .clarify("Verify the delivered quantity, rejected quantity and item.") }
            result.unit = unit
            return .computed(result)
        }
        return nil
    }

    // The entire request must be one volume calculation in mL. A pack count
    // or a fill percentage cannot stand in for measured remaining liquid.
    private static func bottleVolume(_ question: String) -> Decision? {
        guard question.utf8.count <= 500 else { return nil }
        let text = question.lowercased()
        guard text.contains("bottles"), text.contains("ml") else { return nil }
        let parts = text.components(separatedBy: ". ")
        guard parts.count == 2, ["how many ml?", "how many ml in total?", "total ml?", "how many milliliters?"].contains(parts[1]) else { return nil }
        let clauses = parts[0].replacingOccurrences(of:" and ",with:" plus ").components(separatedBy:" plus ")
        guard clauses.count == 1 || clauses.count == 2 else { return nil }
        func numbers(_ pattern:String,_ input:String) -> [Int]? {
            guard let re = try? NSRegularExpression(pattern:"^"+pattern+"\\z"),
                  let m = re.firstMatch(in:input,range:NSRange(input.startIndex...,in:input)) else { return nil }
            return (1..<m.numberOfRanges).compactMap { index -> Int? in
                let r = m.range(at:index)
                guard r.location != NSNotFound else { return nil }
                return Int((input as NSString).substring(with:r))
            }
        }
        guard let pair = numbers(#"(?:we have |i have )?([0-9]{1,7}) (?:full|sealed|unopened) (?:([0-9]{1,7}) ?ml bottles|bottles (?:of |at )?([0-9]{1,7}) ?ml each)"#, clauses[0]), pair.count == 2 else { return nil }
        var left = 0
        if clauses.count == 2 {
            guard let amount = numbers(#"(?:one|an) open bottle (?:with|containing) ([0-9]{1,7}) ?ml(?: left| remaining)?"#,clauses[1])?.first else { return nil }
            left = amount
        }
        do {
            var result = try InventoryMath.calculate(.packed(containers:pair[0],size:pair[1],loose:0,openedRemainder:left))
            result.unit = "mL"
            return .computed(result)
        } catch { return .clarify("Check the bottle size and the amount left in the open bottle.") }
    }

    /// Words of the curriculum questions this calculator answered exactly at
    /// 90cd1ed (InventoryProblem.fullSet) and of the questions it computes in
    /// the package tests at that revision, plus number words it normalizes.
    /// Adding a word here requires a reviewed example that computes correctly.
    static let knownWords: Set<String> = Set("""
        a accepted across add after all allocated already also among an and another appears applied are available back \
        bags balance batch became bin bins blocked bottles camera can cans carton cartons cases changes close closing \
        consigned consignment container contains cooked cooler count counted crate crates cups delivered display dock \
        each eaches empty endcap exclude excludes expected extras found from full g grams gross has have held hold holds \
        how in included includes including inventory is issued items kg lists loose lot many meals movements needed net \
        no of off on open opening other others our ours overlap owned owns packing packs pallet pallets pantry passes per \
        physical pick plus portion portions prep produce produced raw received receiving rejected released remain \
        remaining rest same saw scale scan sealed second separate separately serve shelf shift shows singles size slip \
        sold stand stock stockroom store subtotal tare that the there those three to together total two unit units \
        unopened usable used vendor was we weighs weight were what with wrote yield yogurt \
        zero one four five six seven eight nine ten eleven twelve \
        accuracy at audited bars belongs boxes by case cedar combined convert deep discarded donated dozen dropped \
        eggs fill final fl fluid gallons get individual jars lb liters matched ml observed opened ounces oz pack \
        percent percentage pounds pours prepared quarts rack restocked rice row rows sample scrapped served servings \
        sleeve sleeves started stocked supplier tea us weighing whole
        """.split(whereSeparator: { $0 == " " || $0 == "\n" }).map(String.init))

    /// Scope words are only trusted inside the construction that binds them.
    static let scopeFamilies: [(words: Set<String>, binding: String)] = [
        (["vendor", "owned", "owns", "ours", "our", "consigned", "consignment", "belongs", "supplier"],
         #"\bstore[ -]owned\b|(?:display|rack|stand|strip) belongs? to (?:the )?(?:vendor|rep|supplier)[.;] +our (?:own |stock )"#),
        (["held", "released", "others"], #"\b(?:held lot|held units?|on hold)\b"#),
        (["accepted", "rejected"], #"\b(?:receiving dock|packing slip)\b"#),
        (["other"], #"\bno other (?:movements|changes)\b"#),
        (["empty"], #"\beach empty (?:crate|bin)\b|\bempty (?:crate|bin) weighs\b"#),
        (["issued", "used"], #"\b(?:issued|used) \d"#),
        (["served"], #"\bserved \d"#),
        (["same"], #"\bsame cooler appears\b|\bsecond scan saw the same\b|\bcamera passes?\b"#),
    ]

    /// A later statement about a group that was already counted ("the cases are
    /// empty", "the loose cans are in the cases") changes what the count means.
    static let restatement = #"\bthe (?:[a-z]+ )?(?:loose|sealed|full|cases?|packs?|cartons?|pallets?|bottles|cans|jars|units|items|bags|boxes|crates|bins)\b (?:are|were|is|was)\b"#

    static func unverifiedWords(_ question: String) -> [String] {
        // Allow possession only in a complete pack question. Never whitelist
        // "do", "got" or apostrophe fragments as free-standing connectors.
        var text = question.lowercased().replacingOccurrences(of:"’",with:"'")
        if text.range(of:#"^(?:we've got )?\d+ (?:cases|packs) of \d+ (?:and|plus) \d+ loose (cans|bottles|jars|bars|units)\. how many \1(?: do we have)?\?$"#,options:.regularExpression) != nil {
            text = text.replacingOccurrences(of:"we've got ",with:"").replacingOccurrences(of:" do we have?",with:"?")
        }
        let words = text.components(separatedBy: CharacterSet.lowercaseLetters.inverted).filter { !$0.isEmpty }
        // The item noun the question asks for, if it also follows a number or a count word.
        var nouns = Set<String>()
        if let re = try? NSRegularExpression(pattern: #"\b(?:how many|total) ([a-z]+)\b"#) {
            for m in re.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
                let noun = (text as NSString).substring(with: m.range(at: 1))
                if text.range(of: #"(?:\d|\bloose|\bsealed|\bfull) "# + noun + #"\b"#, options: .regularExpression) != nil {
                    nouns.insert(noun)
                }
            }
        }
        var unknown = [String]()
        for w in words where !knownWords.contains(w) && !nouns.contains(w) && !unknown.contains(w) { unknown.append(w) }
        for family in scopeFamilies where words.contains(where: family.words.contains) {
            if text.range(of: family.binding, options: .regularExpression) == nil {
                unknown += words.filter { family.words.contains($0) && !unknown.contains($0) }
            }
        }
        if let r = text.range(of: restatement, options: .regularExpression) { unknown.append(String(text[r])) }
        return unknown
    }

    // One independently parsed reading for a complete, single-item utterance.
    // Use the original question again in Gate. Never consume a free-form prefix,
    // infer an omitted target, or turn a source number into an arithmetic result.
    struct SpokenReading {
        let canonical: String
        let noun: String
        let roles: [String]
        var labels: [String] {
            ["physical"] + roles.enumerated().map { "q\($0.offset):\($0.element)" }
        }
    }

    // A leading request may contain no numbers. Move only that request for
    // matching. Keep every clause in the body in its original order.
    static func leadingRequest(_ source: String) -> (suffixForm:String, offset:Int)? {
        guard source.utf8.count <= 500, source.first?.isLetter == true,
              source.contains("how many") || source.contains("what's left") || source.contains("what is left") else { return nil }
        let start = #"^(?:(?:can|could) you (?:tell me |work out )|please tell me )?"#
        let request = #"(how many [a-z ]{1,66}|what's left|what is left)"#
        let boundary = #"(?: (?:if|given that) (.+)\?|(?:\?|:) (.+?)\.?)$"#
        guard let re = try? NSRegularExpression(pattern:start + request + boundary),
              let m = re.firstMatch(in:source,range:NSRange(source.startIndex...,in:source)) else { return nil }
        let ns = source as NSString
        let span = m.range(at:m.range(at:2).location == NSNotFound ? 3 : 2)
        let body = ns.substring(with:span)
        var target = ns.substring(with:m.range(at:1))
        guard !body.contains("?"), !body.contains("how many"), !body.contains("what "),
              !body.contains("what's"), !body.hasSuffix(".") else { return nil }
        // A pronoun can only refer to the item explicitly named in the
        // opening. The complete movement grammar below checks all later nouns.
        if ["what's left","what is left","how many are left","how many do we have left"].contains(target) {
            guard let item = body.range(of:#"(?<=\d )[a-z]+\b"#,options:.regularExpression) else { return nil }
            target = "how many " + body[item] + " are left"
        }
        return (body + ". " + target + "?", span.location)
    }

    // Counted objects only. These nouns never alias weights or generic units.
    static let countedProducts = "cans|jars|bottles|bars|units|filters|gaskets|tiles|lids|muffins|bagels|loaves|pies|apples|sodas|reels|valves|widgets|bags|heads|stickers|orders|labels|bolts|washers|towels|rolls|buns|pastries|sandwiches|cookies|tickets|tags|pens|shirts|melons|oranges|pizzas|burgers|sausages|napkins|badges|keychains|lanyards|socks|batteries|chargers|candles|pears|lemons|limes|peaches|peppers|potatoes|tomatoes|donuts|doughnuts|wraps|pretzels|pencils|notebooks|books|tools|gloves"
    static let countStation = "rack|display|shelf|counter|grill|roller grill|hot case|bakery case|cooler|freezer|fridge|stockroom|pantry|bakery|deli|display rack|front counter|display case|warming tray|pegboard"

    // Only explicit item names and matching container nouns establish
    // that the second count is outside the first. Never drop a scope clause.
    static func outsideItem(_ noun: String, target: String) -> Bool {
        guard noun == "eggs" || countedProducts.split(separator:"|").contains(Substring(noun)) else { return false }
        if target == "how many " + noun + "?" || target == "total " + noun + "?" { return true }
        guard noun.hasSuffix("s"), !["loaves","pies","pastries","batteries","sandwiches","peaches","potatoes","tomatoes"].contains(noun) else { return false }
        let singular = String(noun.dropLast())
        return target == "what's the " + singular + " count?" || target == "what is the " + singular + " count?"
    }

    static func spoken(_ source: String) -> SpokenReading? {
        let text = leadingRequest(source)?.suffixForm ?? source
        guard text.utf8.count <= 500, text.hasSuffix("?"),
              text.range(of: #"[^a-z0-9 ',.?!:;-]|[0-9][.,][0-9]"#, options:.regularExpression) == nil else { return nil }
        func fields(_ source: String, _ pattern: String) -> [String]? {
            guard let re = try? NSRegularExpression(pattern: "^(?:" + pattern + ")$"),
                  let m = re.firstMatch(in:source,range:NSRange(source.startIndex...,in:source)) else { return nil }
            return (1..<m.numberOfRanges).map { (source as NSString).substring(with:m.range(at:$0)) }
        }
        if text.contains(" outside "),
           let parts = fields(text, #"(?:we have |i counted |there are )?([0-9]{1,7}) (?:sealed|full) (cartons|packs|cases|boxes) (?:of|with) ([0-9]{1,7}) ([a-z]+) (?:and|plus) (?:another )?([0-9]{1,7}) \4 outside (?:the|those) \2\. (.+)"#),
           outsideItem(parts[3],target:parts[5]), let size = Int(parts[2]), size > 0 {
            let noun = parts[3]
            return SpokenReading(canonical:"\(parts[0]) packs of \(parts[2]) plus \(parts[4]) loose \(noun). How many \(noun)?",
                                 noun:noun,roles:["containerCount","packSize","loose"])
        }
        guard let split = text.range(of: #"[.;,] how many "#, options:.regularExpression) else { return nil }
        let body = String(text[..<split.lowerBound])
        let target = String(text[split.upperBound...])
        let amount = #"([0-9]{1,7})"#
        let products = "(" + countedProducts + ")"
        if let t = fields(target, products + #"(?: have we got| do we have(?: in all)?| in all| are there)?\?"#) {
            let noun = t[0]
            let start = "(?:i counted |i've got |we've got |we have |there are )?" + amount + " (?:sealed |full )?"
            let end = "(?: plus | and )" + amount + " (?:singles|loose|(?:loose|individual|single) " + noun + ")"
            for (plural,singular) in [("packs","pack"),("cases","case"),("boxes","box"),("cartons","carton")] {
                // Do not guess singular spellings for the wider item vocabulary.
                let compound = amount + "[- ]" + noun.dropLast() + " " + plural
                let rate = plural + ",? " + amount + " " + noun + " (?:each|a " + singular + "|per " + singular + ")"
                let contents = plural + " (?:of|with) " + amount + "(?: " + noun + ")?"
                let original = ["cans","jars","bottles","bars","units"].contains(noun)
                let compoundFields = original ? fields(body,start + compound + end) : nil
                guard let v = compoundFields ?? fields(body,start + rate + end)
                        ?? fields(body,start + contents + end),
                      let size = Int(v[1]), size > 0 else { continue }
                guard original || body.contains(" " + noun) else { return nil }
                return SpokenReading(canonical:"\(v[0]) packs of \(v[1]) plus \(v[2]) loose \(noun). How many \(noun)?",
                                     noun:noun,roles:["containerCount","packSize","loose"])
            }
        }
        let items = "(" + countedProducts + ")"
        guard let t = fields(target,items + #" (?:are |do we have |have we got |should we have )?(?:left|remaining|on hand|in stock)(?: now)?\?"#) else { return nil }
        let noun = t[0]
        // One adjacent, explicit restatement. Keep both source roles for Gate;
        // only the independent arithmetic input uses the replacement value.
        var movements = body
        var correctedIndex: Int?
        if body.contains("sorry") || body.contains("make that") || body.contains("i mean") {
            let marker = #"(?:sorry,?|make that|i mean,?)"#
            let pattern = #"\b([0-9]{1,7})(?: "# + noun + #")?(,? "# + marker + #" ([0-9]{1,7})(?: "# + noun + #")?)(?=$|, |; |\. | and | then )"#
            let matches = Facts.matches(pattern,in:body)
            guard matches.count == 1, let match = matches.first else { return nil }
            let ns = body as NSString
            let prior = ns.substring(with:match.range(at:1))
            let replacement = ns.substring(with:match.range(at:3))
            guard let old = Int(prior), let new = Int(replacement),
                  old <= 1_000_000, new <= 1_000_000 else { return nil }
            correctedIndex = Facts.matches("[0-9]+",in:ns.substring(to:match.range.location)).count
            let withoutCorrection = ns.replacingCharacters(in:match.range(at:2),with:"")
            movements = (withoutCorrection as NSString).replacingCharacters(in:match.range(at:1),with:replacement)
        }
        // A heading scopes the whole count. Do not discard arbitrary prefixes.
        var station: String?
        if let h = fields(movements,"(" + countStation + "): (.+)") {
            station = h[0]
            movements = h[1]
        } else if movements.hasPrefix(noun + ": ") {
            movements.removeFirst(noun.count + 2)
        }
        movements = movements.replacingOccurrences(of:#"\bat (noon|midday|lunchtime), "#,with:"at $1 ",options:.regularExpression)
        let parts = movements.replacingOccurrences(of:#"(?:, |; |\. )(?:and |then )?| and | then "#,with:"|",options:.regularExpression)
            .components(separatedBy:"|")
        guard (2...4).contains(parts.count) else { return nil }
        let opening = amount + " " + noun
        var initial = parts[0]
        if let placed = fields(initial,"(.+) (?:clipped|hanging|stacked|placed) on (?:the )?(" + countStation + ")") {
            guard station == nil || station == placed[1] else { return nil }
            station = placed[1]
            initial = placed[0]
        }
        guard let first = fields(initial,"(?:we )?(?:opened with|started with|kicked off with|began with|started the shift with|had) " + opening)
                ?? fields(initial,opening + " (?:when we opened|at opening|at open|to start)") else { return nil }
        var ledger = ["shift opening " + first[0]]
        var roles = ["opening"]
        let value = amount + "(?: " + noun + ")?"
        let actions = [
            ("received","received|took delivery of|got in|took in","came in|arrived|were delivered|were received"),
            ("sold","sold|rang up|sold off","sold|were sold|went through the register"),
            ("discarded","binned|chucked|discarded|tossed|threw out|wrote off","(?:were |got )?(?:binned|chucked|tossed|discarded|thrown out)")
        ]
        for raw in parts.dropFirst() {
            var part = raw
            if let timed = fields(part,"at (?:noon|midday|lunchtime),? (.+)") ??
                fields(part,"(.+) at (?:noon|midday|lunchtime)") {
                part = timed[0]
            }
            if let addition = fields(part,"(?:we )?(?:added|put on|put out|stocked) " + amount + " more(?: " + noun + ")?") {
                guard !roles.contains("received") else { return nil }
                roles.append("received")
                ledger.append("received " + addition[0])
                continue
            }
            var matched = false
            for (role,before,after) in actions {
                guard let v = fields(part,"(?:we )?(?:" + before + ") " + value)
                        ?? fields(part,value + " (?:" + after + ")") else { continue }
                guard !roles.contains(role) else { return nil }
                roles.append(role)
                ledger.append(role + " " + v[0])
                matched = true
                break
            }
            guard matched else { return nil }
        }
        if let i = correctedIndex {
            guard roles.indices.contains(i) else { return nil }
            roles.insert(roles[i] + ":replaceValue=q\(i)",at:i+1)
        }
        return SpokenReading(canonical:ledger.joined(separator:", ") + ". Shift close?",noun:noun,roles:roles)
    }

    private static func interpret(_ question: String, activity: Activity?, relation: Relation?) -> Decision {
        guard question.count <= 500 else { return .unsupported }
        var text = question.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        // Exclude only an explicitly separate, unquantified vendor display
        // followed by an explicit own-stock statement.
        let vendor = #"^(?:the )?(?:[a-z]+ ){0,4}(?:display|rack|stand|strip) belongs? to (?:the )?(?:vendor|rep|supplier)[.;] +(?=our (?:own |stock ))"#
        if let prefix = text.range(of: vendor, options: .regularExpression),
           text[prefix].range(of: #"\b(?:one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|not|other|another|same|twice|cancelled|canceled|transferred|returned|voided)\b"#, options: .regularExpression) == nil {
            text.removeSubrange(prefix)
        }
        // Scope cues can invalidate a movement even without another number.
        if text.range(of: #"\b(?:void(?:s|ed|ing)?|cancel(?:s|led|ed|ling|ing)?|revers(?:e|ed|es|ing|al)|undo|rescind(?:ed)?|scratch that)\b"#, options:.regularExpression) != nil {
            return .clarify("Confirm which movements still apply after the reversal.")
        }
        let facts = Facts(text)
        // An explicit single-batch denominator is also a bound subset.
        // A stray "out of" cannot match the complete unsold relation.
        let denominator = relation?.kind == .unsoldPercent && text.hasPrefix("out of ")
        if !denominator && facts.has(#"\b(?:of those|of which|including|out of|included in|among them)\b"#) {
            // Previously supported single deductions must actually bind the subset.
            let receipt = facts.has(#"\brejected \d+ of those\b"#) && facts.has("accepted") && facts.has("packing slip|receiving dock")
            let ownership = facts.has(#"including \d+ (?:consigned|vendor owned)\b"#) && facts.has("store owned")
            let hold = facts.has(#"(?:including \d+ held units|held lot of \d+ is included in)\b"#) && facts.has("available")
            guard (receipt || ownership || hold) && !facts.has(#"\b(?:sold|donated|dropped|discarded|issued|served|wrote off)\b"#) else {
                return .clarify("Confirm which quantities are already included in another count.")
            }
        }
        do {
            if facts.has(#"\b(?:other (?:store|shop|location)|another (?:store|shop|location)|belong(?:s|ed)?|cancel(?:led|ed)|voided|in[ -]transit|returned|transferred)\b"#) {
                return .clarify("Confirm which stock belongs here and which movements or allocations still apply.")
            }
            // A repeated view of one stock count is safe. A duplicated count is not.
            let repeatedView = facts.has(#"\b(?:second|repeat) scan (?:saw|showed) the same shelf\b"#)
            if facts.has(#"\b(?:twice|double counted|counted again)\b"#) ||
                (facts.has("same shelf") && !repeatedView) {
                return .clarify("Provide a clean count with duplicate observations removed.")
            }
            if facts.has(#"\b(?:vendor owned|consigned|on consignment|customer[ -]owned|third[ -]party|supplier[ -]owned|3pl)\b"#) &&
                !facts.has("store owned") {
                return .clarify("Confirm which quantities belong to the requested owner.")
            }
            // Specific unit, quantity and target evidence before generic
            // missing-unit prompts. All earlier scope objections still apply.
            if let relation { return .computed(try relation.result(question.lowercased().replacingOccurrences(of:"’",with:"'"))) }
            if facts.has(#"\bpar(?: level)?\b"#) {
                guard facts.has(#"\bpar(?: level)? (?:(?:is|of) )?\d+"#) else { return .clarify("Confirm the target par level.") }
                guard facts.has(#"\b(?:on hand|in stock|have)\b"#) else { return .clarify("Confirm current stock on hand.") }
                return .unsupported
            }
            if facts.has(#"\bhow many (?:full )?sleeves\b"#) && !facts.has(#"\bper sleeve|sleeves of \d+"#) {
                return .clarify("Confirm the number of items per sleeve.")
            }
            if facts.has(#"\b(?:batch|batches)\b"#) && !facts.has("raw inventory|usable yield") &&
                facts.has("yield|servings|portions|makes|how many") && !facts.has(#"\d+ (?:servings|portions) per batch\b"#) {
                return .clarify("Confirm the batch yield in finished units per batch.")
            }
            guard !facts.numbers.isEmpty || activity != nil else { return .unsupported }
            if facts.has(#"\b(?:using|use)\b"#) && facts.has(#"\bper\b"#) && facts.has(#"\b(?:kg|lb|oz|quarts?|ml|liters?|dozen)\b"#) {
                do {
                    guard let r = try InventoryMath.conversionRequest(text) else {
                        return .clarify("Confirm the supplied factor and compatible source and target units.")
                    }
                    return .computed(r)
                } catch { return .clarify("The conversion factor conflicts with the unit definition or exceeds tolerance.") }
            }
            if facts.has(#"\b(?:cases|cartons) of (?:a dozen|\d+) units plus another (?:case|carton) of the same size\b"#) {
                return .clarify(kind:.parseMiss, "Confirm the implied additional container and its size.")
            }
            if let result = try facts.conversion() { return .computed(result) }
            if let result = try facts.measuredResult() { return .computed(result) }
            if facts.has(#"\b(?:oz|ounces?|lbs?|pounds?|gal|gallons?|liters?|litres?|ml|l)\b"#) {
                return .clarify("Confirm weight or volume, the measurement system and the requested unit.")
            }
            let nouns = ["bottle", "can", "egg", "jar", "bar"].filter { facts.has("\\b\($0)s\\b") }
            if nouns.count > 1 { return .clarify("Confirm a single item type for the count.") }
            if facts.has(#"\b(?:correction|corrected|actually|instead|recount|revised|scratch that|disregard)\b"#) {
                return .clarify("Confirm the corrected quantities and which earlier entries they replace.")
            }
            if facts.has(#"\brows?\b"#) {
                guard !facts.has(#"%|\b(?:percent|percentage|kg|grams?|dozen)\b"#) else {
                    return .clarify("Confirm whether to count items, weight or a percentage.")
                }
                return .computed(try facts.layout())
            }
            if facts.has("dozen") && facts.has(#"\b(?:used|sold|issued)\b"#) {
                return .computed(try facts.dozenBalance())
            }
            if let activity, activity.sellThrough { return .computed(try activity.result()) }
            if facts.has(#"%|\bpercent(?:age)?\b"#) && facts.has(#"\b(?:sold|location accuracy|bin accuracy)\b"#) {
                return .computed(try facts.share())
            }
            if facts.has(#"%|\bpercent(?:age)?\b"#) { return .computed(try facts.percent()) }
            if let reading = spoken(text) {
                let parsed = Facts(reading.canonical.lowercased())
                guard let operation = try parsed.operation() else { return .unsupported }
                try parsed.validate()
                var result = try InventoryMath.calculate(operation)
                result.unit = reading.noun
                return .computed(result)
            }
            // Only complete clause bindings can replace the keyword fallback.
            // All scope, measure and other explicit objections above still veto.
            if let activity { return .computed(try activity.result()) }
            guard let operation = try facts.operation() else { return .unsupported }
            if case .packed = operation, facts.numbers.contains(where: { !facts.used.contains($0.range.location) }) {
                throw InventoryMath.Problem.invalid("Reconcile the stated total or extra quantities with the container breakdown.")
            }
            try facts.validate()
            var result = try InventoryMath.calculate(operation)
            result.unit = facts.resultUnit(operation)
            return .computed(result)
        } catch InventoryMath.Problem.missing(let field) {
            return .clarify("Confirm " + field + ".")
        } catch InventoryMath.Problem.invalid(let message) {
            return .clarify(message)
        } catch { return .clarify("Check units and quantities.") }
    }

    private final class Facts {
        typealias Problem = InventoryMath.Problem
        let text: String
        var used = Set<Int>()
        let numbers: [NSTextCheckingResult]
        private let weight = #"(kg|kilograms?|grams?|g)\b"#

        init(_ input: String) {
            let digits = ["zero","one","two","three","four","five","six","seven","eight","nine","ten","eleven","twelve"]
            var normalized = input.replacingOccurrences(of: "vendor-owned", with: "vendor owned")
                .replacingOccurrences(of: "store-owned", with: "store owned")
            for (index, word) in digits.enumerated() {
                normalized = normalized.replacingOccurrences(of: "\\b" + word + "\\b", with: String(index), options: .regularExpression)
            }
            // Convert common spoken pack descriptions before binding quantities.
            normalized = normalized.replacingOccurrences(
                of: #"(\d+) (\d+)[ -]packs?\b"#, with: "$1 packs of $2", options: .regularExpression)
                .replacingOccurrences(of: #"\bindividual (bottles?|cans?|units?)\b"#,
                                      with: "loose $1", options: .regularExpression)
            // Only strip separators from complete, correctly grouped numbers.
            for match in Self.matches(#"(?<![\d.,])[1-9]\d{0,2}(?:,\d{3})+(?!\d|,\d)"#, in: normalized).reversed() {
                let token = (normalized as NSString).substring(with: match.range)
                normalized = (normalized as NSString).replacingCharacters(in: match.range,
                    with: token.replacingOccurrences(of: ",", with: ""))
            }
            normalized = normalized.replacingOccurrences(
                of: #"(\d+) (?:sealed |full )?(\d+)-(?:packs?|cases?)\b"#,
                with: "$1 packs of $2", options: .regularExpression)
            normalized = normalized.replacingOccurrences(
                of: #"\b(?:the )?(?:final|last) (\d+) (?:were )?sold\b"#,
                with: "final sale $1", options: .regularExpression)
            // Only a delimited product label can supply a non-stock size.
            if normalized.contains("row") {
                normalized = normalized.replacingOccurrences(
                    of: #"^([a-z ]+) \d+(?:\.\d+)? (?:fl oz|oz|ml|g|kg) (cans|bottles|jars): "#,
                    with: "$1 $2: ", options: .regularExpression)
            }
            normalized = normalized.replacingOccurrences(of: #"\bboxes of (\d+)"#, with: "cases of $1", options: .regularExpression)
                .replacingOccurrences(of: #"\b(\d+) at (?:open|opening)\b"#, with: "opening stock $1", options: .regularExpression)
                .replacingOccurrences(of: #"\b(\d+) (?:were )?(sold|served|donated|dropped|discarded|received|tossed)\b"#,
                                      with: "$2 $1", options: .regularExpression)
            text = normalized
            numbers = Self.matches(#"[0-9]+"#, in: normalized)
        }

        static func matches(_ pattern: String, in text: String) -> [NSTextCheckingResult] {
            guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
            return regex.matches(in: text, range: NSRange(text.startIndex..., in: text))
        }

        func has(_ pattern: String) -> Bool { text.range(of: pattern, options: .regularExpression) != nil }

        func capture(_ pattern: String, _ field: String) throws -> NSTextCheckingResult {
            let matches = Self.matches("\\b(?:" + pattern + ")\\b", in: text)
            guard let match = matches.first else { throw Problem.missing(field) }
            guard matches.count == 1 else { throw Problem.invalid("Multiple values for " + field + ".") }
            return match
        }

        func number(_ match: NSTextCheckingResult) throws -> Int {
            let range = match.range(at: 1)
            guard range.location != NSNotFound, let value = Int((text as NSString).substring(with: range)),
                  value <= 1_000_000, used.insert(range.location).inserted else {
                throw Problem.invalid("Check repeated or oversized quantities.")
            }
            return value
        }

        func count(_ pattern: String, _ field: String) throws -> Int {
            try number(capture(pattern, field))
        }

        func mass(_ pattern: String, _ field: String, grams: Bool) throws -> Int {
            let match = try capture(pattern.replacingOccurrences(of: "@", with: weight), field)
            let amount = try number(match)
            let unit = (text as NSString).substring(with: match.range(at: 2))
            if unit.hasPrefix("k") { return grams ? amount * 1000 : amount }
            if grams { return amount }
            guard amount.isMultiple(of: 1000) else { throw Problem.invalid("Ask for a whole result in grams.") }
            return amount / 1000
        }

        // A standalone conversion must consume the entire request. Keep decimal
        // inputs as ratios and reject rounding in the whole-result engine.
        func conversion() throws -> InventoryMath.Result? {
            let pattern = #"^(?:convert )?([0-9]{1,7})(?:\.([0-9]{1,6}))? ([a-z ]+?) (?:to|in) ([a-z ]+)[.?]?$"#
            guard let match = Self.matches(pattern, in: text).first else { return nil }
            func field(_ i: Int) -> String {
                let range = match.range(at: i)
                return range.location == NSNotFound ? "" : (text as NSString).substring(with: range)
            }
            let source = field(3), target = field(4)
            let factor: Int
            var divisor = 1
            let unit: String
            switch source {
            case "oz by weight", "ounces by weight":
                guard ["lb", "lbs", "pounds"].contains(target) else { return nil }
                factor = 1
                divisor = 16
                unit = "lb"
            case "us fl oz", "fl oz", "us fluid ounces":
                guard ["us gal", "us gallons", "us gallon"].contains(target) else { return nil }
                factor = 1
                divisor = 128
                unit = "US gal"
            case "lb", "lbs", "pound", "pounds":
                guard ["oz", "ounces", "oz by weight"].contains(target) else { return nil }
                factor = 16
                unit = "oz"
            case "us quart", "us quarts":
                guard ["fl oz", "us fl oz", "fluid ounces"].contains(target) else { return nil }
                factor = 32
                unit = "fl oz"
            case "us gal", "us gallon", "us gallons":
                guard ["fl oz", "us fl oz", "fluid ounces"].contains(target) else { return nil }
                factor = 128
                unit = "fl oz"
            case "l", "liter", "liters", "litres":
                guard ["ml", "milliliters"].contains(target) else { return nil }
                factor = 1000
                unit = "mL"
            case "kg", "kilograms":
                guard ["g", "grams"].contains(target) else { return nil }
                factor = 1000
                unit = "g"
            case "dozen":
                guard ["units", "eggs", "items", "bottles", "cans"].contains(target) else { return nil }
                factor = 12
                unit = target
            default: return nil
            }
            let fraction = field(2)
            let scale = fraction.reduce(1) { value, _ in value * 10 }
            guard let quantity = Int(field(1) + fraction), quantity <= 1_000_000 * scale,
                  (quantity * factor).isMultiple(of: scale) else {
                throw Problem.invalid("Check the quantity and request a whole result in a smaller unit.")
            }
            if divisor > 1 { return try InventoryMath.ratio(quantity, scale * divisor, unit: unit) }
            let value = quantity * factor / scale
            return .init(value: value, equation: "\(quantity) × \(factor) ÷ \(scale) = \(value)", unit: unit)
        }

        func resultUnit(_ operation: InventoryMath.Operation) -> String {
            switch operation {
            case .portions: return "portions"
            case .net: return wantsGrams ? "g" : "kg"
            default:
                if has("held lot|on hold") {
                    if has(#"\b\d+ (?:yogurt )?cups (?:in total|are on hold)\b"#) { return "cups" }
                    if has(#"\bof \d+ cartons,"#) { return "cartons" }
                }
                if has("raw inventory|unopened bags|pantry count") { return wantsGrams ? "g" : "kg" }
                if has(#"\bbottles?\b"#) { return "bottles" }
                if has(#"\bcans?\b"#) { return "cans" }
                if has(#"\beggs?\b"#) { return "eggs" }
                if has(#"\bjars?\b"#) { return "jars" }
                if has(#"\bbars?\b"#) { return "bars" }
                if has(#"\b(?:cartons?|cases?)\b"#) && has(#"\bpacks\b"#) { return "packs" }
                return "units"
            }
        }

        var wantsGrams: Bool { has(#"\b(?:in|total|raw|many) (?:grams?|g)\b"#) }

        func validate() throws {
            guard !has(#"[-−]\s*\d|\d[.,/]\d|\d\s*%|\b(?:half|approximately|about|maybe|roughly|unknown|unconfirmed|estimated|estimate|minus|negative|not|excluding|lbs?|pounds?|liters?)\b"#),
                  numbers.allSatisfy({ used.contains($0.range.location) }) else {
                throw Problem.invalid("Verify every quantity and unit before calculating.")
            }
        }

        // Bind a quantity to a role before doing arithmetic. A named role
        // without a value must never be silently defaulted to zero.
        func role(_ label: String, _ name: String, required: Bool = false) throws -> Int {
            guard has("\\b(?:\(label))\\b") else {
                if required { throw Problem.missing(name) }
                return 0
            }
            let pattern = "(?:\(label)) (?:(?:was|is|of|the last) )?(\\d+)"
            let match = try capture(pattern, name)
            guard Self.matches("\\b(?:\(label))\\b", in: text).count == 1 else {
                throw Problem.invalid("Reconcile repeated entries for " + name + ".")
            }
            return try number(match)
        }

        // Measurements use thousandths of the named unit. Bounds keep even
        // 1,000,000 containers times 1,000,000.000 in Int64.
        struct Measure {
            let scaled: Int
            let unit: String
            let family: String
            let factor: Int

            init(_ amount: String, _ label: String) throws {
                let parts = amount.split(separator: ".")
                let suffix = parts.count == 2 ? String(parts[1]) : ""
                guard let value = Int(String(parts[0]) + suffix + String(repeating: "0", count: 3 - suffix.count)),
                      value <= 1_000_000_000 else { throw Problem.invalid("Check the measurement range.") }
                scaled = value
                switch label {
                case "kg", "kilograms": (unit, family, factor) = ("kg", "metric mass", 1000)
                case "g", "grams": (unit, family, factor) = ("g", "metric mass", 1)
                case "lb", "lbs", "pounds": (unit, family, factor) = ("lb", "weight", 16)
                case "oz", "ounces": (unit, family, factor) = ("oz", "weight", 1)
                case "l", "liters": (unit, family, factor) = ("L", "metric volume", 1000)
                case "ml": (unit, family, factor) = ("mL", "metric volume", 1)
                case "us gallon", "us gallons": (unit, family, factor) = ("US gal", "liquid", 128)
                case "us quart", "us quarts": (unit, family, factor) = ("US qt", "liquid", 32)
                case "fl oz", "fluid ounces": (unit, family, factor) = ("fl oz", "liquid", 1)
                default: throw Problem.missing("the measurement system")
                }
            }
        }

        func measuredResult() throws -> InventoryMath.Result? {
            let amount = #"([0-9]{1,7}(?:\.[0-9]{1,3})?)\s*(kg|kilograms|g|grams|lb|lbs|pounds|oz|ounces|ml|l|liters|us gallons?|us quarts?|fl oz|fluid ounces)\b"#
            let measures = Self.matches(amount, in: text)
            guard !measures.isEmpty else { return nil }
            func field(_ m: NSTextCheckingResult, _ i: Int) -> String {
                (text as NSString).substring(with: m.range(at: i))
            }
            func read(_ m: NSTextCheckingResult) throws -> Measure {
                try Measure(field(m, 1), field(m, 2))
            }
            // Whole-request grammars prevent hidden corrections, sizes and
            // additional movements from becoming part of a conversion.
            let massTotal = #"^(?:we have |received )?(\d+) (?:cartons|boxes|bags|cases) (?:at |of |weighing )"# +
                amount + #"(?: each)?[., ]+ (?:what is the |what's the )?(?:total|combined) (?:mass|weight)(?: in ([a-z ]+))?[.?]?$"#
            if let m = Self.matches(massTotal, in: text).first {
                guard let n = Int(field(m, 1)), n <= 1_000_000 else { throw Problem.invalid("Check container count.") }
                let size = try read(measures[0])
                guard ["metric mass", "weight"].contains(size.family), size.unit != "oz", size.scaled > 0 else {
                    throw Problem.missing("the weight per container")
                }
                if m.range(at: 4).location != NSNotFound && field(m, 4) != size.unit {
                    throw Problem.missing("the total in the same weight unit as the container")
                }
                return try InventoryMath.ratio(n * size.scaled, 1000, unit: size.unit)
            }
            let portion = #"(packs?|portions?|servings?|pours?|bags?|packets?)"#
            let request = #"^(?:we have |with |from |available |stock is )?"# + amount +
                #"(?: of (?!unknown|damaged|missing|waste|returned)[a-z]+)?[., ]+ (?:how many (?:full |whole |complete )?)?"# + amount +
                " " + portion + #"(?: can (?:we|i) (?:make|get|fill|pour))?[.?]?$"#
            let per = #"^(?:we have |available |stock is )?"# + amount +
                #"[., ]+ "# + amount + " per " + portion + #"[., ]+ how many (?:full |whole |complete )?"# + portion + #"[.?]?$"#
            let reverse = #"^how many (?:full |whole |complete )?"# + amount + " " + portion +
                #" (?:can (?:we|i) (?:make|get|fill|pour) )?(?:from|in|with) "# + amount + #"(?: of [a-z]+)?[.?]?$"#
            let reversed = Self.matches(reverse, in: text).first
            if let m = reversed ?? Self.matches(request, in: text).first ?? Self.matches(per, in: text).first {
                guard measures.count == 2, has("how many"), !has(#"\b(?:waste|missing|damaged|unknown|expired|spoiled)\b"#) else {
                    throw Problem.missing("usable stock and the requested portion count")
                }
                let stock = try read(measures[reversed == nil ? 0 : 1])
                let size = try read(measures[reversed == nil ? 1 : 0])
                guard stock.family == size.family, stock.unit != "oz", size.scaled > 0 else {
                    throw Problem.missing("compatible stock and portion units and a positive portion size")
                }
                let item = field(m, reversed == nil ? 5 : 3)
                let unit = item.hasSuffix("s") ? item : item + "s"
                if m.numberOfRanges > 6 && field(m, 6) != unit {
                    throw Problem.missing("one consistent portion type")
                }
                let total = stock.scaled * stock.factor, each = size.scaled * size.factor
                guard total % each == 0 || has(#"\b(?:full|whole|complete)\b"#) else {
                    throw Problem.missing("whether to count only complete " + unit)
                }
                let answer = total / each
                return .init(value: answer, equation: "floor(\(total) ÷ \(each)) = \(answer)", unit: unit)
            }
            if measures.count == 1 && has(#"how many (?:full )?(?:packs|packets|bags)\b"#) && !has("rows") {
                throw Problem.missing("the weight or volume per pack")
            }
            return nil
        }

        func layout() throws -> InventoryMath.Result {
            let rows = try count(#"(\d+) (?:full )?rows?"#, "row count")
            guard has(#"\b(?:total|how many|count|in all|altogether)\b"#),
                  !has(#"\b(?:remaining|moved|taken|short|added|loose|singles|vendor|allocated|reserved|held|sold|used|discarded|donated|dropped|other|extra rows)\b"#)
            else { throw Problem.missing("a complete row count and separate loose stock") }
            let item = ["cartons", "bottles", "cans", "jars", "boxes"].first { has("\\b\($0)\\b") } ?? "units"
            guard !has(#"\b(?:partial|missing|removed|sold|empty|behind|included|includes|damaged|except|price|weight|volume|cost|pallets|stacked on|layers|high)\b"#) else {
                throw Problem.missing("which rows are full and separate from other stock")
            }
            guard !has(#"\b(?:how many|total) (?:rows|cases|packs)\b"#) else {
                throw Problem.missing("whether to count individual items or containers")
            }
            let depth = try count(#"(\d+) (?:(?:cartons|bottles|cans|jars|boxes|units) )?(?:deep|per row|in each row)"#, item + " per row")
            let extra: Int
            if has(#"\b(?:case|cases)\b"#) {
                guard has(#"(?:plus|and|additional|extra) (?:an? |1 )?(?:extra |sealed )?case of \d+"#) else {
                    throw Problem.missing("how many separate cases to add")
                }
                if has(#"\b1 (?:extra |sealed )?case of"#) { _ = try count(#"(1) (?:extra |sealed )?case of"#, "separate case") }
                extra = try count(#"case of (\d+)"#, "case contents")
            } else { extra = 0 }
            try validate()
            var result = try InventoryMath.calculate(.packed(containers: rows, size: depth, loose: extra))
            result.unit = item
            return result
        }

        func dozenBalance() throws -> InventoryMath.Result {
            let containers = try count(#"(\d+) (?:sealed |full )?(?:cases|cartons|boxes)"#, "container count")
            guard (has("cases") && has("per case")) || (has("cartons") && has("per carton")) ||
                  (has("boxes") && has("per box")) else { throw Problem.missing("matching container units") }
            let size = try count(#"(\d+) dozen per (?:case|carton|box)"#, "dozens per container")
            let used = try count(#"(?:used|sold|issued) (\d+) dozen"#, "dozens removed")
            guard has(#"\b(?:eggs|items|units)\b"#), has(#"\b(?:remaining|remain|left|balance|on hand)\b"#), !has(#"\b(?:loose|damaged|missing|returned|additional|received|how many dozen)\b"#) else {
                throw Problem.missing("the requested unit and separate movements")
            }
            try validate()
            let dozens = try InventoryMath.calculate(.packed(containers: containers, size: size, loose: 0)).value
            guard dozens >= used else { throw Problem.invalid("Reconcile the dozens removed with the opening stock.") }
            return .init(value: (dozens - used) * 12, equation: "(\(dozens) − \(used)) × 12 = \((dozens - used) * 12)",
                         unit: has("eggs") ? "eggs" : "units")
        }

        func share() throws -> InventoryMath.Result {
            guard !has(#"\b(?:unsold|left|remaining|loss|wrong|incorrect|error|variance|of expected)\b"#) else {
                throw Problem.missing("which subset and denominator to use for the percentage")
            }
            let locations = has(#"\b(?:location|bin) accuracy\b"#)
            let total = try count(locations
                ? #"(?:checked|audited|inspected) (\d+) (?:bins|locations)"#
                : #"(?:started with|had|received|stocked|out of) (\d+)"#, locations ? "number of locations checked" : "starting quantity")
            let part = try count(locations ? #"(\d+) (?:were |are )?(?:correct|accurate|matched)"# : #"sold (\d+)"#,
                                 locations ? "number of correct locations" : "number sold")
            try validate()
            guard total > 0, part <= total, !has(#"\b(?:unsold|incorrect|remaining|returned|donated|lost|discarded|damaged)\b"#) else {
                throw Problem.invalid("Reconcile the subset with a positive total.")
            }
            return try InventoryMath.ratio(part * 100, total, unit: "%")
        }

        func balance() throws -> InventoryMath.Operation {
            guard !has(#"\b(?:price|cost|revenue|how many (?:were )?(?:sold|received)|missing|damaged|reserved|held|lost|gave away|packs?|cases?|kg|g|grams?|containers?|cartons?|boxes|dozen|sleeves?|transfers?|spoiled|stolen|shipped|removed|used)\b"#) else {
                throw Problem.missing("the movements and unit for the closing count")
            }
            guard has(#"\b(?:left|remain(?:ing|s)?|balance|shift close|on hand|end(?:ing)? stock|in stock|closing stock|how many now)\b"#) else {
                throw Problem.missing("whether the requested result is the closing balance")
            }
            let opening = #"shift opening(?: balance)?|opening stock|opening balance|started with|began with|had"#
            let production = #"baked|made|produced|prepped|prepared"#
            let initial = try role(opening, "opening stock", required: !has("\\b(?:\(production))\\b"))
            let made = try role(production, "production quantity")
            let incoming = try role("received|receipts|restocked|added", "receipts")
            let sold = try role("sold|sales", "number sold")
            let final = try role("final sale", "final sale quantity")
            let losses = try role("wrote off|discarded|tossed|scrapped|wasted", "discarded quantity")
            let served = try role("served", "number served")
            let donated = try role("donated", "number donated")
            let dropped = try role("dropped", "number dropped")
            let outgoing = sold + served + donated + dropped + losses
            if has("final sale") && initial + made + incoming - outgoing != final {
                throw Problem.invalid("Reconcile the final sale with the remaining stock.")
            }
            return try .shift(opening: initial, receipts: incoming + made,
                              sales: sold + served + final, losses: losses + donated + dropped)
        }

        func percent() throws -> InventoryMath.Result {
            guard !has(#"\b(?:variance|below|above|shortfall|loss|shrink|difference|change|missing|short|over|under)\b"#),
                  has(#"(?:percent(?:age)?|%) of (?:the )?expected\b"#) else {
                throw Problem.missing("whether to calculate actual as a percent of expected or the difference")
            }
            let expected = try count(#"(?:expected(?: count)?|planned) (?:(?:was|is|of) )?(\d+)"#, "expected quantity")
            let actual = try role("actual(?: count)?|counted|found|observed", "actual quantity", required: true)
            try validate()
            guard expected > 0 else { throw Problem.missing("a nonzero expected quantity") }
            return try InventoryMath.ratio(actual * 100, expected, unit: "%")
        }

        func packages() throws -> InventoryMath.Operation {
            guard !has(#"\b(?:how many|total) (?:full |sealed )?(?:cases|cartons|sleeves)\b|\b(?:sold|pulled|taken|removed|cost|price|short|missing|damaged|except|includes|already|broken|opened|open|remaining|leftover|allocated|blocked|reserved|kg|grams?|g)\b"#)
            else { throw Problem.missing("the requested unit and which containers to include") }
            let kindPattern = has(#"\d+ (?:full |sealed )?(?:cases?|cartons?|sleeves?)\b"#)
                ? "(cases?|cartons?|sleeves?)" : "(packs?)"
            let containers = try capture(#"(\d+) (?:full |sealed )?"# + kindPattern, "container count")
            let count = try number(containers)
            let kind = (text as NSString).substring(with: containers.range(at: 2))
            let singular = kind.hasSuffix("s") ? String(kind.dropLast()) : kind
            if singular == "pack" && has(#"\b(?:total|how many) (?:full |sealed )?packs\b"#) {
                throw Problem.missing("whether the count is packs or individual items")
            }
            let item = #"(?:cans?|bottles?|units?|eggs?|items?|packs?|jars?|bars?|dozen)"#
            let size: Int
            if has("\\b\(singular)s? of \\d+") {
                size = try self.count("\(singular)s? of (\\d+)", "contents per " + singular)
            } else if has("\\b\(singular)(?:['’]s| (?:holds|contains)) \\d+") {
                size = try self.count("\(singular)(?:['’]s| (?:holds|contains)) (\\d+)", "contents per " + singular)
            } else {
                size = try self.count("(\\d+) (?:\(item) )?(?:a |per |to a )\(singular)", "contents per " + singular)
            }
            let loose = has(#"\b(?:loose|singles?)\b"#) ? try self.count(#"(\d+) (?:loose|singles?)"#, "loose count") : 0
            let dozens = has(#"\bdozen\b"#)
            if dozens {
                guard has(#"\d+ dozen (?:per|a) (?:case|carton|pack|sleeve)\b"#),
                      has(#"\b(?:how many|total|in) (?:eggs|units|items)\b"#) else {
                    throw Problem.missing("whether the total should be individual items or dozens")
                }
            }
            return .packed(containers: count, size: size * (dozens ? 12 : 1), loose: loose)
        }

        func operation() throws -> InventoryMath.Operation? {
            let grams = wantsGrams
            if has(#"\b(?:packs?|cases?|cartons?|sleeves?)\b"#) &&
                has(#"\b(?:how many|total|in) (?:full |sealed )?(?:pallets|boxes)\b|\b(?:weight|paid|value|expired|stolen|lost|donated|reserved|pulled|removed|taken|some)\b"#) {
                throw Problem.missing("the stock to include and requested counting unit")
            }
            if has(#"\bdozen\b"#) && !has(#"\d+ dozen (?:per|a) (?:case|carton|pack|sleeve)\b"#) {
                throw Problem.missing("the number of items in each dozen-based container")
            }
            if has(#"\bdozen\b"#) { return try packages() }
            if has(#"\d+ (?:full )?pallets?\b"#) {
                let none = has("no extras")
                return try .pallet(pallets: count(#"(\d+) (?:full )?pallets?"#, "full pallets"),
                    cartons: count(#"(\d+) cartons per pallet"#, "cartons per pallet"),
                    extra: none ? 0 : count(#"(\d+) (?:extra |sealed )cartons"#, "extra cartons"),
                    size: count(#"(?:each carton contains )?(\d+) units(?: per carton)?"#, "units per carton"),
                    loose: none ? 0 : count(#"(\d+) loose units?"#, "loose units"))
            }
            if has("available to pick") {
                let a = try count(#"(\d+) allocated"#, "allocated units")
                let b = try count(#"(\d+) blocked"#, "blocked units")
                let intersection: Int
                if has("no overlap") || (min(a, b) == 0 && !has("overlap")) { intersection = 0 }
                else if has("also among") { intersection = try count(#"(\d+) are also among"#, "shared units") }
                else { intersection = try count(#"overlap (\d+)"#, "overlap") }
                return try .available(physical: count(#"physical stock (?:is )?(\d+)"#, "physical stock"),
                                      allocated: a, blocked: b, overlap: intersection)
            }
            if has("receiving dock|packing slip") && has("accepted") {
                if has("packing slip") { _ = try count(#"packing slip (?:lists )?(\d+)"#, "slip quantity") }
                return try .exclude(total: count(#"(\d+) delivered"#, "delivered units"),
                                    excluded: count(#"rejected (\d+)"#, "rejections"))
            }
            if has("portion size|full portions") {
                return try .portions(usable: mass(#"usable yield (?:(?:of|is) )?(\d+) @"#, "usable yield", grams: true),
                    size: mass(#"portion size (?:(?:of|is) )?(\d+) @"#, "portion size", grams: true))
            }
            if has("raw inventory") {
                if has(#"\d+ meals"#) { _ = try count(#"(\d+) meals"#, "finished meals") }
                return try .exclude(total: mass(#"raw inventory (?:(?:was|of) )?(\d+) @"#, "opening raw weight", grams: grams),
                    excluded: mass(#"(?:issued|used) (\d+) @"#, "weight issued", grams: grams))
            }
            if has("unopened bags|pantry count") {
                return try .packed(containers: count(#"(\d+) unopened bags"#, "full bags"),
                    size: mass(#"bags of (\d+) @"#, "bag weight", grams: grams),
                    loose: mass(#"(\d+) @ remaining"#, "open remainder", grams: grams))
            }
            if has("net weight|tare") {
                if has("net after tare") {
                    if has("crate weighs") { _ = try mass(#"crate weighs (\d+) @"#, "tare", grams: grams) }
                    return try .net(gross: mass(#"(\d+) @ net after tare"#, "net reading", grams: grams), containers: 0, tare: 0)
                }
                let total = has("total tare")
                return try .net(gross: mass(#"gross weight (?:of )?(\d+) @"#, "gross weight", grams: grams),
                    containers: total ? 1 : count(#"(\d+) (?:crates?|bins?)"#, "container count"),
                    tare: mass(#"(?:tare (?:is )?|each empty (?:crate|bin) weighs )(\d+) @"#, "tare", grams: grams))
            }
            if has("endcap|shelf subtotal") {
                guard has("includes") != has("excludes") else { throw Problem.missing("whether the endcap is included") }
                let endcap = try has("on the endcap") ? count(#"(\d+) on the endcap"#, "display count") :
                    count(#"endcap with (\d+)"#, "display count")
                return try .display(shelf: count(#"shelf subtotal (?:is )?(\d+)"#, "shelf quantity"),
                    endcap: endcap, included: has("includes"),
                    back: count(#"(?:stockroom has|another) (\d+)"#, "back stock"))
            }
            if has("held lot|held units|on hold") && has("available") {
                if has("already exclude") {
                    _ = try count(#"(\d+) held units"#, "held units")
                    return try .exclude(total: count(#"(\d+) available units"#, "available units"), excluded: 0)
                }
                let total = try totalCount()
                let held: Int
                if has(#"all \d+ \w+ are on hold"#) { held = total }
                else if has("held lot of") { held = try count(#"held lot of (\d+)"#, "held stock") }
                else { held = try count(#"(\d+) (?:held units|are on hold)"#, "held stock") }
                return .exclude(total: total, excluded: held)
            }
            if has("store owned") {
                return try .exclude(total: totalCount(),
                    excluded: count(#"(\d+) (?:are )?(?:vendor owned|consigned|on consignment)"#, "consigned stock"))
            }
            if has(#"\b(?:shift close|closing balance|final sale|sold|sales|discarded|tossed|scrapped|wasted|restocked|baked|produced|prepped|prepared|served|donated|dropped|wrote off)\b"#) ||
                (has("received") && has("opening|began with|started with|had")) {
                return try balance()
            }
            if has(#"\b(?:allocated|blocked|consigned)\b"#) && has(#"\b(?:packs?|cases?|cartons?|sleeves?)\b"#) {
                throw Problem.missing("which container quantities remain in stock")
            }
            if has(#"\b(?:packs?|cases?|cartons?|sleeves?)\b"#) &&
                !(has(#"\b(?:packs|cases) of \d+"#) && has("loose|singles") && !has("dozen")) {
                return try packages()
            }
            if has(#"\b(?:packs|cases)\b"#) && has("loose|singles") {
                guard !has(#"how many (?:sealed |full )?(?:packs|cases)|total (?:packs|cases)|\b(?:cost|price|dollars?|damaged|sold|missing|except|excluding)\b"#)
                else { throw Problem.missing("the requested unit and which stock to include") }
                if has("camera passes") {
                    guard has("same") else { throw Problem.missing("whether camera views overlap") }
                    _ = try count(#"(\d+) camera passes"#, "camera passes")
                }
                guard !(has("bottles") && has("cans")) else { throw Problem.invalid("Separate different unit types.") }
                let opened = has(#"\b(?:open|opened|remaining|leftover)\b"#)
                let remaining = opened ? try count(#"(\d+) (?:remaining|left) in (?:an? |the )?(?:open|opened) (?:pack|case)\b"#, "separate opened pack remainder") : 0
                if opened && has(#"\b(?:included|includes|already|among)\b"#) {
                    throw Problem.missing("whether the loose count includes the opened pack")
                }
                return try .packed(containers: count(#"(\d+) (?:sealed )?(?:packs|cases)"#, "pack count"),
                    size: count(#"(?:packs|cases) of (\d+)"#, "units per pack"),
                    loose: count(#"(\d+) (?:loose|singles)"#, "loose units"), openedRemainder: remaining)
            }
            return nil
        }

        func totalCount() throws -> Int {
            if has(#"\d+ (?:\w+ ){1,3}total\b"#) {
                return try count(#"(\d+) (?:\w+ ){1,3}total"#, "total stock")
            }
            return try count(#"(?:of|all|physical stock|shelf holds) (\d+)"#, "total stock")
        }
    }
}

extension InventorySolver {
    static let smallCounts = Dictionary(uniqueKeysWithValues:
        "one two three four five six seven eight nine ten eleven twelve".split(separator:" ")
            .enumerated().map { (String($0.element), $0.offset + 1) })

    // The parser and evidence ledger share only whole-clause readings. Gate
    // independently indexes the original text and binds the model's labels.
    // Preserve exact grams and cents. Never round a fraction to fit.
    static func scaledAmount(_ text:String, places:Int) -> Int? {
        let parts = text.split(separator:".",omittingEmptySubsequences:false)
        guard (1...2).contains(parts.count), parts.allSatisfy({
            !$0.isEmpty && $0.allSatisfy { $0.isASCII && $0.isNumber }
        }) else { return nil }
        let fraction = parts.count == 2 ? String(parts[1]) : ""
        guard fraction.count <= places else { return nil }
        return Int(String(parts[0]) + fraction + String(repeating:"0",count:places-fraction.count))
    }

    // Activate written-count indexing only for shelf relationships. This
    // selects a vocabulary, never a result. All text still has to match.
    static func shelfRelations(_ s:String) -> Bool {
        guard s.contains(" apiece.") || s.contains(" each.") || s.contains(" in each of ") ||
              s.contains(" of the ") && s.contains(" is open") ||
              s.contains(" included in ") && s.contains(" loose ") else { return false }
        return s.range(of:#"\b(?:boxes|cases|cartons|packs|trays|crates)\b"#,options:.regularExpression) != nil
    }

    static let shelfPhrases = ["a dozen":12,"a half-dozen":6,"a half dozen":6,"half a dozen":6,"half-dozen":6]
    static let fullQuestion = "Are the other containers full? Say how many are full, or confirm that the rest are full."

    // Each capture has a role in the original order. A repeated quantity
    // establishes identity and must never count as another movement.
    private static func shelfRequest(_ s:String) throws -> LotRequest? {
        let words = (Array(shelfPhrases.keys) + Array(smallCounts.keys)).sorted()
        let qty = "(" + (["[0-9]+"] + words).joined(separator:"|") + ")"
        let group = "(cases|boxes|cartons|packs|trays|crates)"
        let item = "(" + countedProducts + ")"
        let intro = #"(?:there are |(?:i|we) (?:have|found|counted) |(?:i've|we've) got )?"#
        let ns = s as NSString
        func match(_ pattern:String) throws -> NSTextCheckingResult? {
            try NSRegularExpression(pattern:#"\A"# + intro + pattern + #"\z"#)
                .firstMatch(in:s,range:NSRange(location:0,length:ns.length))
        }
        func word(_ m:NSTextCheckingResult,_ i:Int) -> String {
            let r = m.range(at:i)
            return r.location == NSNotFound ? "" : ns.substring(with:r)
        }
        // Capacity first, then full packs, then loose singles.
        if s.contains(" in each of "),
           let m = try match(qty + " " + item + " in each of " + qty +
                #" (?:full|sealed|unopened) "# + group + #",? (?:and|plus) "# + qty +
                #" (?:loose(?: \2)?|singles)\. how many \2(?: is that| in total| altogether)?\?"#) {
            return .init(kind:.capacityFirst,match:m,groups:[1,3,5],unit:word(m,2))
        }
        // A full breakdown must account for every container exactly once.
        if s.contains(" apiece.") || s.contains(" each."),
           let m = try match(qty + " " + group + " (?:take|hold|fit) " + qty + " " + item +
                 #" (?:apiece|each)\. (one|1) (?:has|contains) "# + qty +
                 #" (?:\4 )?(?:left|remaining)(?:,|\.| and) the (?:other|remaining) "# + qty +
                 #" (?:\2 )?are full\. (?:how many \4(?: in total| altogether)?|what(?:'s| is) (?:my|our|the) total ([a-z]+) count)\?"#),
           word(m,8).isEmpty || word(m,8) == singleItem(word(m,4)) {
            return .init(kind:.breakdown,match:m,groups:[1,3,5,6,7],unit:word(m,4))
        }
        // Do not count an open remainder a second time inside a loose tally.
        if s.contains(" included in "),
           let m = try match(qty + " (?:full|sealed) " + group + " of " + qty + " " + item +
                  #" (?:and|plus) an open (case|box|carton|pack|tray|crate) with "# + qty +
                  #" \4 (?:left|remaining)\. (?:those|the) "# + qty +
                  #" (?:\4 )?are (?:already )?included in (?:a|the) (?:separate )?(?:count|total) of "# + qty +
                  #" loose \4\. how many \4(?: total| in total| altogether)?\?"#),
           word(m,5) == (word(m,2) == "boxes" ? "box" : singleItem(word(m,2))) {
            return .init(kind:.overlappingLoose,match:m,groups:[1,3,6,7,8],unit:word(m,4))
        }
        // A partial count says nothing about the rest. Carry only this
        // complete question to the next turn for explicit confirmation.
        if s.contains(" is open") {
            let counted = qty + " " + group + " of " + qty + " " + item +
                #"\. (one|1) of the "# + qty + #" (?:\2 )?is open (?:and has|with) "# + qty +
                #" (?:\4 )?left\. "#
            let ask = #"how many \4(?: in total)?\?"#
            let full = #"(the (?:rest|others) are full|the other "# + qty +
                #" (?:\2 )?are full|"# + qty + #" full \2)"#
            // The same evidence may precede the question or arrive in the next reply.
            for ending in [ask + #"(?: "# + full + #"\.?)?"#, full + #"\. "# + ask] {
                if let m = try match(counted + ending) {
                    let confirmations = [9,10].filter { m.range(at:$0).location != NSNotFound }
                    return .init(kind:.partialGroup(confirmed:!word(m,8).isEmpty),
                                 match:m,groups:[1,3,5,6,7]+confirmations,unit:word(m,4))
                }
            }
        }
        return nil
    }

    struct LotRequest {
        static let scanQuestion = "Please reconcile the scan count, duplicate scans and actual items that left the shop."
        enum Kind {
            case capacityFirst, breakdown, overlappingLoose, partialGroup(confirmed:Bool)
            case openExtra, openIncluded, insideSealed, openEmpty
            case produce, combinedContents, net, servings, stockFirst, volume(String), ownedVolume
            case empty, soldOut, reserved, unreserved, delivery
            case kgNet, markdown, reservedPortions, batch, sale, correctedScan, purchase, owned
            case tareFirst, shareFirst, pricePerItem(totalFirst:Bool)
            case restock, ownedPacks, soldFirst, ownership(askSupplier:Bool, statedSupplier:Bool)
        }
        let kind: Kind
        let match: NSTextCheckingResult
        let groups: [Int]
        let unit: String

        // Keep quantities in spoken order. Only the measured field changes scale.
        func precision(at index:Int) -> Int? {
            switch kind {
            case .kgNet where index == 0, .tareFirst where index == 1: return 3
            case .purchase where index == 1: return 2
            case .pricePerItem(let first) where index == (first ? 0 : 1): return 2
            default: return nil
            }
        }

        func calculate(_ n: [Int]) throws -> InventoryMath.Result {
            let invalid = InventoryMath.Problem.invalid("Reconcile the lot quantities.")
            guard n.count == groups.count, n.allSatisfy({ (0...1_000_000).contains($0) }) else { throw invalid }
            let op: InventoryMath.Operation
            switch kind {
            case .restock:
                op = .shift(opening:n[0],receipts:n[1],sales:0,losses:0)
            case .ownedPacks:
                guard n[3] > 0 else { throw invalid }
                let ours = try InventoryMath.calculate(.exclude(total:n[0],excluded:n[3]))
                op = .packed(containers:ours.value,size:n[1],loose:n[2])
            case .tareFirst:
                op = .net(gross:n[1],containers:1,tare:n[0])
            case .shareFirst, .soldFirst:
                op = .exclude(total:n[1],excluded:n[0])
            case .pricePerItem(let first):
                op = .unitCost(totalCents:n[first ? 0 : 1],quantity:n[first ? 1 : 0])
            case .kgNet:
                op = .net(gross:n[0],containers:1,tare:n[1])
            case .ownership(let askSupplier, let statedSupplier):
                // Route both answers through the common item-unit assignment.
                if askSupplier != statedSupplier {
                    op = .exclude(total:n[0],excluded:n[1])
                } else {
                    let rest = try InventoryMath.calculate(.exclude(total:n[0],excluded:n[1]))
                    op = .exclude(total:n[0],excluded:rest.value)
                }
            case .sale, .owned:
                op = .exclude(total:n[0],excluded:n[1])
            case .markdown:
                guard n[1] == n[2] else { throw invalid }
                op = .exclude(total:n[0],excluded:n[2])
            case .reservedPortions:
                let stock = try InventoryMath.calculate(.exclude(total:n[0],excluded:n[1]))
                op = .portions(usable:stock.value,size:n[2])
            case .batch:
                let left = try InventoryMath.calculate(.shift(opening:n[0],receipts:0,sales:n[2],losses:n[1]))
                guard left.value == n[3] else { throw invalid }
                op = .exclude(total:left.value,excluded:n[3])
            case .correctedScan:
                let sold = try InventoryMath.calculate(.exclude(total:n[1],excluded:n[2]))
                guard n[2] > 0, sold.value == n[3] else {
                    throw InventoryMath.Problem.invalid("The scans after removing duplicates disagree with the physical outflow.")
                }
                op = .exclude(total:n[0],excluded:n[3])
            case .purchase:
                let cents = try InventoryMath.calculate(.totalCost(quantity:n[0],unitCents:n[1]))
                return try InventoryMath.ratio(cents.value,100,unit:unit)
            case .capacityFirst:
                guard n[1] > 0 else { throw invalid }
                op = .packed(containers:n[1],size:n[0],loose:n[2])
            case .breakdown:
                guard n[2] == 1, n[4] > 0, n[3] < n[1] else { throw invalid }
                let full = try InventoryMath.calculate(.exclude(total:n[0],excluded:n[2]))
                guard n[4] == full.value else { throw invalid }
                op = .packed(containers:n[4],size:n[1],loose:0,openedRemainder:n[3])
            case .overlappingLoose:
                guard n[0] > 0, n[2] < n[1], n[2] == n[3], n[3] <= n[4] else { throw invalid }
                op = .packed(containers:n[0],size:n[1],loose:n[4])
            case .partialGroup(let confirmed):
                guard n[0] >= 2, n[0] == n[3], n[2] == 1, n[4] < n[1] else { throw invalid }
                let full = try InventoryMath.calculate(.exclude(total:n[0],excluded:n[2]))
                guard confirmed else { throw InventoryMath.Problem.missing(InventorySolver.fullQuestion) }
                guard n.count == 5 || n[5] == full.value else { throw invalid }
                op = .packed(containers:full.value,size:n[1],loose:0,openedRemainder:n[4])
            case .openExtra:
                guard n[2] < n[1] else { throw invalid }
                op = .packed(containers:n[0],size:n[1],loose:0,openedRemainder:n[2])
            case .openIncluded:
                guard n[0] >= 2, n[2] < n[1] else { throw invalid }
                let full = try InventoryMath.calculate(.exclude(total:n[0],excluded:1))
                op = .packed(containers:full.value,size:n[1],loose:0,openedRemainder:n[2])
            case .insideSealed:
                guard n[0] > 0, n[2] > 0 else { throw invalid }
                op = .packed(containers:n[0],size:n[1],loose:0)
                guard n[2] <= (try InventoryMath.calculate(op)).value else { throw invalid }
            case .openEmpty:
                guard n[0] == 1, n[1] > 0 else { throw invalid }
                op = .packed(containers:0,size:n[1],loose:0)
            case .produce:
                op = .packed(containers:n[0],size:n[1],loose:n[2])
            case .combinedContents:
                guard n[0] > 0 else { throw invalid }
                op = .combinedContents(packed:n[1],loose:n[2])
            case .net:
                op = .net(gross:n[0],containers:1,tare:n[1])
            case .servings:
                op = .portions(usable:n[1],size:n[0])
            case .stockFirst:
                op = .portions(usable:n[0],size:n[1])
            case .ownedVolume:
                guard n[0] > 0, n[2] < n[1], n[3] > 0 else { throw invalid }
                let owned = try InventoryMath.calculate(.exclude(total:n[0],excluded:n[3]))
                op = .packed(containers:owned.value,size:n[1],loose:n[2])
            case .delivery:
                let received = try InventoryMath.calculate(.packed(containers:n[0],size:n[1],loose:0))
                op = .exclude(total:received.value,excluded:n[2])
            case .unreserved:
                let held = try InventoryMath.calculate(.exclude(total:n[0],excluded:n[1]))
                op = .exclude(total:n[0],excluded:held.value)
            case .soldOut:
                op = .exclude(total:n[0],excluded:n[0])
            case .volume(let ordinal):
                let order = ["second","third","fourth","fifth","sixth","seventh","eighth","ninth","tenth","eleventh","twelfth"]
                guard n[0] > 0, n[2] <= n[1],
                      ordinal.isEmpty || order.firstIndex(of:ordinal) == n[0]-1 else { throw invalid }
                op = .packed(containers:n[0],size:n[1],loose:n[2])
            case .empty:
                guard n[0] == n[1] else { throw invalid }
                op = .exclude(total:n[0],excluded:n[1])
            case .reserved:
                op = .exclude(total:n[0],excluded:n[0])
            }
            var answer = try InventoryMath.calculate(op)
            answer.unit = unit
            let note: String
            switch kind {
            case .overlappingLoose: note = "The loose count already includes the open remainder. Add it only once."
            case .partialGroup, .breakdown: note = "Count the full containers and add only what remains in the open one."
            case .insideSealed: note = "The visible count of \(n[2]) is already included in the sealed stock."
            case .openExtra: note = "Add only the remainder from the extra open container."
            case .openIncluded: note = "One container is already in the total. Count only its remainder."
            case .openEmpty: note = "There are no items left in that container."
            default: return answer
            }
            return .init(value:answer.value,equation:"\(note) \(answer.equation) \(unit)",unit:unit)
        }
    }

    static func lotRequest(_ s: String) throws -> LotRequest? {
        let ns = s as NSString
        guard ns.length <= 2048 else { return nil }
        func full(_ pattern: String) throws -> NSTextCheckingResult? {
            try NSRegularExpression(pattern:#"\A"# + pattern + #"\z"#)
                .firstMatch(in:s,range:NSRange(location:0,length:ns.length))
        }
        func field(_ m: NSTextCheckingResult, _ i: Int) -> String {
            let r = m.range(at:i)
            return r.location == NSNotFound ? "" : ns.substring(with:r)
        }
        let count = "(" + (["[0-9]+"] + smallCounts.keys.sorted()).joined(separator:"|") + ")"
        let item = "(" + countedProducts + ")"
        if shelfRelations(s), let reading = try shelfRequest(s) { return reading }
        // A separate open container, extra singles and items still inside
        // sealed packaging are distinct. Match the entire question, including
        // its requested noun. No free text is discarded between quantities.
        if s.contains(" of "), s.contains("how many "), s.contains("full ") ||
            s.contains("sealed ") || s.contains("open ") {
            let request = #"how many ([a-z]+)(?: are here| in total| do we have| are left)?\?"#
            let intro = "(?:" + request + " )?(?:i counted |we counted |i have |we have |i've got |we've got |there are )?"
            let ending = #"\.(?: "# + request + ")?"
            func sameTarget(_ m:NSTextCheckingResult, _ noun:String) -> Bool {
                let targets = [field(m,1),field(m,m.numberOfRanges-1)].filter { !$0.isEmpty }
                return targets == [noun]
            }
            let group = #"(cases|boxes|packs|cartons|crates|trays)"#
            let stock = intro + #"([0-9]+) (full|sealed) "# + group + #" of ([0-9]+) "# + item
            if s.contains("open ") {
                // Subtract the open pack only when the rest are explicitly full.
                if let m = try full(intro + #"([0-9]+) "# + group + #" of ([0-9]+) "# + item +
                    #"\. one(?: of them)? is open with ([0-9]+) (?:\5 )?left\. (?:the rest|the others) are full"# + ending),
                    sameTarget(m,field(m,5)) {
                    return .init(kind:.openIncluded,match:m,groups:[2,4,6],unit:field(m,5))
                }
                let single = #"(case|box|pack|carton|crate|tray)"#
                if let m = try full(stock + #" (?:plus|and) (?:an|one) open "# + single +
                    #" (?:with|containing) ([0-9]+) ([a-z]+) (?:left|remaining)"# + ending) {
                    let noun = field(m,6)
                    let container = field(m,4)
                    let remainder = Int(field(m,8))
                    guard sameTarget(m,noun), field(m,7) == (container == "boxes" ? "box" : singleItem(container)),
                          field(m,9) == (remainder == 1 ? singleItem(noun) : noun) else { return nil }
                    return .init(kind:.openExtra,match:m,groups:[2,5,8],unit:noun)
                }
                if let m = try full(intro + #"(1) open "# + single + #" of ([0-9]+) "# + item +
                    #" with (?:none|nothing) left"# + ending), sameTarget(m,field(m,5)) {
                    return .init(kind:.openEmpty,match:m,groups:[2,4],unit:field(m,5))
                }
            }
            if s.contains("inside "), let m = try full(stock +
                #"\. the ([0-9]+) \6 (?:i|we) can see are inside (?:the|those) \4"# + ending),
                field(m,3) == "sealed", sameTarget(m,field(m,6)) {
                return .init(kind:.insideSealed,match:m,groups:[2,5,7],unit:field(m,6))
            }
            if let m = try full(stock + #" (?:and|plus) ([0-9]+) (?:loose \6|singles)"# + ending),
               sameTarget(m,field(m,6)) {
                return .init(kind:.produce,match:m,groups:[2,5,7],unit:field(m,6))
            }
        }
        if let reading = try pairedFacts(s) { return reading }
        if s.hasPrefix("of our "), let m = try full(#"of our ([0-9]+) "# + item +
            #", (?:we|i) sold ([0-9]+)(?: of them)?\. (?:nothing else changed|no other changes)\. (?:what's left|how many \2 remain|how many are left)\?"#) {
            return .init(kind:.sale,match:m,groups:[1,3],unit:field(m,2))
        }
        // Added stock is a movement. "Restocked to" would instead be a target.
        if s.contains("restocked "), let m = try full(#"(?:we|i) had ([0-9]+) "# + item +
            #" left\. (?:we|i) restocked ([0-9]+) \2\. how many (?:\2 )?(?:are here now|do we have now|are there now)\?"#) {
            return .init(kind:.restock,match:m,groups:[1,3],unit:field(m,2))
        }
        if s.contains("full pack"), let m = try full(#"(?:we|i) counted ([0-9]+) packs with ([0-9]+) "# + item +
            #" (?:in each|each) and ([0-9]+) loose \3\. "# + count +
            #" full (pack belongs|packs belong) to (?:our supplier|the vendor|another shop)\. (?:everything else is ours|we own the rest)\. how many \3 do we own\?"#),
           let excluded = Int(field(m,5)) ?? smallCounts[field(m,5)],
           (excluded == 1) == (field(m,6) == "pack belongs") {
            return .init(kind:.ownedPacks,match:m,groups:[1,2,4,5],unit:field(m,3))
        }
        // Each short question refers only to the one named item and event.
        if s.contains("sold "), let m = try full(#"(?:(?:we|i) )?(?:started|began|opened)(?: the day| the shift)? with ([0-9]+) "# + item +
            #"(?:,| and|\. (?:we|i)) sold ([0-9]+)(?: of them| \2)?\. (?:what(?:'s| is) (?:my|our|the) count now|how many (?:\2 )?(?:remain|are left)(?: now)?)\?"#) {
            return .init(kind:.sale,match:m,groups:[1,3],unit:field(m,2))
        }
        if s.contains("$"), s.contains("in cents") {
            let money = #"\$([0-9]+(?:\.[0-9]{1,2})?)"#
            let purchase = #"([0-9]+) (?:identical )?(boxes|trays|cases|cartons|packs|bottles|jars|units)"#
            let target = #"\. (?:what's|what is) (?:that|the cost|the price) per ([a-z]+) in cents\?"#
            for first in [true,false] {
                let clause = first ? money + " for " + purchase : purchase + " for " + money + " total"
                if let m = try full(#"(?:we|i) "# + (first ? "paid " : "bought ") + clause + target) {
                    let plural = field(m,first ? 3 : 2)
                    guard field(m,4) == (plural == "boxes" ? "box" : singleItem(plural)) else { return nil }
                    return .init(kind:.pricePerItem(totalFirst:first),match:m,groups:first ? [1,2] : [1,3],unit:"cents")
                }
            }
        }
        if s.contains(" of the "), let m = try full(#"([0-9]+) of the ([0-9]+) "# + item +
            #"(?: here| in stock| on hand)? (?:belong to|are owned by) (?:our repair customer|a customer|a client|the vendor|a supplier|another store)\. (?:we own (?:all the others|the rest)|the rest are ours)\. how many (?:\3 )?(?:are ours|do we own)\?"#) {
            return .init(kind:.shareFirst,match:m,groups:[1,2],unit:field(m,3))
        }
        if s.contains("empty "), let m = try full(#"the empty (pan|bowl|tub|basket|tray|crate|box|bag) weighs ([0-9]+) g\. with the (food|fruit|soup|rice|flour|apples|lemons|tomatoes|grapes|berries)(?:,)? (?:it's|it weighs|the \1 weighs) ([0-9]+(?:\.[0-9]{1,3})?) kg\. (?:what's|what is) the net weight of the \3 in grams\?"#) {
            return .init(kind:.tareFirst,match:m,groups:[2,4],unit:"g")
        }
        if s.contains(" loose "), let m = try full(#"the (fruit counter|deli|counter|display|stand) has ([0-9]+) (?:trays|bins|baskets|boxes)\. (?:between them there(?:'s| are)|together they hold|between them they hold) ([0-9]+) "# + item + #",? plus (?:another )?([0-9]+) loose on the (counter|display|stand)\. (?:what's (?:our|the) ([a-z]+) count|how many \4 altogether)\?"#) {
            let area = field(m,1)
            guard area == field(m,6) || (["fruit counter","deli"].contains(area) && field(m,6)=="counter"),
                  field(m,7).isEmpty || field(m,7)==singleItem(field(m,4)) else { return nil }
            return .init(kind:.combinedContents,match:m,groups:[2,3,5],unit:field(m,4))
        }
        if s.contains(" kg"), let m = try full(#"(?:with|including) the (basket|crate|tub|bag|tray|box|bowl), (?:my|the|our) "# + item + #" weigh ([0-9]+(?:\.[0-9]{1,3})?) kg\. the (?:empty \1|\1 alone) weighs ([0-9]+) g\. how many grams of \2 (?:have i got|do we have|are there)\?"#) {
            return .init(kind:.kgNet,match:m,groups:[3,4],unit:"g")
        }
        if s.contains("sold "), let m = try full(#"(?:our|the) (shelf|rack|display|stand) (?:had|held) ([0-9]+) "# + item + #"\. (?:we|i) (?:marked down|discounted) ([0-9]+) and sold (?:those same ([0-9]+)|all ([0-9]+) of those)\. how many \3 (?:are left|remain) on the \1\?"#) {
            return .init(kind:.markdown,match:m,groups:[2,4,field(m,5).isEmpty ? 6 : 5],unit:field(m,3))
        }
        if s.contains(" ml "), let m = try full(#"(?:the kitchen has|we have|i have) ([0-9]+) ml of (?:sauce|soup|coffee|juice|milk|syrup|broth|water)\. (?:keep ([0-9]+) ml back|set aside ([0-9]+) ml) for (?:staff|later)\. how many (?:full|whole) ([0-9]+) ml (portions|servings|pours|shots) (?:can go to customers|can we sell|can we serve)\?"#) {
            return .init(kind:.reservedPortions,match:m,groups:[1,field(m,2).isEmpty ? 3 : 2,4],unit:field(m,5))
        }
        if s.contains("staff ate"), let m = try full(#"we (?:made|baked|prepared) ([0-9]+) (rolls|sandwiches|muffins|bagels|cookies|pies|buns|wraps|loaves)\. staff ate ([0-9]+), we sold ([0-9]+),? and the (?:other|remaining|last) ([0-9]+) (?:went in the trash|were tossed|were discarded)\. how many \2 (?:remain|are left) from that (?:batch|bake)\?"#) {
            return .init(kind:.batch,match:m,groups:[1,3,4,5],unit:field(m,2))
        }
        if s.hasPrefix("how many "), let m = try full("how many " + item + #" (?:do we have|are left|remain)(?: now)?\? (?:we|i) (?:started|began|opened) with ([0-9]+) \1 and sold ([0-9]+)(?: \1)?\."#) {
            return .init(kind:.sale,match:m,groups:[2,3],unit:field(m,1))
        }
        if s.contains("duplicate scan"), let m = try full(#"we (?:started|opened|began) with ([0-9]+) "# + item + #"\. (?:i|we) (?:rang up|scanned) ([0-9]+) but (one|[0-9]+) (was a duplicate scan|were duplicate scans)\. only ([0-9]+) \2 left the (?:shop|store)\. how many \2 (?:remain|are left)\?"#),
           (["one","1"].contains(field(m,4))) == (field(m,5) == "was a duplicate scan") {
            return .init(kind:.correctedScan,match:m,groups:[1,3,4,6],unit:field(m,2))
        }
        if s.contains("$"), let m = try full(#"(?:i|we) (?:bought|purchased) ([0-9]+) (cases|boxes|cartons|packs|trays|units) (?:for|at) \$([0-9]+(?:\.[0-9]{1,2})?) each\. no tax or (?:freight|shipping)\. what did the \2 cost(?: altogether)? in dollars\?"#) {
            return .init(kind:.purchase,match:m,groups:[1,3],unit:"dollars")
        }
        if s.contains("including"), let m = try full(#"(?:there are|we have) ([0-9]+) "# + item + #" in our (?:warehouse|stockroom|store|shop),? including ([0-9]+) (?:belonging to|owned by) (?:a client|a supplier|a customer|another store|the vendor)\. (?:we own the rest|the rest are ours)\. how many \2 (?:do we own|belong to us)\?"#) {
            return .init(kind:.owned,match:m,groups:[1,3],unit:field(m,2))
        }
        // The container count is context only when the contents are a
        // combined count. Require an explicit rate or a whole-lot phrase.
        if s.contains(" loose ") {
            let prefix = #"(?:i counted |we counted |we have |there are )?([0-9]+) (?:sealed |unopened |full )?(boxes|trays|cases|cartons|packs) (?:with|of) ([0-9]+) ("# + countedProducts + #"|markers|tarts) "#
            let suffix = #",? (?:plus|and) ([0-9]+) loose \4\. how many \4(?: altogether| in total| do we have)?\?"#
            if let m = try full(prefix + #"(?:in each|each|apiece)"# + suffix) {
                return .init(kind:.produce,match:m,groups:[1,3,5],unit:field(m,4))
            }
            if let m = try full(prefix + #"(?:total |in total )?across all (?:the |those )?\2"# + suffix) {
                return .init(kind:.combinedContents,match:m,groups:[1,3,5],unit:field(m,4))
            }
        }
        if s.contains(". all "), let m = try full(#"(?:our|the) (?:pastry|bakery|bread) (?:rack|stand|display|shelf|tray) (?:started|opened) with ([0-9]+) (tarts|muffins|bagels|buns|pies|pastries|cookies|rolls|loaves|donuts|doughnuts)\. all ([0-9]+) (?:were sold|sold|were removed)\. how many \2 (?:remain|are left)\?"#) {
            return .init(kind:.empty,match:m,groups:[1,3],unit:field(m,2))
        }
        // Bind a deduction to the very same container and product.
        if s.contains("weigh "), let m = try full(#"the (pears|apples|onions|potatoes|peaches|grapes|carrots|berries) and their (tub|tray|basket|crate|bag|bowl|box) weigh ([0-9]+) g (?:together|combined)\. (?:take off|subtract|deduct) ([0-9]+) g for the \2\. how many grams of \1 (?:are there|do we have)\?"#) {
            return .init(kind:.net,match:m,groups:[3,4],unit:"g")
        }
        if s.contains(" ml "), let m = try full(#"(?:there are|we have|i have) ([0-9]+) ml of (?:coffee|milk|syrup|oil|broth|juice|water|stock|wine|sauce)(?: left)?\. at ([0-9]+) ml (?:a|per) (shot|pour|serving|portion), how many (?:complete|full|whole) \3s (?:is that|can we make|can i get)\?"#) {
            return .init(kind:.stockFirst,match:m,groups:[1,2],unit:field(m,3)+"s")
        }
        // Only exclude explicitly full bottles. A partial bottle with unclear
        // ownership or another equally full bottle is outside this rule.
        if s.contains("full bottle"), let m = try full(count +
            #" full ([0-9]+) ml bottles (?:plus|and) ([0-9]+) ml in another bottle\. "# + count +
            #" full (bottle belongs|bottles belong) to (?:catering|the supplier|the vendor|another store)\. how many ml are ours if (?:everything else is ours|we own the rest)\?"#) {
            let excluded = field(m,4)
            guard let number = Int(excluded) ?? smallCounts[excluded],
                  (number == 1) == (field(m,5) == "bottle belongs") else { return nil }
            return .init(kind:.ownedVolume,match:m,groups:[1,2,3,4],unit:"mL")
        }
        if s.contains("stocked it"), let m = try full(#"the (?:stand|rack|shelf|display) was (?:bare|empty)\. (?:i|we) stocked it with ([0-9]+) (muffins|books|cans|jars|sandwiches|bottles|bars|rolls) and sold (?:every last one|them all|all of them)\. (?:nothing else came in|we never restocked it)\. how many \2 (?:are left|remain)\?"#) {
            return .init(kind:.soldOut,match:m,groups:[1],unit:field(m,2))
        }
        if s.contains("all but"), let m = try full(#"of the ([0-9]+) (boxes|units|books|cans|jars|bottles|cartons) (?:in stock|on hand), all but ([0-9]+) are reserved\. how many \2 are (?:free|unreserved)\?"#) {
            return .init(kind:.unreserved,match:m,groups:[1,3],unit:field(m,2))
        }
        if s.contains("from that delivery"), let m = try full(#"we received ([0-9]+) (?:pallets|crates|cases) with ([0-9]+) (cartons|boxes|units|bottles|jars|cans) (?:apiece|each)\. we (?:shipped|issued) ([0-9]+) \3 from that delivery\. how many \3 from (?:it|that delivery) (?:are still here|remain|are left)\?"#) {
            return .init(kind:.delivery,match:m,groups:[1,2,4],unit:field(m,3))
        }
        if s.contains(" in "), let m = try full(#"(?:(?:produce|stock) check: )?"# + count +
            #" (flat|tray|crate)s of (?:strawberries|blueberries|raspberries|tomatoes|peaches|apples|grapes), ([0-9]+) (baskets|bags|punnets|boxes) in (?:a|each) \2,? (?:and|plus) ([0-9]+) (?:single|loose) \4\. how many \4 (?:altogether|in total|do we have)\?"#) {
            return .init(kind:.produce,match:m,groups:[1,3,5],unit:field(m,4))
        }
        if s.contains("scale"), let m = try full(#"(?:the |my )?scale (?:reads|shows) ([0-9]+) g with the (blueberries|strawberries|raspberries|blackberries|apples|peaches|tomatoes|grapes) in the (bowl|tray|basket|bin)\. the empty \3 (?:is|weighs) ([0-9]+) g\. (?:what's|what is) the weight of (?:just )?the (\2|berries) in grams\?"#),
           field(m,5) == field(m,2) || field(m,2).hasSuffix("berries") {
            return .init(kind:.net,match:m,groups:[1,4],unit:"g")
        }
        if s.contains(" ml "), let m = try full(#"how many (?:full|whole) ([0-9]+) ml (pours|servings|portions|shots) can (?:i|we) (?:get|make) from ([0-9]+) ml of (?:syrup|juice|milk|oil|water|sauce|stock|broth|wine|coffee)\?"#) {
            return .init(kind:.servings,match:m,groups:[1,3],unit:field(m,2))
        }
        if s.contains(" ml "), let m = try full(count +
            #" full ([0-9]+) ml bottles (?:and|plus) ([0-9]+) ml in (?:another bottle|a (second|third|fourth|fifth|sixth|seventh|eighth|ninth|tenth|eleventh|twelfth)(?: bottle)?)\. how many ml(?: of (?:juice|syrup|milk|wine|water|oil))? (?:do (?:i|we) have|altogether|in total)\?"#) {
            return .init(kind:.volume(field(m,4)),match:m,groups:[1,2,3],unit:"mL")
        }
        if s.contains("sold all"), let m = try full(#"(?:we|i) put ([0-9]+) ((?:(?:snack|cereal|protein) )?(bars)|books|cans|bottles|jars|sandwiches) in the display(?: this morning)?\. it was empty before that\. (?:we|i) sold all ([0-9]+) and (?:never refilled|didn't restock) it\. how many (?:\2|\3) are on display\?"#) {
            return .init(kind:.empty,match:m,groups:[1,4],unit:field(m,3).isEmpty ? field(m,2) : "bars")
        }
        if s.contains("unreserved"), let m = try full(#"(every one of the|all) ([0-9]+) (units|bottles|cans|jars|books|boxes) on hand (is|are) reserved\. how many unreserved \3 (?:are left|remain)\?"#),
           (field(m,1) == "all") == (field(m,4) == "are") {
            return .init(kind:.reserved,match:m,groups:[2],unit:field(m,3))
        }
        return nil
    }
}

extension InventorySolver {
    // Parse the requested quantity separately. Only a complete, compatible
    // fact pair may answer it. Never move or renumber the source quantities.
    private enum CountGoal {
        case remaining(item:String, time:String)
        case cost(single:String)
        case weight(contents:String)
        case ownership(item:String, supplier:Bool)
    }

    private static func pairedFacts(_ s:String) throws -> LotRequest? {
        guard s.utf8.count <= 500, s.filter({ $0 == "?" }).count == 1,
              s.contains("sold ") || s.contains("invoice") || s.contains("tare ") ||
              s.contains("all in for ") || s.contains("without the ") ||
              s.contains("owns the rest") || s.contains("own the rest") else { return nil }
        let ns = s as NSString
        let all = NSRange(location:0,length:ns.length)
        let question: NSRange, body: NSRange
        if s.hasSuffix("?") {
            let split = ns.range(of:". ",options:.backwards)
            guard split.location != NSNotFound else { return nil }
            body = NSRange(location:0,length:split.location)
            question = NSRange(location:NSMaxRange(split),length:ns.length-NSMaxRange(split)-1)
        } else {
            let split = ns.range(of:"? ")
            guard split.location != NSNotFound, s.hasSuffix(".") else { return nil }
            question = NSRange(location:0,length:split.location)
            body = NSRange(location:NSMaxRange(split),length:ns.length-NSMaxRange(split)-1)
        }
        guard body.length > 0, question.length > 0, NSMaxRange(body) <= NSMaxRange(all) else { return nil }
        func match(_ pattern:String, _ region:NSRange) throws -> NSTextCheckingResult? {
            let re = try NSRegularExpression(pattern:"(?:" + pattern + ")$")
            guard let m = re.firstMatch(in:s,options:.anchored,range:region), m.range == region else { return nil }
            return m
        }
        func field(_ m:NSTextCheckingResult, _ i:Int) -> String {
            let r = m.range(at:i)
            return r.location == NSNotFound ? "" : ns.substring(with:r)
        }

        // Item names come from a closed vocabulary or must agree literally
        // with the sole product in the evidence. A question may not add facts.
        let target:CountGoal
        let requested = try match(#"(?:please |can you tell me )?(.+)"#,question)
        guard let q = requested?.range(at:1) else { return nil }
        if let m = try match(#"what (?:was|is) left at (close|closing|noon|lunch)"#,q) {
            target = .remaining(item:"",time:field(m,1))
        } else if try match(#"how many cents did (?:each one|each|they each) cost"#,q) != nil {
            target = .cost(single:"")
        } else if let m = try match(#"what (?:the |our )?(milk|juice|rice|flour|soup|water|fruit) weighs without the (jug|tub|tray|basket|pan|bowl|box|bottle) in grams"#,q) {
            let vessel = field(m,2)
            let gross = "(?:the )?full " + vessel + #" weighs ([0-9]+(?:\.[0-9]{1,3})?) kg"#
            let tare = "(?:the )?empty " + vessel + #" weighs ([0-9]+) g"#
            for first in [true,false] {
                let pair = (first ? gross : tare) + #"(?: and |\. )"# + (first ? tare : gross)
                if let f = try match(pair,body) {
                    return .init(kind:first ? .kgNet : .tareFirst,match:f,groups:[1,2],unit:"g")
                }
            }
            return nil
        } else if let m = try match(#"how many ([a-z]+) (?:were left|are left|remain|remained)(?: at (lunch|noon|close|closing))?"#,q) {
            target = .remaining(item:field(m,1),time:field(m,2))
        } else if let m = try match(#"(?:what was|what is|what's) (?:the (?:price|cost) of one|the (?:price|cost) per|that per) ([a-z]+) in cents"#,q) {
            target = .cost(single:field(m,1))
        } else if let m = try match(#"(?:what's|what is) the (?:net )?([a-z]+) weight in grams if it only contains \1"#,q) {
            target = .weight(contents:field(m,1))
        } else if let m = try match(#"how many(?: ([a-z]+))? (belong to the supplier|are the supplier's|are ours|do we own)"#,q) {
            target = .ownership(item:field(m,1),supplier:field(m,2).contains("supplier"))
        } else { return nil }

        switch target {
        case .remaining(let item,let time):
            if !time.isEmpty {
                let cutoff = ["close","closing"].contains(time) ? "(?:close|closing)" : time
                let opened = #"(?:we |i )?(?:came in to|started with|opened with) ([0-9]+) ("# + countedProducts + #")(?: this morning)?\. "#
                let sales = "by " + cutoff + #",? (?:we|i)(?:'d| had)? sold ([0-9]+)(?: \2)?\. (?:nothing else moved|no other changes)"#
                if let m = try match(opened + sales,body), item.isEmpty || field(m,2) == item {
                    return .init(kind:.sale,match:m,groups:[1,3],unit:field(m,2))
                }
            }
            guard countedProducts.split(separator:"|").contains(Substring(item)) else { return nil }
            let timing = time.isEmpty ? "" : "by " + time + ",? "
            let sold = #"(?:(?:we|i)(?:'d| had)? )?sold ([0-9]+) "# + item
            let start = #"(?:out of|from) the ([0-9]+) (?:we|i) (?:started|opened|began) with"#
            let unchanged = #"(?:\. no other changes)?"#
            if let m = try match(timing + sold + " " + start + unchanged,body) {
                return .init(kind:.soldFirst,match:m,groups:[1,2],unit:item)
            }
            let opening = #"(?:(?:we|i) )?(?:started|opened|began) with ([0-9]+) "# + item
            if let m = try match(opening + #"(?:\. |, | and )"# + timing + sold + unchanged,body) {
                return .init(kind:.sale,match:m,groups:[1,2],unit:item)
            }
        case .cost(let single):
            let quantityWord = "(?:[0-9]+|" + smallCounts.keys.sorted().joined(separator:"|") + ")"
            if let m = try match(#"(?:it was|we paid|i paid) \$([0-9]+(?:\.[0-9]{1,2})?) all in for ("# + quantityWord + #") identical (trays|cases|boxes|cartons|jars|bottles|packs|units)"#,body) {
                let plural = field(m,3)
                guard single.isEmpty || single == (plural == "boxes" ? "box" : singleItem(plural)) else { return nil }
                return .init(kind:.pricePerItem(totalFirst:true),match:m,groups:[1,2],unit:"cents")
            }
            guard ["box","carton","tray","case","pack","bottle","jar","unit"].contains(single) else { return nil }
            let plural = single == "box" ? "boxes" : single + "s"
            let money = #"\$([0-9]+(?:\.[0-9]{1,2})?)"#
            let quantity = #"([0-9]+) identical "# + plural
            let invoice = #"(?:the|our|my) invoice "#
            let exclusive = #"(?:, nothing else on it|, nothing else| and nothing else)"#
            for first in [true,false] {
                let line = first ? "(?:was|totaled) " + money + " for " + quantity
                                 : "for " + quantity + " (?:was|totaled) " + money
                if let m = try match(invoice + line + exclusive,body) {
                    return .init(kind:.pricePerItem(totalFirst:first),match:m,groups:[1,2],unit:"cents")
                }
            }
        case .weight(let contents):
            guard ["fruit","food","rice","soup","flour","berries","milk","juice"].contains(contents) else { return nil }
            let vessel = "(pan|basket|tub|tray|bag|crate|bowl|box)"
            let kg = #"([0-9]+(?:\.[0-9]{1,3})?) kg"#
            let grams = #"([0-9]+) g"#
            let connector = #"(?: and |\. )"#
            if let m = try match("the loaded " + vessel + " (?:is|weighs) " + kg + connector + "its tare is " + grams,body) {
                return .init(kind:.kgNet,match:m,groups:[2,3],unit:"g")
            }
            if let m = try match("the " + vessel + " tare is " + grams + connector + #"the loaded \1 (?:is|weighs) "# + kg,body) {
                return .init(kind:.tareFirst,match:m,groups:[2,3],unit:"g")
            }
        case .ownership(let requestedItem,let supplier):
            let total = #"(?:there are|we have) ([0-9]+) ("# + countedProducts + #")(?: on the shelf| in stock| on hand| in the warehouse)"#
            for statedSupplier in [false,true] {
                let split = !statedSupplier ? #"we own ([0-9]+) and (?:our|the) supplier owns the rest"#
                                 : #"(?:our|the) supplier owns ([0-9]+) and we own the rest"#
                if let m = try match(total + #"(?:\. |, )"# + split,body),
                   requestedItem.isEmpty || requestedItem == field(m,2) {
                    return .init(kind:.ownership(askSupplier:supplier,statedSupplier:statedSupplier),
                                 match:m,groups:[1,3],unit:field(m,2))
                }
            }
        }
        return nil
    }
}

// A stock question has one request, one item and a sequence of complete
// clauses. Each clause binds to its own words and original UTF-16 offsets.
// Reordering clauses never changes a receipt into a starting balance.
extension InventorySolver {
    struct Activity {
        enum Role: String {
            case opening, received, sold, issued, donated, discarded, transferredOut
            case physical, allocated, containerCount, packSize
        }
        struct Entry {
            let role: Role
            let span: NSRange
            let value: Int
            let correction: Bool
        }
        let item: String
        let available: Bool
        let entries: [Entry]

        var mustEmpty = false
        var sellThrough = false
        var operation: String {
            if sellThrough { return "sellThrough" }
            return entries.contains(where: { $0.role == .allocated }) ? "hold" : "balance"
        }
        static let words = Set(serviceItems.split(separator:"|").map(String.init)).union(counterNouns)
        static let quantity = "(?:[0-9]+|" + smallCounts.keys.sorted().joined(separator:"|") + ")"
        // Lexical routing only. Selecting this vocabulary authorizes no calculation.
        static func cue(_ source: String) -> Bool {
            // The all-held grammar binds "every one of the" as a quantifier.
            // It owns unreserved targets, including their quantity indexing.
            guard !source.contains(" unreserved ") else { return false }
            return source.range(of:#"\b(?:started|began|opened|opening|had|baked|made|prepped|prepared|sold|shipped|received|served|used|tossed|discarded|at the start|on hand|in stock|reserved|allocated|holding|set aside|comped|donated|threw out|rang up|sent out|gave away|cooked|grilled|roasted|brewed|sale of|went bad|wasted|issued|delivered|arrived)\b"#,options:.regularExpression) != nil
        }

        // A direction is supported only when it touches its own quantity.
        // Passive language has different semantics, e.g. "we shipped" versus
        // "we were shipped". There is no free-text noun or connector slot.
        static let actions: [(Role,String,String)] = [
            (.opening,"started with|started the day with|began with|opened with|had|baked|prepared|made|prepped",
             "at opening|at open|to start|at the start|to begin with"),
            (.received,"received|took in|got in|checked in|unloaded","came in|arrived|were delivered|were received"),
            (.sold,"sold|rang up","sold|were sold|went through the register"),
            (.issued,"used|served|issued","were used|were served|went to staff"),
            (.donated,"gave away|donated","were given away|were donated"),
            (.discarded,"tossed|binned|discarded|scrapped|wrote off|threw away|threw out",
             "went bad|spoiled|were tossed|got tossed|were discarded|were scrapped|broke"),
            (.transferredOut,"shipped|sent out|shipped out","went out for delivery")
        ]
        static func read(_ source:String, proposed:[String]? = nil) -> Activity? {
            // Choose the same reading with and without a proposal. A failed
            // role check must never select a different interpretation.
            if let existing = compact(source, proposed:nil) {
                guard proposed != nil else { return existing }
                return compact(source, proposed:proposed)
            }
            return spokenFlow(source,proposed:proposed)
        }

        private static func compact(_ source:String, proposed:[String]?) -> Activity? {
            guard source.utf8.count <= 500, source.contains("?"), cue(source),
                  source.range(of:#"[^a-z0-9' ,.;:?]|[.,:;][^ ]|[0-9][a-z]|[a-z][0-9]"#,options:.regularExpression) == nil else { return nil }
            let ns = source as NSString
            func match(_ pattern:String,_ range:NSRange) -> NSTextCheckingResult? {
                guard let re = try? NSRegularExpression(pattern:pattern),
                      let m = re.firstMatch(in:source,options:[.anchored],range:range),
                      m.range == range else { return nil }
                return m
            }
            func literal(_ m:NSTextCheckingResult,_ i:Int) -> String {
                let r = m.range(at:i)
                return r.location == NSNotFound ? "" : ns.substring(with:r)
            }
            // Split the request once. Keep its original position and reject
            // repeated questions, hypotheticals and scope in the target.
            let marks = source.indices.filter { source[$0] == "?" }
            guard marks.count == 1, let mark = marks.first else { return nil }
            let request: NSRange, facts: NSRange
            if mark != source.index(before:source.endIndex) {
                let end = source.index(after:mark)
                guard source[end] == " " else { return nil }
                request = NSRange(source.startIndex..<mark,in:source)
                let last = source.last == "." ? source.index(before:source.endIndex) : source.endIndex
                let start = source.index(after:end)
                guard start < last else { return nil }
                facts = NSRange(start..<last,in:source)
            } else {
                guard let boundary = source.range(of:#"[.,;] +(?=(?:(?:can|could) you (?:tell me )?|please )?(?:how many|what's|what is|what do)\b)"#,options:.regularExpression) else { return nil }
                request = NSRange(boundary.upperBound..<mark,in:source)
                facts = NSRange(source.startIndex..<boundary.lowerBound,in:source)
            }
            let ask = ns.substring(with:request).replacingOccurrences(
                of:#"^(?:(?:can|could) you (?:tell me )?|please )"#,with:"",options:.regularExpression)
            var item: String?
            func bind(_ noun:String) -> Bool {
                if noun.isEmpty { return true }
                guard words.contains(noun), item == nil || item == noun else { return false }
                item = noun
                return true
            }
            let sell = ["can we sell","can i sell","are available","are available to sell","are available to pick","can we pick","are free to sell"]
            let count = ["are left","are there","do we have","have we got","do we have left","are on hand","remain","are physically here","are still here","are left in stock","should be left"]
            let question = ask.hasSuffix(" now") ? String(ask.dropLast(4)) : ask
            var available = false
            if question.hasPrefix("how many ") {
                var tail = String(question.dropFirst("how many ".count))
                if let first = tail.split(separator:" ").first, words.contains(String(first)) {
                    guard bind(String(first)) else { return nil }
                    tail = String(tail.dropFirst(first.count)).trimmingCharacters(in:.whitespaces)
                }
                guard sell.contains(tail) || count.contains(tail) || tail.isEmpty else { return nil }
                available = sell.contains(tail)
            } else if ["what's available","what is available","what's available to sell"].contains(question) {
                available = true
            } else if !["what's left","what is left","what do we have","what do we have left","what's my count",
                        "what's our count","what's the count","what is the count","what's on hand","what's still on hand"].contains(question) {
                return nil
            }
            var body = facts
            let text = ns.substring(with:facts)
            if let colon = text.firstIndex(of:":") {
                let title = String(text[..<colon])
                guard bind(title), !title.isEmpty, text.hasPrefix(title+": ") else { return nil }
                let size = title.utf16.count + 2
                body.location += size
                body.length -= size
            }
            // Only an immediate correction can keep the prior role. Keep both
            // spans in evidence. Each uncorrected role must occur just once.
            let separator = #"(?:[,.;] +(?:(?:and then|and|then) +)?| +(?:and then|and|then) +)"#
            guard let separators = try? NSRegularExpression(pattern:separator) else { return nil }
            var clauses: [NSRange] = []
            var next = body.location
            for m in separators.matches(in:source,range:body) {
                guard next < m.range.location else { return nil }
                clauses.append(NSRange(location:next,length:m.range.location-next))
                next = NSMaxRange(m.range)
            }
            guard next < NSMaxRange(body) else { return nil }
            clauses.append(NSRange(location:next,length:NSMaxRange(body)-next))
            guard (2...7).contains(clauses.count) else { return nil }
            var entries: [Entry] = []
            var seen = Set<Role>()
            func add(_ role:Role,_ m:NSTextCheckingResult,_ i:Int,_ noun:String,correct:Bool = false) -> Bool {
                let raw = literal(m,i)
                guard let value = Int(raw) ?? smallCounts[raw], (0...1_000_000).contains(value),
                      bind(noun), correct || seen.insert(role).inserted else { return false }
                if let proposed {
                    let id = entries.count
                    let label = "q\(id):" + role.rawValue + (correct ? ":replaceValue=q\(id-1)" : "")
                    guard proposed.indices.contains(id), proposed[id] == label else { return false }
                }
                entries.append(.init(role:role,span:m.range(at:i),value:value,correction:correct))
                return true
            }
            let amount = "(" + quantity + ")"
            let units = "(?: (" + serviceItems + "))?"
            let subject = #"(?:(?:we|i) )?"#
            var correcting = false
            for (i,r) in clauses.enumerated() {
                let part = ns.substring(with:r)
                if ["sorry","make that","i mean"].contains(part) {
                    guard !correcting else { return nil }
                    correcting = true
                    continue
                }
                if correcting || part.hasPrefix("sorry ") || part.hasPrefix("make that ") || part.hasPrefix("i mean ") {
                    guard let prev = entries.last, !prev.correction, !entries.contains(where: \.correction),
                          [.received,.sold,.issued,.discarded].contains(prev.role),
                          let m = match((correcting ? "" : "(?:sorry|make that|i mean) ") + amount + units,r),
                          add(prev.role,m,1,literal(m,2),correct:true) else { return nil }
                    correcting = false
                    continue
                }
                if i == 0, let m = match(subject + "(?:started with|opened with|began with|had) " + amount +
                    " (?:sealed|full|unopened) (?:boxes|packs|cases|trays|crates|cartons) of " + amount + " ([a-z]+)", r) {
                    guard add(.containerCount,m,1,""), add(.packSize,m,2,literal(m,3)) else { return nil }
                    continue
                }
                if let m = match(#"(?:(?:i have|we have|i've got|we've got|there are) )?"# + amount + units + " (?:on hand|in stock)",r) {
                    guard add(.physical,m,1,literal(m,2)) else { return nil }
                    continue
                }
                if let m = match(amount + units + " (?:are )?(?:allocated|reserved|on hold|held for orders)",r)
                    ?? match(subject + "set " + amount + units + " aside",r)
                    ?? match(#"(?:we're|we are|i'm) holding "# + amount + units + " for orders",r) {
                    guard add(.allocated,m,1,literal(m,2)) else { return nil }
                    continue
                }
                if i == 0, let m = match(#"(?:at the start |at opening )?(?:we|i) had "# + amount + units + " in stock",r) {
                    guard add(.opening,m,1,literal(m,2)) else { return nil }
                    continue
                }
                if let m = match(subject + "(?:got|received|took in) " + amount + " more" + units,r) {
                    guard add(.received,m,1,literal(m,2)) else { return nil }
                    continue
                }
                var consumed = false
                for (role,verb,passive) in actions where (role == .opening) == (i == 0) {
                    let prefix = role == .opening ? "(?:(?:at the start|at opening) )?" + subject : subject
                    let article = role == .opening ? "(?:there were )?" : ""
                    guard let m = match(prefix + "(?:" + verb + ") " + amount + units,r)
                        ?? match(article + amount + units + " (?:" + passive + ")",r) else { continue }
                    guard add(role,m,1,literal(m,2)) else { return nil }
                    consumed = true
                    break
                }
                guard consumed else { return nil }
            }
            // The named item can come from the request, heading or clauses.
            // Every other noun must agree. Bare "what's left" is ambiguous
            // when held stock is involved.
            guard let item, !correcting else { return nil }
            if seen.contains(.physical) || seen.contains(.allocated) {
                guard seen == [.physical,.allocated], entries.count == 2,
                      available || question.hasSuffix("on hand") || question.hasSuffix("physically here") else { return nil }
            } else {
                // Serving a sold item can describe the same removal twice.
                guard !(seen.contains(.sold) && (source.contains("served") || seen.contains(.transferredOut))),
                      !available, seen.contains(.opening) || seen.contains(.packSize),
                      !seen.isDisjoint(with:[.received,.sold,.issued,.donated,.discarded,.transferredOut]) else { return nil }
            }
            if let proposed, entries.count != proposed.count { return nil }
            return Activity(item:item,available:available,entries:entries)
        }

        func result() throws -> InventoryMath.Result {
            var stock: Int?, held: Int?, containers: Int?
            var steps: [String] = []
            let invalid = InventoryMath.Problem.invalid("Reconcile the stock and movement quantities in order.")
            for (i,entry) in entries.enumerated() where !entry.correction {
                let corrected = i+1 < entries.count && entries[i+1].correction
                let n = corrected ? entries[i+1].value : entry.value
                let op: InventoryMath.Operation
                switch entry.role {
                case .physical, .opening: stock = n; continue
                case .allocated: held = n; continue
                case .containerCount: containers = n; continue
                case .packSize:
                    guard let containers, containers > 0 else { throw invalid }
                    op = .packed(containers:containers,size:n,loose:0)
                case .sold, .issued, .donated, .discarded, .transferredOut, .received:
                    guard let stock else { throw invalid }
                    op = entry.role == .received ? .shift(opening:stock,receipts:n,sales:0,losses:0) :
                        .exclude(total:stock,excluded:n)
                }
                let step = try InventoryMath.calculate(op)
                steps.append((corrected ? "corrected " : "") + entry.role.rawValue + " " + step.equation)
                stock = step.value
            }
            guard let stock else { throw invalid }
            guard !mustEmpty || stock == 0 else {
                throw InventoryMath.Problem.invalid("The final removal does not use up the balance. Please confirm the count.")
            }
            if sellThrough {
                guard entries.count == 2, entries[0].role == .opening, entries[1].role == .sold,
                      entries[0].value > 0 else { throw invalid }
                return try InventoryMath.soldShare(sold:entries[1].value, opening:entries[0].value)
            }
            var final = stock
            if let held {
                guard held <= stock else { throw invalid }
                if available {
                    let step = try InventoryMath.calculate(.exclude(total:stock,excluded:held))
                    steps.append("available " + step.equation)
                    final = step.value
                } else { steps.append("Physical count \(stock) includes the \(held) held.") }
            }
            return .init(value:final,equation:steps.joined(separator:" | ") + " \(item)",unit:item)
        }
    }
}

// A second way to construct the same Activity, from typed pieces of a
// spoken count. Work on original token ranges. No stop-word removal, noun
// guessing, reordering, or rewriting a qualifier away to fit another plan.
extension InventorySolver.Activity {
    static let counterNouns = Set("""
    carrots cabbages peaches plums onions avocados potatoes mangos mangoes berries oranges watermelons bananas salads
    eggs chickens sausages steaks ribeyes chops wings patties fillets ribs roasts hotdogs taquitos burritos
    tacos enchiladas tamales quesadillas empanadas corndogs subs
    croissants brownies pancakes cookies buns biscuits burgers hotcakes wraps toasties bagels donuts meals drinks
    cups bowls plates servings portions shots waters juices lattes beers smoothies
    cables adapters switches fuses fans pumps motors bearings valves plugs cards toys dresses jackets shoes belts
    hats caps mugs glasses vases posters brushes baskets mats lamps scarves tubes pouches packets soaps candles
    """.split(whereSeparator: \.isWhitespace).map(String.init))

    static let ones = ["zero","one","two","three","four","five","six","seven","eight","nine"]
    static let teens = ["ten","eleven","twelve","thirteen","fourteen","fifteen","sixteen","seventeen","eighteen","nineteen"]
    static let tens = ["twenty","thirty","forty","fifty","sixty","seventy","eighty","ninety"]
    static let numberPattern = "(?:" + tens.joined(separator:"|") + ")(?:[ -](?:" +
        ones.dropFirst().joined(separator:"|") + "))?|" + (ones + teens).joined(separator:"|")

    static func integer(_ text:String) -> Int? {
        if text.first?.isNumber == true, text.allSatisfy({ $0.isASCII && $0.isNumber }) { return Int(text) }
        if let i = (ones + teens).firstIndex(of:text) { return i }
        let parts = text.split(omittingEmptySubsequences:false,whereSeparator:{ $0 == "-" || $0 == " " })
        guard (1...2).contains(parts.count), let i = tens.firstIndex(of:String(parts[0])) else { return nil }
        if parts.count == 1 { return (i+2)*10 }
        guard let j = ones.firstIndex(of:String(parts[1])), j > 0 else { return nil }
        return (i+2)*10 + j
    }

    private static let headings: [String:String] = {
        var result = [String:String]()
        for item in words.sorted() { result[InventorySolver.singleItem(item)] = item }
        return result
    }()

    private struct Token {
        let word:String
        let range:NSRange
    }

    // Only advancing the cursor consumes evidence. Require an exact end,
    // including punctuation, on every successful interpretation.
    private struct Cursor {
        let tokens:[Token]
        var index = 0
        var head:String { index < tokens.count ? tokens[index].word : "" }
        var done:Bool { index == tokens.count }

        @discardableResult mutating func take(_ alternatives:String...) -> String? {
            for phrase in alternatives {
                let words = phrase.split(separator:" ")
                guard !words.isEmpty, index + words.count <= tokens.count,
                      words.indices.allSatisfy({ tokens[index+$0].word == words[$0] }) else { continue }
                index += words.count
                return phrase
            }
            return nil
        }

        mutating func amount(_ source:NSString) -> (Int,NSRange)? {
            guard !done else { return nil }
            let start = tokens[index].range
            if tens.contains(head), index+1 < tokens.count,
               ones.dropFirst().contains(tokens[index+1].word) { index += 1 }
            let span = NSUnionRange(start,tokens[index].range)
            guard let value = integer(source.substring(with:span)), value <= 1_000_000 else { return nil }
            index += 1
            return (value,span)
        }

        mutating func item() -> String? {
            let saved = index
            let qualifier = take("red","green","yellow","blue","black","white","large","small","medium",
                                 "grilled","baked","roast","roasted","rotisserie","chicken","beef","fish",
                                 "veggie","cheese","chocolate","plain","iced","cold","hot","fresh","pumpkin","apple","cherry")
            guard words.contains(head) else { index = saved; return nil }
            let noun = head
            index += 1
            return qualifier.map { $0 + " " + noun } ?? noun
        }

        mutating func station() -> String? {
            let saved = index
            guard take("on","in","at") != nil else { return nil }
            take("the","our")
            guard let place = take("roller grill","hot case","display case","warming tray","sales floor","front counter",
                                   "shelf","endcap","cooler","warmer","grill","rack","bin","display",
                                   "freezer","counter","tray","cart","oven","roller","case") else {
                index = saved
                return nil
            }
            return place
        }
    }

    private static func tokens(_ source:String) -> [Token]? {
        guard source.utf8.count <= 500, source.contains("?"), cue(source),
              let rx = try? NSRegularExpression(pattern:#"[a-z]+(?:'[a-z]+)?(?:-[a-z]+)?|[0-9]+|[.,;:?%-]| +"#)
        else { return nil }
        let ns = source as NSString
        var last = 0, result:[Token] = []
        for m in rx.matches(in:source,range:NSRange(location:0,length:ns.length)) {
            guard m.range.location == last else { return nil }
            let word = ns.substring(with:m.range)
            if word.first != " " {
                // Never reinterpret decimal/thousands separators as clause boundaries.
                if word.first?.isNumber == true, let prev = result.last,
                   [",","."].contains(prev.word), NSMaxRange(prev.range) == last { return nil }
                if let prev = result.last, NSMaxRange(prev.range) == last,
                   word.first?.isLetter == true || word.first?.isNumber == true {
                    // A dash can precede a named action but is never a minus
                    // sign, a numeric range, or a separator before a count.
                    guard prev.word == "-", word.first?.isLetter == true else { return nil }
                }
                result.append(.init(word:word, range:m.range))
            }
            last = NSMaxRange(m.range)
        }
        guard last == ns.length, result.count <= 100, result.filter({$0.word == "?"}).count == 1 else { return nil }
        return result
    }

    static func spokenFlow(_ source:String, proposed:[String]?) -> Self? {
        guard let list = tokens(source), let mark = list.firstIndex(where:{$0.word == "?"}) else { return nil }
        let ns = source as NSString
        var facts:Cursor, ask:Cursor
        if mark == list.count-1 {
            guard let j = list.firstIndex(where:{ ["how","what","what's","could","can","please"].contains($0.word) }),
                  j > 0 else { return nil }
            var end = j
            if [".",",",";",":"].contains(list[end-1].word) { end -= 1 }
            facts = Cursor(tokens:Array(list[..<end]))
            ask = Cursor(tokens:Array(list[j..<mark]))
        } else {
            let end = list.last?.word == "." ? list.count-1 : list.count
            guard mark+1 < end else { return nil }
            facts = Cursor(tokens:Array(list[(mark+1)..<end]))
            ask = Cursor(tokens:Array(list[..<mark]))
        }
        ask.take("can you tell me","could you tell me","please")
        let percentage = ask.take("what percentage","what percent","what %") != nil
        var target:String?, targetPlace:String?
        if percentage {
            if ask.take("of") != nil {
                if ask.take("them","those","that batch") == nil {
                    ask.take("the","our","these")
                    guard let name = ask.item() else { return nil }
                    target = name
                }
            }
            guard ask.take("sold","have sold","were sold","did we sell","did i sell","have we sold","have i sold","has sold") != nil
            else { return nil }
        } else {
            if ask.take("how many") != nil {
                target = ask.item()
                let phrase = ask.take("do we have left","do i have left","are still left","are left","are still on hand",
                                      "are on hand","are remaining","are still","are there","do we have","do i have",
                                      "have we got left","have we got","should be left","left","remain","remaining",
                                      "are","still")
                targetPlace = ask.station()
                guard phrase != nil || target != nil || targetPlace != nil,
                      !["are","still","are still"].contains(phrase ?? "") || targetPlace != nil else { return nil }
            } else {
                guard ask.take("what's left","what is left","what have we got left","what do i have left",
                               "what do we have left","what's the balance","what's my count","what's the count",
                               "what's remaining","what's still left","what's on hand") != nil else { return nil }
                targetPlace = ask.station()
            }
            ask.take("right now","now")
        }
        guard ask.done else { return nil }

        var subject:String?, place:String?, period:String?
        func bind(_ description:String?) -> Bool {
            guard let description else { return true }
            guard subject == nil || subject == description else { return false }
            subject = description
            return true
        }
        func time(_ word:String?) -> Bool {
            guard let word else { return true }
            guard period == nil else { return false }
            period = word
            return true
        }
        // A heading can identify a product or one bounded station. A heading
        // never licenses a different product, time period or location later.
        var countHeading = false
        if facts.tokens.contains(where: { $0.word == ":" }) {
            if let name = facts.item() {
                subject = name
                place = facts.station()
                guard place != "case" else { return nil }
            } else if let title = facts.take("morning count","opening count","starting count","opening stock","stock count") {
                period = title
            } else if let station = facts.take("roller grill","hot case","display case","cooler","warmer","shelf","endcap") {
                place = station
            } else { return nil }
            guard facts.take(":") != nil else { return nil }
            countHeading = true
        } else if let single = headings[facts.head], facts.take(facts.head) != nil {
            guard facts.take("count") != nil else { return nil }
            if facts.take("for today") != nil { period = "today" }
            guard facts.take(".") != nil else { return nil }
            subject = single
            countHeading = true
        }
        if let when = facts.take("this morning","this afternoon","this evening","tonight","today","at opening","at open") {
            guard time(when) else { return nil }
            facts.take(",")
        }

        var entries:[Entry] = [], roles = Set<Role>()
        var lastRemoval = false
        var restockedStation = false
        while !facts.done {
            let first = entries.isEmpty
            guard entries.count < 7, !lastRemoval else { return nil }
            if !first {
                if facts.take("-") != nil {
                    facts.take("and then","then","and")
                    guard facts.head.first?.isLetter == true, integer(facts.head) == nil else { return nil }
                } else if facts.take(",",".",";") != nil { facts.take("and then","then","and") }
                else if facts.take("and then","and","then") == nil { return nil }
            }
            let corrected = !first && facts.take("no sorry","no , sorry","sorry","make that","i mean") != nil
            if corrected { facts.take(",") }
            var role:Role?
            var particle:String?
            var requiresPlace = false
            var observed = false
            var batch = false
            if corrected {
                guard let prev = entries.last, !entries.contains(where: \.correction),
                      [.opening,.sold,.received,.issued,.discarded].contains(prev.role) else { return nil }
                role = prev.role
            } else {
                let actor = facts.take("we","i","the cook","the chef","our cook","our chef","chef","the team")
                if first {
                    if facts.take("filled","stocked up") != nil {
                        facts.take("our","the")
                        guard let location = facts.take("rack","cooler","display","shelf","warmer","freezer","bin","counter"),
                              facts.take("with") != nil, place == nil || place == location else { return nil }
                        place = location
                        role = .opening
                    } else if actor == nil && facts.take("the","our") != nil {
                        guard let location = facts.take("rack","cooler","display","shelf","warmer","freezer","bin","counter","tray"),
                              facts.take("had","held","started with") != nil, place == nil || place == location else { return nil }
                        place = location
                        role = .opening
                    } else if facts.take("counted","recorded","found") != nil {
                        role = .opening; observed = true
                    } else if facts.take("started today with","opened today with","began today with") != nil {
                        guard time("today") else { return nil }
                        role = .opening
                    } else if facts.take("started tonight with","opened tonight with","started tonight","opened tonight") != nil {
                        guard time("tonight") else { return nil }
                        role = .opening
                    } else if facts.take("started the day with","started out with","started with","opened with","began with",
                                  "had in stock","had","started off with","there were") != nil { role = .opening }
                    else if facts.take("prepared","made","cooked","baked","prepped","grilled","roasted","fried","brewed") != nil {
                        role = .opening; batch = true
                    } else if place != nil && facts.take("put on","put in") != nil {
                        role = .opening
                    } else if facts.take("put out","put","placed","loaded","stocked","set out") != nil {
                        role = .opening; requiresPlace = true
                    } else if percentage && facts.take("received","bought","got in","ordered and received") != nil {
                        role = .opening
                    } else if percentage && facts.take("of the","out of the") != nil { role = .opening; batch = true }
                } else if facts.take("sold","rang up","had a sale of") != nil { role = .sold }
                else if facts.take("served","issued","used","comped") != nil { role = .issued }
                else if facts.take("threw away","threw out","tossed","discarded","scrapped","trashed","wasted","binned","wrote off") != nil { role = .discarded }
                else if facts.take("threw") != nil { role = .discarded; particle = "out" }
                else if facts.take("gave away") != nil { role = .donated }
                else if facts.take("gave") != nil { role = .donated; particle = "away" }
                else if facts.take("shipped out","shipped","sent out") != nil { role = .transferredOut }
                else if facts.take("donated") != nil { role = .donated }
                else if facts.take("put in","added","put on") != nil { role = .received; restockedStation = true }
                else if facts.take("received","got in","brought in") != nil { role = .received }
                if actor != nil && role == nil { return nil }
                if facts.take("the last","the remaining","the other") != nil {
                    guard !first, role != .received else { return nil }
                    lastRemoval = true
                }
            }
            guard let (value,span) = facts.amount(ns) else { return nil }
            if role == .received { facts.take("more","additional") }
            let product = facts.item()
            guard bind(product) else { return nil }
            if let particle, facts.take(particle) == nil { return nil }
            if !corrected {
                if first {
                    if role == nil {
                        guard facts.take("at opening","to start","at open","at the start") != nil || countHeading
                        else { return nil }
                        role = .opening
                    } else if batch && percentage { facts.take("we had","we received","we made","we bought") }
                    if batch && !percentage { facts.take("for breakfast","for lunch","for dinner","for service") }
                    if let openingPlace = facts.station() {
                        guard openingPlace != "case", place == nil || place == openingPlace else { return nil }
                        place = openingPlace
                    } else if requiresPlace && place == nil { return nil }
                    if observed && place == nil && !countHeading {
                        guard facts.take("at opening","at open","at the start","to start","at the start of the shift") != nil else { return nil }
                    }
                    guard time(facts.take("today","tonight","this morning","this afternoon","this evening","at opening","at open")) else { return nil }
                } else if role == nil {
                    if facts.take("sold","were sold","went through the register") != nil { role = .sold }
                    else if facts.take("were tossed","got tossed","went bad","spoiled","were discarded","were thrown out") != nil { role = .discarded }
                    else if facts.take("were served","were used","went to staff","were comped") != nil { role = .issued }
                    else if facts.take("arrived","came in","were delivered","were received") != nil { role = .received }
                    else if facts.take("were donated","got donated","were given away") != nil { role = .donated }
                } else if product == nil && role != .received && entries.count == 1 {
                    facts.take("of them","of those")
                }
                if lastRemoval && role == .received { return nil }
                if role == .donated && !corrected {
                    facts.take("to the shelter","to a shelter","to charity","to the food bank")
                }
                if role == .sold && facts.take("today") != nil {
                    guard period == nil || period == "today" else { return nil }
                    period = "today"
                }
                if role == .issued && source.contains("comped") {
                    facts.take("for a customer","for a complaint","after a complaint","for a table","for the table")
                }
                if role == .transferredOut { facts.take("by truck","by van","by courier") }
                if role == .discarded {
                    facts.take("because they went bad","because they spoiled","for spoilage",
                               "that expired","that went bad","that were stale","that were damaged",
                               "that sat too long","because they sat too long")
                }
            }
            guard let role, corrected || roles.insert(role).inserted else { return nil }
            let i = entries.count
            if let proposed {
                let label = "q\(i):" + role.rawValue + (corrected ? ":replaceValue=q\(i-1)" : "")
                guard proposed.indices.contains(i), proposed[i] == label else { return nil }
            }
            entries.append(.init(role:role,span:span,value:value,correction:corrected))
        }
        guard let description = subject, let noun = description.split(separator:" ").last.map(String.init),
              target == nil || target == noun || target == description,
              targetPlace == nil || targetPlace == place ||
                (targetPlace == "case" && ["display case","hot case"].contains(place ?? "")) ||
                (targetPlace == "roller" && place == "roller grill"),
              place == nil || (!roles.contains(.transferredOut) && (!roles.contains(.received) || restockedStation)),
              entries.count >= 2, roles.contains(.opening),
              proposed == nil || proposed?.count == entries.count else { return nil }
        if roles == [.opening] { return nil }
        if percentage {
            guard roles == [.opening,.sold], entries.count == 2, place == nil else { return nil }
        } else if roles.contains(.sold) && (roles.contains(.transferredOut) || source.contains("served")) { return nil }
        var result = Self(item:noun,available:false,entries:entries)
        result.mustEmpty = lastRemoval
        result.sellThrough = percentage
        return result
    }
}

// Independent fact and target grammars. Every quantity is accounted for in
// source order, even when the request comes first. A match consumes the entire
// sentence. No arbitrary words are allowed in an item, unit or location slot.
extension InventorySolver {
    struct Relation {
        typealias Kind = InventoryMath.Relationship
        struct Field {
            let role:String, span:NSRange, places:Int, factor:Int
            func value(_ raw:String) throws -> Int {
                if role == "openCount" && raw == "one" { return 1 }
                guard let n = scaledAmount(raw,places:places), (1...1000).contains(factor),
                      (0...1_000_000).contains(n) else {
                    throw InventoryMath.Problem.invalid("Check measurement precision and limits.")
                }
                return n * factor
            }
        }
        let kind:Kind, unit:String, fields:[Field]
        func result(_ source:String) throws -> InventoryMath.Result {
            var values:[String:Int] = [:]
            for field in fields {
                guard values[field.role] == nil else { throw InventoryMath.Problem.invalid("Repeated role.") }
                values[field.role] = try field.value((source as NSString).substring(with:field.span))
            }
            return try kind.evaluate(values,unit:unit)
        }
        static let products = Activity.words.union("""
            speakers headphones backpacks pins journals sweaters scarves bikes bicycles ribbons plates
            cartons boxes packs cases pairs straws containers blenders sachets kits crates trays tubs clips
            screws brackets bearings hangers goggles drums bags gallons quarts clocks printers dozen pounds lb
            """.split(whereSeparator: \.isWhitespace).map(String.init))
        static func singular(_ word:String) -> String {
            ["pounds":"pound","lb":"lb","dozen":"dozen","boxes":"box","scarves":"scarf","glasses":"glass","shelves":"shelf","batches":"batch",
             "dresses":"dress","brushes":"brush","switches":"switch","potatoes":"potato"][word] ?? singleItem(word)
        }
        static let names = products.union(products.map(singular))
        static let join = #"(?: ; (?:(?:and |then |later |plus )?)| (?:and |then |plus ))"#
        static let actor = "(?:(?:we|i) )?"
        static let label = #"(?:[a-z]+(?: [a-z]+)?)"#
        static let query = "(?:what is|what's|whats|what was)(?: the| our| my)? "
        static let numeric = try? NSRegularExpression(pattern:#"\bone(?= open [a-z]+ )|\b[0-9]{1,7}(?:\.[0-9]{1,3})?\b"#)
        static func match(_ text:String,_ pattern:String) -> [String]? {
            let ns = text as NSString
            guard let re = try? NSRegularExpression(pattern:"^(?:" + pattern + ")$"),
                  let m = re.firstMatch(in:text,range:NSRange(location:0,length:ns.length)),
                  m.range.length == ns.length else { return nil }
            return (1..<m.numberOfRanges).map {
                m.range(at:$0).location == NSNotFound ? "" : ns.substring(with:m.range(at:$0))
            }
        }
        static func read(_ source:String) -> Self? {
            guard source.utf8.count <= 500, source.contains("?"), let numeric,
                  source.range(of:#"[$%]|\b(?:cost|price|percent|percentage|reorder|lb|lbs|pounds?|ml|kg|oz|full|sealed|open|loose|per|stockroom|back|kits?|sets?|bundles?|each|layaway|returns?|cycle count|par)\b"#, options:.regularExpression) != nil,
                  source.range(of:#"[^a-z0-9$%'.,;: ?-]|\d[,]\d|(?:^|[^0-9])\.\d|\d\.(?:[^0-9 ]|$)\d"#,options:.regularExpression) == nil else { return nil }
            let ns = source as NSString
            let spans = numeric.matches(in:source,range:NSRange(location:0,length:ns.length)).map(\.range)
            guard (2...5).contains(spans.count) else { return nil }
            // Match the shelf reader's agreement rule. A singular amount
            // must not introduce a plural object, including a loose/open
            // remainder. Leave mass and currency notation to their own fields.
            for span in spans where Int(ns.substring(with:span)) == 1 {
                let tail = ns.substring(from:NSMaxRange(span)).split(separator:" ").prefix(3)
                let noun = tail.drop(while:{ ["full","loose","open","sealed","single","extra"].contains($0) }).first
                if let noun {
                    let word = String(noun.prefix(while: { $0.isLetter }))
                    if products.contains(word) && word != "lb" && word != "dozen" { return nil }
                }
            }
            let marked = NSMutableString(string:source)
            for span in spans.reversed() { marked.replaceCharacters(in:span,with:"#") }
            let text = (marked as String).replacingOccurrences(of:"$",with:"@")
            guard !text.contains(where: \.isNumber), text.filter({$0 == "?"}).count == 1 else { return nil }
            var body:String, ask:String
            if text.hasSuffix("?") {
                if let start = text.range(of:#"\b(?:how (?:many|much)|what(?:'s|s| |%))"#,options:.regularExpression),
                   start.lowerBound > text.startIndex {
                    body = String(text[..<start.lowerBound]).trimmingCharacters(in:.whitespaces)
                    ask = String(text[start.lowerBound...].dropLast())
                    if let c = body.last, ".,;:".contains(c) { body.removeLast() }
                } else if let cut = text.range(of:". ",options:.backwards) {
                    body = String(text[..<cut.lowerBound])
                    ask = String(text[cut.upperBound...].dropLast())
                } else { return nil }
            } else {
                let parts = text.components(separatedBy:"? ")
                guard parts.count == 2 else { return nil }
                ask = parts[0]; body = parts[1]
                if body.hasSuffix(".") { body.removeLast() }
            }
            // A terse noun phrase can be the request, never a fact.
            if match(ask,"(?:weighted |total |average |order |pallet |food |sale |discounted |inventory )+(?:price|cost|value|weight|cost percent)(?: per [a-z]+)?") != nil {
                ask = "what is the " + ask
            }
            guard !ask.contains("@"), !body.contains("  "), !ask.contains("  ") else { return nil }
            body = body.replacingOccurrences(of:#"[.,;] "#,with:" ; ",options:.regularExpression)
            let reader = Reader(body:body,ask:ask,spans:spans,front:text.firstIndex(of:"?") != text.index(before:text.endIndex))
            if body.contains("@") { return reader.cost() }
            if ask.contains("percent") || ask.contains("%") || ask.contains("reorder") { return reader.rate() }
            if let weight = reader.measure() { return weight }
            return reader.count()
        }
        struct Reader {
            let body:String, ask:String, spans:[NSRange], front:Bool
            func facts(_ pattern:String) -> [String]? { match(body,pattern) }
            func target(_ pattern:String) -> Bool { match(ask,pattern) != nil }
            // The target may carry a quantity only when the grammar also
            // specifies its role and whether it precedes the evidence.
            func build(_ op:Kind,_ unit:String,_ roles:String,
                       measured:[String:Int] = [:], targetRole:String? = nil) -> Relation? {
                var names = roles.split(separator:" ").map(String.init)
                if let role = targetRole { names.insert(role,at:front ? 0 : names.count) }
                guard names.count == spans.count, Set(names).count == names.count,
                      ask.contains("#") == (targetRole != nil) else { return nil }
                let fields = zip(names,spans).map { name,span in
                    let money = op == .foodPercent || ["unitPrice","unitCost","firstCost","secondCost"].contains(name)
                    let places = money ? 2 : measured[name] != nil ? 3 : 0
                    return Field(role:name,span:span,places:places,factor:measured[name] ?? 1)
                }
                return Relation(kind:op,unit:unit,fields:fields)
            }

            func cost() -> Relation? {
                let dollars = "dollars", each = "(?: each| apiece| per unit)?"
                let spend = target("how much did (?:we|i) (?:pay|spend)|what did (?:we|i) spend|" +
                                   query + "(?:total |order |total order )?cost(?: in dollars)?")
                if spend || target(query + "(?:total )?(?:inventory |cost )?value") {
                    if let f = facts("(inventory value: |" + actor + "(?:bought|purchased|ordered|have) )# ([a-z]+) (?:at |for |at a cost of )@#(?: cost)? (?:each|apiece|per unit)"),
                       products.contains(f[1]) {
                        let value = f[0].hasPrefix("inventory") || f[0].contains("have")
                        guard value || spend else { return nil }
                        return build(value ? .value : .spend,dollars,"quantity unitCost")
                    }
                    if spend, let f = facts("("+label+") cost(?: us)? @# (?:each|apiece)"+join+actor+"(?:bought|ordered) # (boxes|cases|cartons|packs) of #"),
                       validItem(f[0]), f[0] != f[1] {
                        return build(.packSpend,dollars,"unitCost containerCount packSize")
                    }
                    let buy = actor + "(?:bought|ordered|purchased) # ([a-z]+)"
                    let price = "(?:" + actor + "(?:paid|pay)|(" + label + ") costs?(?: us)?) @# (?:a|per|for a|for) ([a-z]+)"
                    if spend, let f = facts(price+join+buy), products.contains(f[2]),
                       f[1] == singular(f[2]) || (f[1] == "pound" && f[2] == "lb"),
                       f[0].isEmpty || names.contains(f[0]) ||
                         ["paper towels","eggs","coffee","salmon"].contains(f[0]) {
                        // Payment basis and purchased basis must match.
                        guard ["packs","boxes","cases","dozen","bags","lb","pounds","cartons"].contains(f[2]) ||
                              f[0].isEmpty || f[0] == f[2] else { return nil }
                        return build(.spend,dollars,"unitCost quantity")
                    }
                }
                if target(query+"(?:sale|discounted) price"),
                   let f = facts("(?:(?:a|the) )?([a-z]+) (?:is |costs |was )?@#"+join+"(?:it's |it is |now )?#% off"), names.contains(f[0]) {
                    return build(.discount,dollars,"unitPrice discount")
                }
                if target(query+"(?:food )?cost (?:percentage|percent|%)"),
                   let f = facts("(?:(?:a|the|our) )?([a-z]+) sells for @#"+join+"(?:our |the )?food cost (?:is )?@#"), names.contains(f[0]) {
                    return build(.foodPercent,"%","base part")
                }
                if let f = facts("([a-z]+) cost(?: us)? @# (?:each|apiece)"+join+actor+"sell (?:them )?for @#"+each),
                   products.contains(f[0]),target(query+"gross profit (?:on|for) # "+f[0]) {
                    return build(.profit,dollars,"unitCost unitPrice",targetRole:"quantity")
                }
                if target(query+"(?:fifo )?cost of goods sold|"+query+"cogs"), body.hasPrefix("fifo: "),
                   let f = facts("fifo: "+actor+"(?:bought |have )?# ([a-z]+) (?:bought )?at @#"+each+join +
                                 "(?:then |later )?(?:bought )?#(?: ((?!bought )[a-z]+))? (?:bought )?at @#"+each+join+actor+"sold #(?: ([a-z]+))?"),
                   products.contains(f[0]),f.dropFirst().allSatisfy({ $0.isEmpty || $0 == f[0] }) {
                    return build(.fifo,dollars,"firstQuantity firstCost secondQuantity secondCost sold")
                }
                let lot = actor+"(?:bought |purchased )?# ([a-z]+) at @#"+each
                let total = "(?:paid )?@# for # ([a-z]+)"
                func average(_ unit:String) -> Bool {
                    target(query+"(?:weighted )?average cost(?: per "+singular(unit)+")?")
                }
                let unitLot = "(?:paid )?@# (?:per|a) ([a-z]+) for # ([a-z]+)"
                if let f = facts("(?:([a-z]+): )?"+actor+unitLot+join+unitLot),
                   f[1] == f[3], f[2] == f[4], products.contains(f[2]), singular(f[2]) == f[1],
                   f[0].isEmpty || f[0] == f[2] || (products.contains(f[0]) && ["cans","jars","packs","bags","bottles","boxes"].contains(f[2])), average(f[2]) {
                    return build(.weightedCost,dollars,"firstCost firstQuantity secondCost secondQuantity")
                }
                if let f = facts(lot+join+"(?:later |then )?"+lot), f[0] == f[1], products.contains(f[0]), average(f[0]) {
                    return build(.weightedCost,dollars,"firstQuantity firstCost secondQuantity secondCost")
                }
                if let f = facts("(?:(?:([a-z]+): )?)"+actor+total+join+total), (f[1] == f[2] || singular(f[1]) == f[2]),
                   products.contains(f[1]), average(f[1]), f[0].isEmpty || f[0] == f[1] {
                    return build(.lotAverage,dollars,"firstCost firstQuantity secondCost secondQuantity")
                }
                return nil
            }

            func rate() -> Relation? {
                if target(query+"(?:line |order )?fill rate(?: as a percent| in percent| percent| percentage| %)?"),
                   let f = facts(actor+"shipped # of # (?:ordered ([a-z]+)|([a-z]+) ordered)"),
                   (products.union(["lines"])).contains(f[0]+f[1]) {
                    return build(.fillPercent,"%","part base")
                }
                if target("what (?:percent|percentage|%) (?:of (?:them|the batch) )?(?:were |have )?sold|how much of the batch sold as a percent|"+query+"sell[- ]through(?: (?:percentage|percent|%))?") {
                    let active = actor+"(?:received|baked|made|prepared|bought|purchased) # ([a-z]+)"
                    let batch = "(?:"+active+"|(?:out of )?# ([a-z]+) (?:baked|prepared|received|made))"
                    if let f = facts(batch+join+"(?:# (?:went |were |remained )?unsold|# (?:were |are )?left unsold)"),
                       products.contains(f[0]+f[1]) {
                        return build(.unsoldPercent,"%","base part")
                    }
                    if ask.contains("through"),let f = facts(batch+join+actor+"sold #(?: ([a-z]+))?"),
                       products.contains(f[0]+f[1]), f[2].isEmpty || f[2] == f[0]+f[1] {
                        return build(.soldPercent,"%","base part")
                    }
                }
                let rate = "(?:we|i|("+label+")) (?:sell|sells) (?:about )?# ([a-z]+) (?:each|per|a) (day|week)"
                let lead = "(?:delivery takes|lead time is|(?:the |our )?supplier takes) # (days?|weeks?)(?: to deliver)?"
                let reserve = actor+"(?:keep|want|carry|hold) (?:a )?# ([a-z]+)(?: as a| as| of)? (?:buffer|cushion|safety stock)"
                if let f = facts(rate+join+lead+join+reserve),products.contains(f[1]),
                   f[0].isEmpty || products.contains(f[0]) || ["bagged ice","canned beans","bottled water","coffee","milk","rice"].contains(f[0]),
                   (f[1] == f[4] || singular(f[1]) == f[4]), (f[3] == f[2] || f[3] == f[2]+"s"),
                   target(query+"reorder point(?: in "+f[1]+")?") {
                    return build(.reorder,f[1],"demand leadTime buffer")
                }
                return nil
            }

            func measure() -> Relation? {
                let weight = "(?:lb|lbs|pounds?)", amount = "(lb|lbs|pounds?|kg|g|ml|oz)"
                let carried = "(?:"+actor+"(?:have|received|got|bought|cooked|made) )?"
                let materials = Set(["rice","oats","beans","coffee","dry rice","dry pasta","pasta","flour","sugar","olives",
                                     "nuts","peanuts","cheese","butter","salt","corn","lentils","chicken","beef","tea"])
                let heading = "(?:("+label+"): )?"
                let pack = "(bags|sacks|bottles|jars|boxes|cartons|cans|drums|tubs)"
                let open = "(?:(?:a|an|the|#) )?open ([a-z]+) (?:with |has |holds )?# "+amount+"(?: left| remaining)?(?: in it)?"
                let full = heading + carried + "# full # " + amount + " " + pack + join + open
                if let f = facts(full+"(?:"+join+"(?:"+actor+"pour |(?:our |a |the )?pour is )# "+amount+"(?: per (?:pour|serving))?)?"),
                   f[1] == f[4], singular(f[2]) == f[3],
                   f[0].isEmpty || materials.contains(f[0]) || ["gin","rum","vodka","whiskey","wine","oil","water","juice"].contains(f[0]) {
                    let contents = body.contains("# open ") ? "containerCount capacity openCount remainder" : "containerCount capacity remainder"
                    if f[1] == "ml", f[5] == "ml", target("how many full pours(?: (?:do we have|can we (?:get|make)))?") {
                        return build(.pours,"pours",contents+" portion",measured:["capacity":1,"remainder":1,"portion":1])
                    }
                    let noun = ["lb":"pounds","lbs":"pounds","pounds":"pounds","kg":"kilograms","ml":"milliliters","g":"grams"]
                    let about = f[0].isEmpty ? "" : "(?: of "+f[0]+")?"
                    if let name = noun[f[1]],f[5].isEmpty,
                       target("how many (?:\(name)|\(f[1]))"+about+"(?: do we have| are left| total)?") {
                        return build(.openWeight,["lbs":"lb","pounds":"lb"][f[1]] ?? f[1],
                                     contents,measured:["capacity":1,"remainder":1])
                    }
                }
                if target("how much does (?:the |a )?(?:loaded )?pallet weigh|"+query+"total pallet weight(?: in pounds)?"),
                   facts("(?:an? |the )?pallet weighs # "+weight+" empty"+join+"(?:it's|it is|the pallet is) loaded with # (?:cases|boxes|cartons) (?:at|of) # "+weight+" each") != nil {
                    return build(.grossWeight,"lb","tare containerCount capacity",measured:["tare":1,"capacity":1])
                }
                if target("how many "+weight+"(?: (?:are )?left| remain)"),
                   let f = facts(heading+"# (?:cases|boxes|bags) of # "+weight+join+"each (order|portion|serving) (?:is|uses|takes) # "+weight+join+actor+"(?:did|filled|made|served) # (orders|portions|servings)(?: tonight| today)?"),
                   f[1]+"s" == f[2], f[0].isEmpty || materials.contains(f[0]) || validItem(f[0]) {
                    return build(.consumed,"lb","containerCount capacity portion quantity",measured:["capacity":1,"portion":1])
                }
                if target("how many "+weight+"(?: (?:are )?left| remain)"),
                   let f = facts(actor+"(?:received|bought|got|had) # (?:boxes|cases|bags) of ([a-z]+) at # "+weight+" each"+join+actor+"sold # "+weight),
                   products.contains(f[0]) || materials.contains(f[0]) {
                    return build(.netStock,"lb","containerCount capacity sold",measured:["capacity":1,"sold":1])
                }
                let supply = carried + "# "+amount+" (?:of )?("+label+")"
                let usage = "each (plate|cup|pot|bowl|portion|serving|tub|bag) (?:uses|takes|needs|requires) # "+amount+" (?:of )?("+label+")"
                if let f = facts("("+label+"): (?:a |the )?# "+weight+" (?:bag|sack|box)"+join +
                                 "each (pot|cup|plate|portion) (?:uses|takes|needs) # oz (?:of )?("+label+")"),
                   materials.contains(f[0]), f[0] == f[2] || (f[0] == "coffee" && f[2] == "grounds"),
                   target("how many (?:full|whole|complete) "+f[1]+"s(?: can we make)?") {
                    return build(.portions,f[1]+"s","stock portion",measured:["stock":16,"portion":1])
                }
                let forward = facts(supply+join+usage)
                let reverse = facts(usage+join+supply)
                let fill = facts("(?:(?:deli|produce|bulk|olive bar|salad bar|bakery): )?"+supply+join+actor +
                                 "(?:fill|sell|make|pack|sold in|sell in) # "+amount+" (tubs|cups|bags|portions|servings)")
                let from:String,to:String,name:String,product:String,roles:String
                if let f = forward, f[1] == f[4] {
                    (from,to,name,product,roles) = (f[0],f[3],f[2]+"s",f[1],"stock portion")
                } else if let f = reverse, f[2] == f[4] {
                    (from,to,name,product,roles) = (f[3],f[1],f[0]+"s",f[2],"portion stock")
                } else if let f = fill {
                    (from,to,name,product,roles) = (f[0],f[2],f[3],f[1],"stock portion")
                } else { return nil }
                // Bare oz only denotes weight when tied to a pound stock and
                // the same dry product. No inferred volume/weight conversion.
                let factor = ["lb/oz":16,"lbs/oz":16,"pounds/oz":16,"kg/g":1000,
                              "g/g":1,"kg/kg":1,"lb/lb":1,"ml/ml":1]
                guard materials.contains(product), let k = factor[from+"/"+to],
                      target("how many (?:full|whole|complete) "+name+"(?: can (?:we|i) (?:serve|fill|get|make|pack))?") else { return nil }
                return build(.portions,name,roles,measured:["stock":k,"portion":1])
            }

            func validItem(_ name:String) -> Bool {
                if products.contains(name) { return true }
                let parts = name.components(separatedBy:" ")
                return parts.count == 2 && products.contains(parts[1]) &&
                    ["red","blue","green","fresh","iced","chicken","beef","veggie","candy","pudding","paper","chocolate","pumpkin","yogurt","coffee","water"].contains(parts[0])
            }
            func count() -> Relation? {
                func remaining(_ noun:String) -> Bool {
                    target("how many "+noun+"(?: total| in total| do we have| are there| altogether)?")
                }
                let subject = "(?:("+label+"): )?"
                let have = "(?:"+actor+"(?:have|had|received|got|counted|bought|started with) )?"
                let group = "(cases|trays|boxes|cartons|packs|crates|bags)"
                let pack = subject+have+"# (full |sealed )?"+group+" of #(?: ([a-z]+))?"
                let top = "how many (?:do we have|are there|are left)"
                func item(_ heading:String, _ inside:String, _ extra:String) -> String? {
                    // An explicit content noun must agree with the loose noun
                    // and the target. Without one, a product heading is required.
                    let name = !inside.isEmpty ? inside : !extra.isEmpty ? extra :
                        String(heading.split(separator:" ").last ?? "")
                    guard products.contains(name), extra.isEmpty || extra == name,
                          heading.isEmpty || heading == name || (validItem(heading) && heading.hasSuffix(" "+name)) ||
                            (["packs","units","cans","bottles","pairs","cups"].contains(name) &&
                             ["snacks","soda","juice","coffee","candy","tea","water","socks","cigarettes","energy drinks"].contains(heading)),
                          remaining(name) || target(top) else { return nil }
                    return name
                }
                if let f = facts(pack+join+"# loose(?: ([a-z]+))?"),
                   let noun = item(f[0],f[3],f[4]),noun != f[2],!f[3].isEmpty || !f[4].isEmpty {
                    return build(.packs,noun,"containerCount packSize loose")
                }
                // Two disjoint locations. Counts on the same display or a
                // request for a single location never license a total.
                let place = "(?:in|on) (?:the )?(back|back room|stockroom|cooler|cooler door|shelf|table|display)"
                if let f = facts(pack+" "+place+join+"#(?: ([a-z]+))? "+place),
                   !f[0].isEmpty, ["back","back room","stockroom"].contains(f[4]),
                   ["table","display","shelf","cooler","cooler door"].contains(f[6]),
                   let noun = item(f[0],f[3],f[5]),noun != f[2], !f[3].isEmpty || !f[5].isEmpty {
                    return build(.packs,noun,"containerCount packSize loose")
                }
                let delivery = "(?:("+label+"): )?# (cases|boxes|cartons|packs) (?:arrived|came in) ; # per (case|box|carton|pack)"
                if let f = facts(delivery+join+"(?:there's |we had |there were )?# (?:on the shelf|in the back) from before"),
                   singular(f[1]) == f[2], validItem(f[0]),let noun = item(f[0],"",""), noun != f[1] {
                    return build(.packs,noun,"containerCount packSize loose")
                }
                if let f = facts(pack+join+"(?:an |the )?open ([a-z]+) (?:with |has |holds )?#(?: ([a-z]+))? (?:left|remaining)"),
                   !f[1].isEmpty, singular(f[2]) == f[4],
                   let noun = item(f[0],f[3],f[5]),noun != f[2] {
                    return build(.extraOpen,noun,"containerCount packSize openRemainder")
                }
                let structure = "each (carton|case|box|crate) (?:contains|holds|has) # (?:packs|bags|trays) of # ([a-z]+)"
                let requested = actor+"(?:need|have|ordered) # ([a-z]+)"
                if let f = facts(structure+join+requested), singular(f[2]) == f[0],
                   ["boxes","cartons","cases","crates"].contains(f[2]), products.contains(f[1]), remaining(f[1]) {
                    return build(.nested,f[1],"innerCount packSize containerCount")
                }
                if let f = facts("each (kit|set|bundle) (?:uses|needs|takes|requires) # ([a-z]+)"+join+actor+"have # ([a-z]+)"),
                   f[1] == f[2],products.contains(f[1]),f[1] != f[0]+"s",
                   target("how many (?:complete|full|whole) "+f[0]+"s can (?:we|i) (?:build|make|assemble)") {
                    return build(.kits,f[0]+"s","portion stock")
                }
                if let f = facts("([a-z]+) come # (?:per|to a|a) (box|case|pack|carton)"+join+actor+"need # (?:for )?each (?:of )?# ([a-z]+)"),
                   products.contains(f[0]),products.contains(f[2]) || f[2] == "shelves",
                   f[0] != f[2] {
                    let output = f[1] == "box" ? "boxes" : f[1]+"s"
                    if target("how many "+output+" (?:should|must|do) (?:we|i) (?:order|buy|need)") {
                        return build(.order,output,"packSize usage quantity")
                    }
                }
                if let f = facts("cycle count(?: for)? ([a-z]+): (?:the )?system (?:says |shows |has )?#"+join+actor+"counted #"),
                   products.contains(f[0]),target(query+"shrink in units|how many (?:units|"+f[0]+") (?:are we )?short") {
                    return build(.short,f[0],"total part")
                }
                if let f = facts("(?:layaway: )?"+have+"# ([a-z]+) (?:in stock|on hand)"+join+"# (?:of them )?(?:are )?on layaway(?: ; already paid for by customers)?"),
                   products.contains(f[0]),target("how many (?:\(f[0]) )?(?:are available to sell|can we sell)") {
                    return build(.forSale,f[0],"total part")
                }
                if let f = facts(actor+"(?:had|started with) # ([a-z]+)"+join+actor+"sold #"+join +
                                 "# (?:came back|were returned) (?:as returns )?(?:in sellable condition|in good shape|and were restocked)"),
                   products.contains(f[0]),target("how many (?:\(f[0]) )?(?:are available to sell|can we sell)") {
                    return build(.afterReturns,f[0],"opening sold restocked")
                }
                if let f = facts("(?:our )?par(?: level)? for ([a-z]+) is #"+join+actor+"have # (?:in stock|on hand)"),
                   products.contains(f[0]), target("how many (?:\(f[0]) )?should (?:i|we) order to (?:reach|get back to) par") {
                    return build(.parOrder,f[0],"total part")
                }
                return nil
            }
        }
    }
}
