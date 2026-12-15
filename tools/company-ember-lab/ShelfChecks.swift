import Foundation

enum ShelfChecks {
    static func run() {
        typealias ObjectBox = ShelfFrame.ObjectBox
        typealias Label = ShelfFrame.Label
        let scope = Scope(company:UUID(),location:UUID(),worker:UUID())
        let sku = UUID(), other = UUID()
        let start = Date(timeIntervalSince1970:1000)
        let row = StockFixture(company:scope.company,location:scope.location,product:sku,
                               units:12,revision:7,updated:start)
        let desk = CompanyDesk(scope:scope,catalog:[sku:6,other:12],records:[row])
        func object(_ x: Double, _ score: Double = 0.95, _ kind: ObjectBox.Kind = .single) -> ObjectBox {
            ObjectBox(bounds:.init(x:x,y:0.1,width:0.3,height:0.7),confidence:score,kind:kind)
        }
        func label(_ x: Double, _ score: Double = 0.98, key: UUID? = nil) -> Label {
            Label(bounds:.init(x:x,y:0.3,width:0.1,height:0.15),confidence:score,catalogKey:key ?? sku)
        }
        let left = object(0.1), right = object(0.6), a = label(0.2), b = label(0.7)
        var tests = 0
        func check(_ session: Session, _ seq: Int, _ boxes: [ObjectBox], _ labels: [Label],
                   _ expected: Reply, time: Double? = nil, age: Double = 0, product: UUID? = nil,
                   line: Int = #line) {
            let t = start.addingTimeInterval(time ?? Double(seq))
            let frame = ShelfFrame(session:session,sequence:seq,capturedAt:t.addingTimeInterval(-age),
                                   objects:boxes,labels:labels)
            let actual = desk.observe(frame,product:product ?? sku,now:t)
            guard actual == expected else { fatalError("Line \(line): \(actual) instead of \(expected)") }
            tests += 1
        }
        func compare(_ session:Session,_ time:Double,_ expected:StockAnswer,line:Int = #line) {
            let actual = desk.ask("Compare the two",in:session,product:sku,now:start.addingTimeInterval(time))
            guard actual == expected else { fatalError("Frame comparison failed at line \(line)") }
            tests += 1
        }
        let glasses = desk.start(.glasses)!
        let one = Reply.suggestion(sealed:0,size:6,singles:1,visible:1)
        let two = Reply.suggestion(sealed:0,size:6,singles:2,visible:2)
        check(glasses,1,[left,right],[a,b],.review(.steady))
        compare(glasses,1,.needView)
        check(glasses,1,[left,right],[a,b],.review(.noView))
        check(glasses,2,[right,left],[a,b],two)
        compare(glasses,2,.comparison(visible:2,recorded:12,revision:7))
        check(glasses,3,[left,right],[b,a],two)
        check(glasses,4,[left],[a],.review(.restart))
        compare(glasses,4,.needView)
        check(glasses,5,[left,right],[a,b],.review(.restart))
        print("Glasses ·",two.spoken)
        let phone = desk.start(.phone)!
        compare(glasses,4,.denied)
        check(glasses,6,[left],[a],.review(.switchFeed))
        check(phone,1,[left],[a],.review(.steady))
        check(phone,2,[object(0.12)],[a],one)
        check(phone,3,[left],[a],one)
        compare(phone,3,.comparison(visible:1,recorded:12,revision:7))
        check(phone,4,[],[],.review(.noView))
        compare(phone,4,.needView)
        check(phone,5,[left],[a],.review(.restart))
        print("Phone ·",one.spoken)
        let fresh = desk.start(.phone)!
        check(fresh,1,[],[a],.review(.identity))
        check(fresh,2,[left],[],.review(.unclear))
        check(fresh,3,[left,right],[a],.review(.unclear))
        check(fresh,4,[left,object(0.25)],[a,label(0.3)],.review(.unclear))
        check(fresh,5,[left,right],[a,a],.review(.unclear))
        check(fresh,6,[left],[b],.review(.unclear))
        check(fresh,7,[left],[label(0.35)],.review(.unclear))
        check(fresh,8,[object(-0.1)],[a],.review(.unclear))
        check(fresh,9,[left],[label(.nan)],.review(.unclear))
        check(fresh,10,[object(0.1,0.79)],[a],.review(.unclear))
        check(fresh,11,[left],[label(0.2,0.89)],.review(.unclear))
        check(fresh,12,[object(0.1,.nan)],[a],.review(.unclear))
        check(fresh,13,[left],[label(0.2,1.1)],.review(.unclear))
        check(fresh,14,[object(0.1,1,.package)],[a],.review(.unclear))
        check(fresh,15,[object(0.1,1,.unknown)],[a],.review(.unclear))
        check(fresh,16,[left],[label(0.2,key:other)],.review(.mixed))
        check(fresh,17,[left],[Label(bounds:a.bounds,confidence:1,catalogKey:nil)],.review(.mixed))
        check(fresh,18,[left],[a],.denied,product:UUID())
        check(fresh,19,[left],[a],.review(.noView),age:6)
        check(fresh,20,[left],[a],.review(.noView),age:-1)
        check(fresh,21,[left],[a],.review(.steady))
        check(fresh,22,[left],[a],.review(.restart),time:21)
        let gap = desk.start(.glasses)!
        check(gap,1,[left],[a],.review(.steady))
        check(gap,3,[left],[a],.review(.restart))
        let stable = desk.start(.glasses)!
        check(stable,1,[left],[a],.review(.steady))
        let foreign = Session(scope:Scope(company:UUID(),location:scope.location,worker:scope.worker),feed:.glasses)
        check(foreign,100,[left],[a],.denied)
        check(stable,2,[left],[a],one)
        desk.stop()
        check(stable,3,[left],[a],.review(.noView))
        let track = Track(product:sku,observation:.single(UUID()))
        let direct = desk.start(.phone)!
        let snapshot = ViewSnapshot(session:direct,sequence:1,capturedAt:start,product:sku,tracks:[track])
        do {
            guard desk.askVisible(snapshot,now:start) == one else { fatalError("Missing track") }
            tests += 1
        }
        check(direct,2,[left],[a],.review(.restart))
        let last = desk.start(.glasses)!
        check(last,1,[left],[a],.review(.steady))
        let alternate = ViewSnapshot(session:last,sequence:2,capturedAt:start,product:sku,tracks:[track])
        guard desk.askVisible(alternate,now:start) == .review(.restart) else { fatalError("Mixed input") }
        tests += 1
        desk.revoke()
        check(last,2,[left],[a],.denied)
        print("Passed",tests,"synthetic frame checks")
    }
}
