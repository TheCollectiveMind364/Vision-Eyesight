import Foundation

@main struct CameraCases {
    static func main() throws {
        var bot = CameraConversation()
        _ = bot.start()
        var pending: CameraConversation.Reading?
        let a = "0200000000011", b = "0200000000028"
        let input = try String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8)
        for row in input.split(separator: "\n") where !row.hasPrefix("#") {
            let fields = row.split(separator: "\t").map(String.init)
            precondition(fields.count == 4)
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
            precondition(actual.contains(expected) && (expected != "count" || !actual.contains(where: \.isNumber)), "\(row) returned \(actual)")
            print(fields[0], fields[1], expected)
        }
    }
}
