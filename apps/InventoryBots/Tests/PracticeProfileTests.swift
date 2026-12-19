import Foundation
import Testing
@testable import BotCore

struct PracticeProfileTests {
    private let code = "0200000000011"
    private let other = "0200000000028"
    private func read(_ words: [String], _ codes: [String] = []) -> ProductObservation {
        ProductObservation(lines: words.map { .init($0, 0.94) }, barcodes: codes, categories: [.init("bottle", 0.8)])
    }
    private func temp() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: false)
        return url
    }

    @Test func longerFlavorIsNotAnImprovement() throws {
        let first = try #require(FrontDraft(read(["NORTH BANK", "PEAR JUICE"]), code: code, source: UUID(), now: 1))
        let different = try #require(FrontDraft(read(["NORTH BANK", "APPLE LIME JUICE"]), code: code, source: UUID(), now: 2))
        #expect(!different.improves(first))
    }

    @Test func repeatedViewsAndPackageQuestions() {
        var votes = RepeatedCode()
        func vote(_ code: String?, now: TimeInterval) -> Bool { votes.read(code, now: now) }
        #expect(!vote(code, now: 0))
        #expect(!vote(code, now: 0))
        #expect(vote("200000000011", now: 1))
        #expect(!vote(nil, now: 2))
        #expect(!vote(code, now: 3))
        #expect(!vote(other, now: 4))
        #expect(!vote(other, now: 6.5))
        #expect(!vote("0200000000029", now: 7))
        #expect(!vote("0200000000029", now: 8))
        #expect(!RetailCode.equivalent("12345670", "0000012345670"))
        #expect(LabelCue.display("BAY ROAD IPA iTea") == "Bay Road IPA iTea")
        let names = ["River Pear Soda", "River Pear Soda Six Pack", "River Lime Soda"]
        #expect(LabelCue.prompt(["RIVER"], names: names) == nil)
        #expect(LabelCue.prompt(["River", "Pear Soda"], names: names) == "Is that one item or a multipack? Show the package barcode.")
        #expect(LabelCue.prompt(["River Lime Soda"], names: names) == "Could this be River Lime Soda? Show the barcode to check.")
        #expect(LabelCue.prompt(["River Orange Soda"], names: names) == nil)
    }

    @Test func extractOnlyReviewedFrontAndUnambiguousMeasurement() throws {
        let obs = read(["NORTH", "LEMON TEA", "Net wt 350 g", "Nutrition Facts", "customer@example.org"])
        let card = try #require(obs.profile(code, "NORTH LEMON TEA"))
        #expect(card.summary == "NORTH LEMON TEA · 350 g · Possible bottle")
        #expect(obs.profile(code, "Nutrition Facts") == nil)
        #expect(obs.profile(code, "not on label") == nil)
        #expect(obs.profile("0200000000012", "NORTH") == nil)
        #expect(read(["TEA", "Serving size 100 mL"]).profileSize.isEmpty)
        #expect(read(["TEA", "6 x 250 mL"]).profileSize.isEmpty)
        #expect(read(["TEA", "250 mL", "12 fl oz"]).profileSize.isEmpty)
        #expect(read(["TEA"], [other]).profile(code, "TEA") == nil)
    }

    @Test func independentStorageRejectsStaleWritersAndCorruption() throws {
        let dir = try temp(), separate = try temp()
        defer { try? FileManager.default.removeItem(at: dir); try? FileManager.default.removeItem(at: separate) }
        let card = try #require(read(["TEA", "500 mL", "Nutrition Facts"]).profile(code, "TEA"))
        var first = try PracticeShelf(directory: dir), stale = first
        let saved = first.change(card, forget: false)
        #expect(saved)
        let alternate = try #require(read(["OTHER"]).profile(code, "OTHER"))
        let replaced = first.change(alternate, forget: false)
        #expect(!replaced)
        let wrongRemoval = first.change(alternate, forget: true)
        #expect(!wrongRemoval)
        let collision = stale.change(alternate, forget: false)
        #expect(!collision)
        #expect(try PracticeShelf(directory: separate).count == 0)
        let file = dir.appendingPathComponent("practice-v1.tsv")
        let text = try String(contentsOf: file, encoding: .utf8)
        #expect(text == "CounterPractice/1\n0200000000011\tTEA\t500 mL\tbottle")
        #expect(first.suggestion(read(["TEA", "500 mL"])) != nil)
        #expect(first.suggestion(read(["TEA", "LEMON", "500 mL"])) == nil)
        #expect(first.suggestion(read(["TEA", "500 mL"], ["0200000000012"])) == nil)
        #expect(first.suggestion(read(["TEA", "500 mL"], [other])) == nil)
        for bad in ["", "bad", text + "\n" + String(text.split(separator: "\n")[1]), String(repeating: "x", count: 32769)] {
            try Data(bad.utf8).write(to: file)
            #expect(throws: (any Error).self) { try PracticeShelf(directory: dir) }
            let removed = first.change(card, forget: true)
            #expect(!removed)
            #expect(try String(contentsOf: file, encoding: .utf8) == bad)
        }
    }

    @Test func staleAndSessionOnlyChoicesDoNotPersist() throws {
        let dir = try temp()
        defer { try? FileManager.default.removeItem(at: dir) }
        let scene = CameraScene(grid: Array(repeating: 80, count: 144), portrait: true)
        for stamp in [0.8,1.2,3.5,31.0] {
            var bot = CameraConversation()
            _ = bot.start(shelf: try PracticeShelf(directory: dir))
            let scan = bot.preview(scene, now: 0)
            let initial = try #require(scan)
            bot.receive(read([], [code]), for: initial, now: 0.1)
            bot.compare(code, now: 0.2)
            let next = bot.preview(scene, now: 1)
            let front = try #require(next)
            bot.receive(read(["TEA","500 mL"]), for: front, now: 1.1)
            let choice = try #require(bot.review("TEA"))
            let result = bot.accept(choice, persist: stamp != 1.2, now: stamp)
            #expect(result == (stamp == 1.2))
            bot.stop()
            let afterStop = bot.accept(choice, persist: true, now: 1.4)
            #expect(!afterStop)
            #expect(try PracticeShelf(directory: dir).count == 0)
        }
    }

    @Test func wholeNameSuggestionKeepsRawSpellingAndAllowsAReviewedEdit() throws {
        let original = read(["RIDGE FARM", "Fresh", "Apricopt Juice", "Fresh (31)", "Net vol 300 mL"])
        let item = try #require(FrontDraft(original, code: code, source: UUID(), now: 1))
        #expect(item.lines.last == "Apricopt Juice")
        #expect(item.choices == ["RIDGE FARM Fresh Apricot Juice", "Fresh Apricot Juice", "Apricot Juice"])
        #expect(item.profile("RIDGE FARM Apricot Nectar")?.summary == "RIDGE FARM Apricot Nectar · 300 mL · Possible bottle")
        #expect(FrontDraft.spelling("APRICOPT Apricopt apricopt ApriCopt 90proof") == "APRICOT Apricot apricot ApriCopt 90proof")
        #expect(FrontDraft.spelling("Vanila") == "Vanilla")
        for bad in ["", "abc\ndef", "private@example.org", "Nutrition Facts", "300 mL", "12345678", String(repeating: "x", count: 65)] {
            #expect(item.profile(bad) == nil)
        }
        for bad in [read(["Nutrition Facts"]), read(["Best served cold"]), read(["FARM"], [other]), read(["FARM"], ["0200000000012"])] {
            #expect(FrontDraft(bad, code: code, source: UUID(), now: 1) == nil)
        }
    }

    @Test func recheckCannotOutliveCancelStopOrDifferentBarcode() throws {
        let dir = try temp()
        defer { try? FileManager.default.removeItem(at: dir) }
        let still = CameraScene(grid: Array(repeating: 80, count: 144), portrait: true)
        for action in ["cancel", "stop", "conflict", "invalid", "switch"] {
            var bot = CameraConversation()
            _ = bot.start(shelf: try PracticeShelf(directory: dir))
            let first = bot.preview(still, now: 0)
            bot.receive(read([], [code]), for: try #require(first), now: 0.1)
            bot.compare(code, now: 0.2)
            let next = bot.preview(still, now: 1)
            bot.receive(read(["FARM TEA"]), for: try #require(next), now: 1.1)
            bot.holdFront(now: 1.1)
            let draft = try #require(bot.draft)
            bot.submitName(draft, name: "FARM TEA", persist: true, now: 4)
            #expect(bot.awaitingCode != nil)
            let check = bot.preview(still, now: 5)
            if action == "cancel" { bot.cancelComparison() }
            if action == "stop" { bot.stop() }
            if action == "switch" { _ = bot.start() }
            let codes = action == "conflict" ? [code, other] : (action == "invalid" ? [code,"0200000000012"] : [code])
            bot.receive(read([], codes), for: try #require(check), now: 5.1)
            bot.submitName(draft, name: "FARM TEA", persist: true, now: 5.2)
            #expect(bot.draft == nil && bot.awaitingCode == nil)
            #expect(try PracticeShelf(directory: dir).count == 0)
        }
    }
}
