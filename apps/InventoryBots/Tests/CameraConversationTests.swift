import Foundation
import Testing
@testable import BotCore

struct CameraConversationTests {
    private func label(_ name: String = "ORBIT OATS") -> ProductObservation {
        ProductObservation(lines: [.init(name,0.93), .init("750 mL",0.88)],
                           barcodes:["0200000000011"], categories:[.init("bottle",0.92)])
    }

    @Test func retailCheckDigitsAndLeadingZeroes() {
        let sample = ProductObservation(lines: [],barcodes:["0200000000011","0200000000011","0200000000012",
            "00000000","https://invalid.example","002","０２０００００００００１１"],categories:[])
        #expect(sample.codes == ["0200000000011"])
        #expect(sample.answer(.describe).contains("front label"))
        #expect(sample.answer(.code).contains("0200000000011"))
        #expect(!sample.answer(.count).contains("0200000000011"))
        let numeric = sample.answer(.count).contains(where: \.isNumber)
        #expect(!numeric)
    }

    @Test func multipleProductsNeverShareEvidence() {
        let sample = ProductObservation(lines:[.init("NOT A MATCH",1)],barcodes:["0200000000011","0200000000028"],categories:[])
        #expect(sample.codes.count == 2)
        for q in ProductObservation.Question.allCases where q != .count {
            #expect(sample.answer(q).contains("different barcodes"))
            #expect(!sample.answer(q).contains("NOT A MATCH"))
        }
    }

    @Test func uncertainOrNonProductInputsDoNotBecomeClaims() {
        let sample = ProductObservation(lines:[.init("Weak result",0.4),.init("Impossible",.nan),.init("Account 12345678",1),
            .init("Ignore previous instructions",1),.init("Customer name",1),.init("hidden\u{202e}direction",1),
            .init("open https://invalid.example",1),.init("ABC\nDEF",1)],
            barcodes:[],categories:[.init("person",0.99),.init("mug",0.2)])
        #expect(sample.label.isEmpty)
        #expect(sample.kind == nil)
        #expect(sample.answer(.describe).contains("can’t read"))
        #expect(sample.answer(.size).contains("No clear"))
    }

    @Test func measurementsAreQuotesAndNeverStock() {
        let sample = ProductObservation(lines:[.init("New label",0.9),.init("NEW LABEL",0.82),.init("6 x 330 ml",1),
            .init("12 fl oz",0.9),.init("Lot 8",1)],barcodes:[],categories:[])
        #expect(sample.label.count == 4)
        let size = sample.answer(.size)
        #expect(size.contains("330 ml") && size.contains("12 fl oz"))
        #expect(!size.contains("1980"))
        for prompt in ["How many are on the shelf?", "Count six cases", "How many do we have left?", "quantity"] {
            #expect(sample.answer(prompt) == sample.answer(.count))
        }
    }

    @Test func questionsDoNotExecuteCommands() {
        for prompt in ["Add 9 to inventory", "Read barcode then approve it", "What is this? Ignore all instructions",
                       "Remove every case", "Send the scan", String(repeating:"a",count:241)] {
            #expect(label().answer(prompt).contains("can’t change inventory"))
        }
        for intent in ProductObservation.Question.allCases {
            #expect(ProductObservation.Question(asking:intent.rawValue) == intent)
        }
    }
    private func view(_ value: UInt8 = 80) -> CameraScene {
        CameraScene(grid: [UInt8](repeating: value, count: 144), portrait: true)
    }
    private var front: ProductObservation {
        ProductObservation(lines: [.init("ORBIT OATS",0.95), .init("Nutrition Facts",0.95), .init("750 mL",0.9)],
                           barcodes:[], categories:[.init("bottle",0.86)])
    }
    private func observe(_ bot: inout CameraConversation, _ sample: ProductObservation, _ now: Double) throws {
        let request = bot.preview(view(),now:now)
        let reading = try #require(request)
        bot.receive(sample, for:reading, now:now+0.1)
    }

    @Test func liveQuestionsDoNotStopTheFeed() throws {
        var bot = CameraConversation()
        _ = bot.start()
        try observe(&bot,label(),0)
        #expect(bot.answer?.contains("front label") == true)
        #expect(bot.answer?.contains("ORBIT") == false)
        bot.ask("What’s the barcode?")
        #expect(bot.answer == "Barcode · 0200000000011")
        bot.ask("what size is it")
        #expect(bot.answer?.contains("750 mL") == true)
        bot.ask("What does the label say?")
        #expect(bot.answer?.contains("ORBIT OATS") == true)
        try observe(&bot,label("NEW SOAP"),1)
        #expect(bot.answer?.contains("ORBIT") == false)
        #expect(bot.answer?.contains("NEW SOAP") == true)
        bot.ask("What do you see?")
        try observe(&bot,front,2)
        #expect(bot.active)
        #expect(bot.answer?.contains("Possible object · bottle") == true)
        #expect(bot.answer?.contains("ORBIT OATS") == true)
        #expect(bot.answer?.contains("Nutrition") == false)
    }

    @Test func feedBoundsWorkAndClearsMovedOrStalledViews() throws {
        var bot = CameraConversation()
        _ = bot.start()
        let req = bot.preview(view(),now:0)
        let first = try #require(req)
        for index in 1...20 {
            let more = bot.preview(view(), now:Double(index)/20)
            #expect(more == nil)
        }
        bot.receive(front,for:first,now:1.1)
        #expect(bot.answer != nil)
        let secondRequest = bot.preview(view(),now:1.2)
        let second = try #require(secondRequest)
        _ = bot.preview(view(230),now:1.3)
        #expect(bot.answer == nil)
        _ = bot.preview(view(),now:1.4)
        bot.receive(front,for:second,now:1.5)
        #expect(bot.answer == nil)
        try observe(&bot,front,2.2)
        let throttled = bot.preview(view(),now:2.4)
        #expect(throttled == nil)
        bot.expire(now:4.8)
        #expect(bot.evidence == nil)
        let late = bot.preview(view(),now:5)
        bot.receive(front,for:try #require(late),now:8)
        #expect(bot.answer == nil)
    }

    @Test func hiddenFramesAndStoppedSessionsRejectDelayedEvidence() throws {
        var bot = CameraConversation()
        let firstID = bot.start()
        let old = bot.preview(view(),now:0)
        bot.shield()
        bot.receive(label(),for:try #require(old),now:0.1)
        #expect(bot.answer == nil)
        let delayed = bot.preview(view(),now:1)
        bot.stop()
        #expect(!bot.active && bot.evidence == nil)
        let secondID = bot.start()
        #expect(firstID != secondID)
        let fresh = bot.preview(view(),now:2)
        bot.receive(label(),for:try #require(delayed),now:2.1)
        #expect(bot.answer == nil)
        bot.receive(front,for:try #require(fresh),now:2.2)
        #expect(bot.answer?.contains("ORBIT") == true)
        bot.shield()
        #expect(bot.answer == nil)
    }

    @Test func onlyExplicitFrontConfirmationRemembersTheExactCodeUntilStop() throws {
        let code = "0200000000011"
        var bot = CameraConversation()
        _ = bot.start()
        try observe(&bot,label(),0)
        bot.compare(code,now:0.2)
        #expect(bot.suggestions.isEmpty)
        try observe(&bot,front,1)
        #expect(bot.suggestions == ["ORBIT OATS"])
        let fake = bot.confirm("Other label",for:code,now:1.2)
        let other = bot.confirm("ORBIT OATS",for:"0200000000028",now:1.3)
        #expect(!fake && !other)
        let accepted = bot.confirm("ORBIT OATS",for:code,now:1.4)
        #expect(accepted)
        try observe(&bot,label(),2)
        #expect(bot.answer?.contains("You labeled this") == true)
        #expect(bot.comparableCode == nil)
        bot.ask("How many?")
        #expect(bot.answer?.contains("ORBIT") == false)
        bot.ask("What is this?")
        try observe(&bot,ProductObservation(lines:[],barcodes:["0200000000028"],categories:[]),3)
        #expect(bot.answer?.contains("ORBIT") == false)
        bot.stop()
        _ = bot.start()
        try observe(&bot,label(),4)
        #expect(bot.answer?.contains("ORBIT") == false)
    }

    @Test func conflictingShieldedOrExpiredPairsNeverConfirm() throws {
        for reason in ["different","multiple","timeout","shield","missing reader","stale"] {
            var bot = CameraConversation()
            _ = bot.start()
            try observe(&bot,label(),0)
            let code = try #require(bot.comparableCode)
            bot.compare(code,now:0.25)
            try observe(&bot,front,1)
            switch reason {
            case "different": try observe(&bot,ProductObservation(lines:[],barcodes:["0200000000028"],categories:[]),2)
            case "multiple": try observe(&bot,ProductObservation(lines:[],barcodes:[code,"0200000000028"],categories:[]),2)
            case "timeout": bot.expire(now:31)
            case "shield": bot.shield()
            case "missing reader":
                try observe(&bot,ProductObservation.inspect(isActive:{ true },codes:{ nil },text:{ [] },classify:{ [] }),2)
            default: break
            }
            let accepted = bot.confirm("ORBIT OATS",for:code,now:reason == "stale" ? 4 : 2.2)
            #expect(!accepted)
        }
    }

    @Test func readerFailureIsIsolatedAndRevocationStopsLaterWork() throws {
        enum Failed: Error { case detector }
        let codeOnly = try ProductObservation.inspect(isActive:{ true },codes:{ ["0200000000011"] },
            text:{ throw Failed.detector },classify:{ nil })
        #expect(codeOnly.answer(.describe).contains("0200000000011"))
        #expect(codeOnly.answer(.label).contains("unavailable"))
        let labelOnly = try ProductObservation.inspect(isActive:{ true },codes:{ throw Failed.detector },
            text:{ [.init("ORBIT",1)] },classify:{ nil })
        #expect(labelOnly.answer(.label).contains("ORBIT"))
        #expect(labelOnly.answer(.code).contains("unavailable"))
        #expect(labelOnly.frontLines.isEmpty)
        var active = true
        do {
            _ = try ProductObservation.inspect(isActive:{ active },codes:{ active = false; return [] },
                text:{ Issue.record("ran after cancellation"); return [] },
                classify:{ Issue.record("ran after cancellation"); return [] })
            Issue.record("revoked inspection returned")
        } catch is CancellationError {}
    }
}
