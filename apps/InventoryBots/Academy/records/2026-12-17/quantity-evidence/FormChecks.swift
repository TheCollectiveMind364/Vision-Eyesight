import Foundation

@main struct FormChecks {
    static func main() throws {
        typealias Form = Device.QuantityForm
        // Additional return hints disrupted unrelated stock level tasks.
        precondition(Device.relationshipNotes[Device.levels.name] == nil)
        var filtered = 0, amounts = 0
        for (q,kind) in [("$2.50 each", Form.money), ("5 full bottles", .count), ("3 open jars", .count),
                         ("8 ml",.measure), ("55 pounds",.measure), ("200 g",.measure),
                         ("10%",.percent), ("3 gallons",.unspecified), ("27 gramsmith",.unspecified),
                         ("2 openers",.unspecified), ("3.5 oz",.measure), ("50 fl oz",.measure)] {
            let spans = try Gate.index(q)
            precondition(spans.count == 1 && Form.inspect(q as NSString,spans[0]) == kind,q)
            for domain in Device.domains {
                let options = kind.options(domain)
                precondition(options.contains("unknown") && Set(options).count >= 3)
                precondition(domain.scopes.contains("missing") && domain.scopes.contains("conflict"))
                precondition(Set(options).isSubset(of:Set(domain.roles)))
                if options != domain.roles { filtered += 1 }
            }
        }
        // Check compatibility without providing these host labels to Qwen.
        for file in CommandLine.arguments.dropFirst() {
            let data = try String(contentsOfFile:file,encoding:.utf8)
            for line in data.split(separator:"\n") {
                let row = line.components(separatedBy:"\t")
                let q = try Gate.normalize(row[4])
                guard row[2] != "?", let domain = Device.domain(q), let plan = try? Gate.plan(q),
                      domain.scopes.contains(plan.scope) else { continue }
                let spans = try Gate.index(q)
                precondition(plan.facts.count == spans.count)
                for (span,fact) in zip(spans,plan.facts) {
                    let choices = Form.inspect(q as NSString,span).options(domain)
                    precondition(choices.contains(fact.role),"Unavailable \(fact.role) for \(row[0])")
                    amounts += 1
                }
            }
        }
        print("12 word boundaries and units, 72 vocabulary checks, \(filtered) narrowed, \(amounts) host roles available")
    }
}
