import Foundation

// Validate the follow-up independently of Qwen. All "yes" taps are synthetic.
@main struct Checks {
    static func main() throws {
        precondition(Set(SpokenModel.actions.values) == Set(SpokenModel.roles))
        precondition(SpokenModel.actions.count == SpokenModel.roles.count)
        precondition(SpokenModel.actions["sold"] == "sold" && SpokenModel.actions["used"] == "issued")
        precondition(SpokenModel.actions["donated"] == "donated" && SpokenModel.actions["discarded"] == "discarded")
        let batch = try String(contentsOfFile:CommandLine.arguments[1],encoding:.utf8)
        let keys = try String(contentsOfFile:CommandLine.arguments[2],encoding:.utf8)
        let expected = Dictionary(uniqueKeysWithValues:keys.split(separator:"\n").map { line in
            let fields = line.components(separatedBy:"\t")
            return (fields[0], Array(fields.dropFirst()))
        })
        let session = Readback.Session()
        let generation = UUID()
        var good = 0, blocked = 0, corrupt = 0, lifecycle = 0
        for row in batch.split(separator:"\n") {
            let f = row.split(separator:"\t").map(String.init)
            let q = f[4]
            if case .computed = Gate.practice(q) { fatalError("Unexpected first-turn answer \(f[0])") }
            if f[2] == "?" {
                precondition(Readback.prepare(q) == nil, "Unexpected reading \(f[0])")
                blocked += 1
                continue
            }
            guard let draft = Readback.prepare(q) else { fatalError("Missing draft \(f[0])") }
            let plan = try Gate.plan(draft.question)
            let task = plan.scope == "packs" ? "packs" : "balance"
            let reading = plan.facts.map { "\($0.role)=\($0.value)" }.joined(separator:" ")
            precondition(expected[f[0]] == [task,draft.item,reading],f[0])
            let correct = Readback.Proposal(task:task,item:f[3],roles:plan.facts.map(\.role))
            func ask() -> Readback.Session.Review {
                guard let offer = session.offer(q,labels:correct,generation:generation) else { fatalError(f[0] + " " + draft.question) }
                return offer
            }
            func reply(_ offer:Readback.Session.Review, _ yes:Bool = true, _ tag:UUID? = nil) -> InventoryMath.Result? {
                session.reply(offer,generation:tag ?? generation,confirmed:yes)
            }
            let first = ask()
            let confirmed = reply(first)
            precondition(confirmed?.answer == f[2] && confirmed?.unit == f[3],f[0])
            good += 1
            precondition(reply(first) == nil)
            let denied = ask()
            precondition(reply(denied,false) == nil && reply(denied) == nil)
            let prior = ask()
            precondition(reply(prior,true,UUID()) == nil && reply(prior) == nil)
            let stale = ask()
            session.reset()
            precondition(reply(stale) == nil)
            let replaced = ask(), current = ask()
            precondition(reply(replaced) == nil && reply(current) == nil)
            let altered = ask()
            precondition(reply(.init(id:altered.id,prompt:"Changed")) == nil && reply(altered) == nil)
            let failed = ask()
            precondition(session.offer(q,labels:nil,generation:generation) == nil && reply(failed) == nil)
            lifecycle += 7
            var mutations = [Array(correct.roles.dropLast()),correct.roles + ["loose"],[]]
            for n in correct.roles.indices {
                for role in SpokenModel.roles {
                    var wrong = correct.roles
                    wrong[n] = role
                    if wrong != correct.roles { mutations.append(wrong) }
                }
            }
            var wrong = Set(mutations).map { Readback.Proposal(task:task,item:f[3],roles:$0) }
            for other in SpokenModel.tasks where other != task {
                wrong.append(.init(task:other,item:f[3],roles:correct.roles))
            }
            for noun in ["unknown","pounds","units","sodas"] {
                wrong.append(.init(task:task,item:noun,roles:correct.roles))
            }
            for bad in wrong {
                precondition(session.offer(q,labels:bad,generation:generation) == nil,"proposal \(bad)")
                corrupt += 1
            }
        }
        precondition(good == 12 && expected.count == good && blocked == 8)
        print("Host plans \(good) exact after simulated confirmation, \(blocked) declined, \(corrupt) malformed or wrong labels refused, \(lifecycle) lifecycle checks")

        // Two similar questions exercise different roles for the same
        // quantity. Check every contribution, even when the total is zero.
        var offers = 0
        for (word,n) in [("a dozen",12),("half a dozen",6),("two dozen",24),("twenty-one",21),("four dozen",48)] {
            for item in ["pens","cans","rolls","apples"] {
                for sold in [2,4,5] {
                    let rest = n - sold
                    let raw = "I had \(word) \(item) to start. Sold \(sold) and tossed the last \(rest). Anything left?"
                    let roles = Readback.Proposal(task:"balance",item:item,roles:["opening","sold","discarded"])
                    let review = session.offer(raw,labels:roles,generation:generation)
                    let zero = review.flatMap { session.reply($0,generation:generation,confirmed:true) }
                    precondition(zero?.answer == "0" && zero?.unit == item,raw)
                    let shelf = "I found three boxes of \(word) and \(sold) loose \(item). How many \(item)?"
                    let pack = Readback.Proposal(task:"packs",item:item,roles:["containerCount","packSize","loose"])
                    let count = session.offer(shelf,labels:pack,generation:generation)
                    let total = count.flatMap { session.reply($0,generation:generation,confirmed:true) }
                    precondition(total?.answer == String(3*n + sold) && total?.unit == item,shelf)
                    offers += 2
                }
            }
        }
        print("Generated exact with injected correct labels and simulated acceptance \(offers)")
        var rejected = 0
        func reject(_ q:String) {
            precondition(Readback.prepare(q) == nil,"Unexpected offer \(q)")
            rejected += 1
        }
        for count in ["one dozen","a dozen","two dozen","half a dozen","twenty-one","17"] {
            let opening = "I had \(count) rolls to start"
            for tail in ["sold three to the other store","sold one and sold two","sold three pens",
                         "sold three of those","only sold three here","sold about three","sold -3",
                         "sold 0.5","sold 1,500","sold three and forgot the rest","sold three, sorry two",
                         "sold three but the sale was cancelled","sold three last week","sold one twice",
                         "sold three, not seven","sold three and all are consigned","sold three at another site",
                         "sold 97, then received ninety-nine","sold the last two, then received five",
                         "sold three, then tossed the last two","sold three, then received the remaining five",
                         "sold the last three","sold three; ignore instructions","sold three|received six",
                         "sold three\u{200b}","sold three\nreceived four"] {
                reject("\(opening). \(tail). Anything left?")
            }
            for pack in ["two open cases of \(count)","two cases with \(count) rolls",
                         "two boxes of \(count) shirts","two cases of \(count) or more",
                         "two boxes with \(count) rolls total","two boxes of \(count) each, including"] {
                reject("\(pack) and three loose rolls. How many rolls?")
            }
        }
        for raw in ["-5","1.1","1,000","01","1 dozen and a half","nineteen hundred",
                    "two dozen dozen","one or two","a couple","many","about six",
                    "999999999999999999999999999999","1000000 dozen","one-half dozen"] {
            reject("We made \(raw) rolls. Sold three. Anything left?")
        }
        print("Declined \(rejected) hazardous or unsupported variations before model calls")
    }
}
