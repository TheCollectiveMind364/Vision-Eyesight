import Foundation

@main struct Demo {
    static func main() throws {
        let worker = UUID(), location = UUID(), product = UUID()
        let a = Scope(company:UUID(), location:location, worker:worker)
        let b = Scope(company:UUID(), location:location, worker:worker)
        let first = CompanyDesk(scope:a,catalog:[product:6])
        let second = CompanyDesk(scope:b,catalog:[product:12])
        let glasses = first.start(.glasses)!, other = second.start(.glasses)!
        let now = Date(timeIntervalSince1970:12345)
        let pack = UUID(), child = UUID(), one = UUID(), two = UUID()
        let shelf: [Observation] = [.single(one),.sealedPack(pack),.insidePack(child,parent:pack),.single(two),.single(one)]
        func view(_ session:Session, _ sequence:Int, _ items:[Observation], age:Double = 0, key:UUID? = nil) -> ViewSnapshot {
            ViewSnapshot(session:session,sequence:sequence,capturedAt:now.addingTimeInterval(-age),
                         product:key ?? product,tracks:items.map { Track(product:key ?? product,observation:$0) })
        }
        var tests = 0
        func check(_ condition: @autoclosure () -> Bool, _ message:String) {
            guard condition() else { fatalError(message) }
            tests += 1
        }
        func ask(_ session:Session, _ number:Int, _ items:[Observation]) -> Reply {
            first.askVisible(view(session,number,items),now:now)
        }
        let result = ask(glasses,1,shelf)
        print("Worker · How many units can you see?")
        print("Company A ·",result.spoken)
        check(result == .suggestion(sealed:1,size:6,singles:2,visible:8),"pack or duplicate counted twice")
        let alternate = second.askVisible(view(other,1,shelf),now:now)
        print("Company B ·",alternate.spoken)
        check(alternate == .suggestion(sealed:1,size:12,singles:2,visible:14),"catalog mix")
        check(ask(other,99,shelf) == .denied,"foreign session")
        check(second.askVisible(view(glasses,2,shelf),now:now) == .denied,"foreign desk")
        for scope in [Scope(company:a.company,location:UUID(),worker:worker),
                      Scope(company:a.company,location:location,worker:UUID())] {
            check(ask(Session(scope:scope,feed:.glasses),99,shelf) == .denied,"wrong scope")
        }
        check(ask(glasses,1,shelf) == .review(.noView),"replay")
        check(ask(glasses,2,shelf) == result,"should not accumulate across views")
        check(ask(glasses,1,shelf) == .review(.noView),"older frame")
        check(first.askVisible(view(glasses,90,shelf,age:6),now:now) == .review(.noView),"stale")
        check(first.askVisible(view(glasses,90,shelf,age:-1),now:now) == .review(.noView),"future")
        check(first.askVisible(view(glasses,3,shelf,key:UUID()),now:now) == .denied,"foreign catalog key")
        check(ask(glasses,4,[]) == .review(.noView),"blank frame")
        check(ask(glasses,5,[.identifiedOnly]) == .review(.identity),"barcode counted")
        check(ask(glasses,6,[.openPack]) == .review(.opened),"open pack")
        check(ask(glasses,7,[.single(one),.uncertain]) == .review(.unclear),"ambiguous object")
        check(ask(glasses,8,[.single(pack),.sealedPack(pack)]) == .review(.unclear),"conflicting roles")
        check(ask(glasses,9,[.insidePack(child,parent:pack)]) == .review(.unclear),"missing parent")
        check(ask(glasses,10,shelf + [.single(child)]) == .review(.unclear),"nested item counted loose")
        check(ask(glasses,11,shelf + [.insidePack(child,parent:one)]) == .review(.unclear),"multiple parents")
        let excess = (0..<7).map { _ in Observation.insidePack(UUID(),parent:pack) }
        check(ask(glasses,12,[.sealedPack(pack)] + excess) == .review(.unclear),"impossible contents")
        let phone = first.start(.phone)!
        check(ask(glasses,13,shelf) == .review(.switchFeed),"old camera")
        check(ask(phone,1,[.single(one),.single(two)]) == .suggestion(sealed:0,size:6,singles:2,visible:2),"new view")
        for (index,key) in [UUID(),nil].enumerated() {
            let mixed = ViewSnapshot(session:phone,sequence:index+2,capturedAt:now,product:product,
                                     tracks:[Track(product:product,observation:.single(one)),
                                             Track(product:key,observation:.single(two))])
            check(first.askVisible(mixed,now:now) == .review(.mixed),"mixed or unidentified product")
        }
        first.stop()
        check(ask(phone,2,shelf) == .review(.noView),"stopped")
        let resumed = first.start(.phone)!
        check(ask(phone,3,shelf) == .review(.switchFeed),"old session")
        first.revoke()
        check(ask(resumed,1,shelf) == .denied && first.start(.phone) == nil,"revoked")
        let status = String(decoding:try JSONEncoder().encode(first.health),as:UTF8.self)
        check(status == "\"paused\"" && second.health == .ready,"health data")
        print("Support ·",status)
        print("Passed",tests,"synthetic checks")
        ShelfChecks.run()
        StockChecks.run()
    }
}
