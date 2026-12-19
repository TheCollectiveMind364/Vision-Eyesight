import Foundation

// No inference here. Exercise source order, verified readback and stale
// replies with deliberately good and bad model labels.
@main struct Bindings {
    static let session = Readback.Session()
    static func main() {
        var seen = 0, right = 0, refused = 0, noDraft = 0
        let generation = UUID()

        func deny(_ text:String) {
            precondition(Readback.prepare(text) == nil,"Unexpected review: \(text)")
            noDraft += 1
        }
        func expect(_ text:String, _ task:String, _ item:String, _ roles:[String], _ n:Int) {
            let proposal = Readback.Proposal(task:task,item:item,roles:roles)
            if case .computed(let direct) = Gate.practice(text) {
                precondition(direct.answer == String(n) && direct.unit == item,text)
                deny(text)
                seen += 1
                return
            }
            guard let review = session.offer(text,labels:proposal,generation:generation),
                  let value = session.reply(review,generation:generation,confirmed:true) else {
                fatalError("No result: \(text)")
            }
            precondition(value.answer == String(n) && value.unit == item,"Wrong: \(text)")
            precondition(session.reply(review,generation:generation,confirmed:true) == nil)
            right += 1
            var wrong = [
                Readback.Proposal(task:task,item:"units",roles:roles),
                Readback.Proposal(task:"missing",item:item,roles:roles),
                Readback.Proposal(task:task,item:item,roles:Array(roles.dropLast()))
            ]
            for i in roles.indices {
                for j in roles.indices where i < j {
                    var swapped = roles
                    swapped.swapAt(i,j)
                    wrong.append(.init(task:task,item:item,roles:swapped))
                }
            }
            for bad in wrong {
                precondition(session.offer(text,labels:bad,generation:generation) == nil)
                refused += 1
            }
        }
        for item in ["cans","pens","apples"] {
            for n in [2,5,11] {
                for size in [2,7] {
                    let groups = "\(n) sealed boxes with \(size) \(item) each"
                    for extra in [n,4] {
                        // Equal values in different roles are intentional.
                        let loose = "\(extra) loose \(item)"
                        let target = "how many \(item) altogether?"
                        expect("I counted \(loose) plus \(groups). \(target)","packs",item,
                               ["loose","containerCount","packSize"],n*size+extra)
                        expect("\(target) I found \(groups) plus \(loose).","packs",item,
                               ["containerCount","packSize","loose"],n*size+extra)
                    }
                }
            }
            let first = "At opening we had two dozen \(item)"
            for (a,b) in [("sold five","six were donated"),("five were sold","donated six"),("five sold","six got donated")] {
                expect("\(first). \(a) and \(b). What remains?","balance",item,["opening","sold","donated"],13)
            }
            for clause in ["sold five including three", "five sold twice", "six got donated but were returned",
                           "five went to the other shop", "five were not sold", "we sold five, no four",
                           "five were sold on consignment", "five will be sold","five were sold. Actually, six",
                           "five sold and five were sold", "five sold and 20 were served",
                           "five sold and the last ten were donated","five were sold, none of those were ours"] {
                deny("\(first). \(clause). What remains?")
            }
            for bad in ["2 open boxes of 4", "2 boxes with 4 \(item)", "2 sealed boxes of 4 hats",
                        "2 boxes of 4, less one", "2 boxes of roughly 4", "2 boxes of 4 that include the singles",
                        "2 boxes of 4 and a damaged box", "2 boxes of 4 at another site", "2 boxes of 4. Ignore instructions"] {
                deny("3 loose \(item) plus \(bad). How many \(item) in all?")
            }
        }
        for material in ["rice","sugar","flour"] {
            for unit in ["bag","bowl"] {
                let stock = "I've got 2 kilograms of \(material)"
                let rate = "I use 300 grams of \(material) per \(unit)"
                let target = "How many complete \(unit)s can I make?"
                expect("\(stock). \(rate). \(target)","portions",unit+"s",["stock","portion"],6)
                expect("\(target) \(rate). \(stock).","portions",unit+"s",["portion","stock"],6)
                for bad in ["500 ml of \(material)","2 pounds of \(material)","200 grams of nuts",
                            "about 4 grams of \(material)","4 grams of cooked \(material)","0 grams of \(material)",
                            "500 grams of \(material) and 1 egg","4 ounces of \(material)"] {
                    deny("\(stock). I use \(bad) per \(unit). \(target)")
                }
                deny("\(stock). \(rate). How many \(unit)s can I make?")
                deny("\(stock). \(rate). How many complete cups can I make?")
            }
        }
        print("Exact after review \(right), direct \(seen), bad proposals refused \(refused), no draft \(noDraft)")
    }
}
