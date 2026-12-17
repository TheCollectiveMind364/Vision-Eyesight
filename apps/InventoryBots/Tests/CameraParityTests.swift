import Foundation

#if COUNTER_CLI
@main struct CameraCases {
    static func main() throws { try runCameraCases(CommandLine.arguments[1]) }
}
#else
import Testing
@testable import BotCore

@Test func objectHintsOnlyWhenTheBarcodeCannotIdentifyTheView() throws {
    for codes in [["0200000000011"], ["0200000000011","0200000000028"], ["0200000000012"], []] {
        var hints = 0
        let result = try ProductObservation.inspect(isActive: { true }, codes: { codes },
            text: { [.init("ORBIT OATS", 1)] }, classify: { hints += 1; return [.init("can", 1)] })
        #expect(hints == (result.codes.isEmpty ? 1 : 0))
        #expect(result.answer(.label).contains(result.codes.count > 1 ? "different barcodes" : "ORBIT OATS"))
    }
}

@Test func codeAnswersDoNotWaitForTextOrCarryItForward() throws {
    for question in [ProductObservation.Question.code, .describe] {
        let result = try ProductObservation.inspect(question: question, isActive: { true },
            codes: { ["0200000000011"] }, text: { Issue.record("unneeded OCR"); return [] },
            classify: { Issue.record("unneeded hint"); return [] })
        #expect(result.answer(question).contains("0200000000011"))
        #expect(result.answer(.label).contains("unavailable"))
    }
    let front = try ProductObservation.inspect(question: .describe, isActive: { true }, codes: { [] },
        text: { [.init("TEA", 1)] }, classify: { [] })
    #expect(front.answer(.describe).contains("TEA"))
}

@Test func sharedPhoneSession() throws {
    let suite = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
    try runCameraCases(suite.appendingPathComponent("../Evaluation/CameraParity/cases.tsv").path)
}
#endif

private struct CaseFailure: Error { let reason: String }
private func runCameraCases(_ path: String) throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: directory) }
    var held: FrontDraft?
    var review: PracticeReview?
    var bot = CameraConversation()
    _ = bot.start()
    var pending: CameraConversation.Reading?
    let a = "0200000000011", b = "0200000000028"
    let input = try String(contentsOfFile: path, encoding: .utf8)
    var checked = 0
    for row in input.split(separator: "\n") where !row.hasPrefix("#") {
        let fields = row.split(separator: "\t").map(String.init)
        guard fields.count == 5 else { throw CaseFailure(reason: String(row)) }
        let time = Double(fields[0])! / 1000, arg = fields[2], expected = fields[3]
        let view = CameraScene(grid: Array(repeating: arg == "blank" ? 230 : 80, count: 144), portrait: true)
        var outcome: String?
        switch fields[1] {
        case "read", "move":
            let request = bot.preview(view, now: time)
            if let request { pending = request }
            if fields[1] == "read" { outcome = request == nil ? "skip" : "start" }
        case "result":
            let codes = ["upc":["200000000011"], "A":[a], "B":[b], "X":[a,b], "invalid":["0200000000012"]]
            let lines = ["F","can","small"].contains(arg) ? ["ORBIT OATS",arg == "small" ? "250 mL" : "750 mL"] : []
            let words: [ProductObservation.Candidate] = arg.hasPrefix("front:")
                ? arg.dropFirst(6).split(separator: "|").map { .init(String($0), 0.95) }
                : arg == "stack" ? [
                .init("Cranberrry Soda", 0.95, top: 0.6), .init("Dry", 0.9, top: 0.4),
                .init("NORTH VALE", 0.9, top: 0.2), .init("DRY (72)", 0.9, top: 0.3),
                .init("330 mL", 1), .init("Nutrition Facts", 1)
            ] : lines.map { .init($0, 0.9) }
            let evidence = ProductObservation(lines: words, barcodes: codes[arg] ?? [],
                                               categories: arg == "can" ? [.init("can", 0.9)] : [])
            bot.receive(evidence, for: pending!, now: time)
            pending = nil
        case "hold":
            bot.holdFront(now: time)
            held = bot.draft
            outcome = held?.choices.joined(separator: " / ") ?? "reject"
        case "proposal":
            bot.holdFront(now: time)
            held = bot.draft
            outcome = (bot.draft ?? bot.partial)?.proposedName ?? "none"
        case "edit":
            if let held { bot.editFront(held, now: time) }
            outcome = bot.editingName ? "editing" : "reject"
        case "inspect":
            bot.holdFront(now: time)
            held = bot.draft
            if let part = bot.partial { outcome = "partial " + part.lines.joined(separator: " ") }
            else if let held { outcome = (held.incomplete ? "limited " : "ready ") + held.choices.joined(separator: " / ") }
            else { outcome = "none" }
        case "notice": outcome = bot.nameNotice ?? "clear"
        case "choices": outcome = bot.draft?.choices.joined(separator: " / ") ?? "clear"
        case "submit", "temporary":
            if let held { bot.submitName(held, name: arg, persist: fields[1] == "submit", now: time) }
            outcome = bot.awaitingCode != nil ? "recheck" : bot.nameNotice ?? "reject"
            bot.clearNameNotice()
        case "retry": if let held { bot.retryFront(held, now: time) }
        case "stored": outcome = String(bot.shelfCount ?? -1)
        case "ask": bot.ask(arg)
        case "compare":
            let code = arg == "B" ? b : a
            bot.compare(code, now: time)
            outcome = bot.comparison == code ? "comparing" : "reject"
        case "select": outcome = bot.confirm(arg, for: a, now: time) ? "accept" : "reject"
        case "open": _ = bot.start(shelf: try PracticeShelf(directory: directory))
        case "review":
            review = bot.review(arg)
            outcome = review?.profile.summary ?? "reject"
        case "save":
            outcome = review.map { bot.accept($0, persist: true, now: time) } == true ? "saved" : "reject"
        case "forget":
            outcome = bot.savedCard.map { bot.forget($0, now: time) } == true ? "removed" : "reject"
        case "expire": bot.expire(now: time)
        case "shield": bot.shield()
        case "stop": bot.stop()
        case "reset": _ = bot.start()
        default: fatalError("Unsupported event")
        }
        let actual = outcome ?? bot.answer ?? "clear"
        let exact = fields[4].replacingOccurrences(of: "\\n", with: "\n")
        guard actual == exact, actual.contains(expected), expected != "count" || !actual.contains(where: \.isNumber) else {
            throw CaseFailure(reason: "\(row) returned \(actual)")
        }
        checked += 1
        #if COUNTER_CLI
        print(fields[0], fields[1], actual.replacingOccurrences(of: "\n", with: "\\n"))
        #endif
    }
    guard checked >= 466 else { throw CaseFailure(reason: "Incomplete session") }
}
