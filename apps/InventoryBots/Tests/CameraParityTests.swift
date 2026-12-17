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
            let codes = ["A":[a], "B":[b], "X":[a,b], "invalid":["0200000000012"]]
            let evidence = ProductObservation(lines: arg == "F" ? [.init("ORBIT OATS", 0.9),.init("750 mL", 0.9)] : [],
                                               barcodes: codes[arg] ?? [], categories: [])
            bot.receive(evidence, for: pending!, now: time)
            pending = nil
        case "ask": bot.ask(arg)
        case "compare":
            bot.compare(a, now: time)
            outcome = bot.comparison == a ? "comparing" : "reject"
        case "select": outcome = bot.confirm(arg, for: a, now: time) ? "accept" : "reject"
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
    guard checked >= 93 else { throw CaseFailure(reason: "Incomplete session") }
}
