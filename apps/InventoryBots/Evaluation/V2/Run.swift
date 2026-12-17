import Foundation
import CryptoKit
import FoundationModels

@main struct Run {
    struct Question: Codable { let id, industry, question: String }
    struct Row: Encodable {
        let id, status, path: String
        let answer, unit, explanation: String?
    }
    enum Invalid: Error { case usage, input }
    static func digest(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
    static func main() async throws {
        let args = CommandLine.arguments
        guard args.count == 7, let mode = Gate.Path(rawValue: args[1]),
              args[4].range(of: "^[a-f0-9]{40}$", options: .regularExpression) != nil,
              let index = Int(args[5]), (0...5).contains(index) else { throw Invalid.usage }
        let cpu = ProcessInfo.processInfo.environment["VISION_ENGINE"] == "cpu"
        let model = mode == .parser ? "none" : (cpu ? try await Device.identity() : "SystemLanguageModel.default (build ID unavailable)")
        let bytes = try Data(contentsOf: URL(fileURLWithPath: args[2]))
        guard bytes.count <= 1_000_000, let source = String(data: bytes, encoding: .utf8) else { throw Invalid.input }
        let output = URL(fileURLWithPath: args[3])
        let manifest = output.appendingPathExtension("manifest.json")
        guard !FileManager.default.fileExists(atPath: manifest.path),
              !FileManager.default.fileExists(atPath: output.path) else { throw Invalid.input }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        var rows = Data(), ids = Set<String>(), calls = 0, failures = 0
        var stages = [Gate.Stage:Int]()
        for line in source.split(whereSeparator: \.isNewline) {
            let data = Data(line.utf8)
            guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  Set(object.keys) == ["id","industry","question"] else { throw Invalid.input }
            let q = try JSONDecoder().decode(Question.self, from: data)
            guard !q.id.isEmpty, !q.question.isEmpty, ids.insert(q.id).inserted else { throw Invalid.input }
            var response: Data?
            if mode != .parser, let text = try? Gate.normalize(q.question), let spans = try? Gate.index(text), (1...12).contains(spans.count) {
                calls += 1
                do {
                    if cpu { response = try await Device.read(text, count: spans.count) }
                    else { response = try await Local.read(text) }
                }
                catch {
                    failures += 1
                    let issue = error as NSError
                    print("Inference failure", q.id, issue.domain, issue.code)
                }
            }
            let row: Row
            var stage = Gate.Stage.input
            switch Gate.evaluate(q.question, path: mode, json: response, stage: &stage) {
            case .number(let result):
                row = Row(id: q.id, status: "computed", path: mode.rawValue, answer: result.answer,
                          unit: result.unit, explanation: result.equation)
            case .clarify(let kind, let reason):
                row = Row(id: q.id, status: "clarify", path: mode.rawValue, answer: "UNKNOWN",
                          unit: nil, explanation: kind.rawValue + " · " + reason)
            }
            stages[stage,default:0] += 1
            rows.append(try encoder.encode(row))
            rows.append(10)
        }
        guard !ids.isEmpty else { throw Invalid.input }
        var system = utsname()
        uname(&system)
        let hardware = withUnsafeBytes(of: system.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
        let environment = ProcessInfo.processInfo.environment
        var metadata: [String:String] = [
            "weightsSHA256": mode == .parser ? "none" : (environment["VISION_WEIGHTS_SHA"] ?? "unavailable"),
            "runtime": mode == .parser ? "Swift" : (environment["VISION_RUNTIME"] ?? "unavailable"),
            "hardwareModel": environment["VISION_HARDWARE"] ?? "unavailable",
            "revision": args[4], "runIndex": String(index), "mode": mode.rawValue,
            "model": model,
            "os": ProcessInfo.processInfo.operatingSystemVersionString, "machine": hardware,
            "settings": mode == .parser ? "none" : cpu ? "loopback llama.cpp CPU, temperature 0, seed 42, max 256" : "fresh session, greedy, max 256 response tokens",
            "promptSHA256": mode == .parser ? "none" : digest(Data((cpu ? Device.prompt : Local.prompt).utf8)),
            "schemaSHA256": digest(try Data(contentsOf: URL(fileURLWithPath: args[6]))),
            "questionsSHA256": digest(bytes), "predictionsSHA256": digest(rows),
            "modelCalls": String(calls), "modelErrors": String(failures)
        ]
        if cpu && mode != .parser {
            for domain in Device.domains {
                metadata[domain.name + "SchemaSHA256"] = digest(Data(domain.signature.utf8))
            }
            let rules = Device.relationshipNotes.keys.sorted().map { $0 + "\n" + (Device.relationshipNotes[$0] ?? "") }
            metadata["relationshipNotesSHA256"] = digest(Data(rules.joined(separator:"\n").utf8))
            metadata["packPromptSHA256"] = digest(Data(Device.packPrompt.utf8))
            metadata["activityPromptSHA256"] = digest(Data(Device.activityPrompt.utf8))
            metadata["activityCorrectionSHA256"] = digest(Data((Device.correctionPrompt + "\n" + Device.activityHeader + "\n" + Device.correctionNote).utf8))
            metadata["movementPromptSHA256"] = digest(Data(Device.movementPrompt.utf8))
            metadata["activityPackagesSHA256"] = digest(Data((Device.activityPrompt + "\n" + Device.packageNote).utf8))
            metadata["fractionPromptSHA256"] = digest(Data(Device.fractionPrompt.utf8))
            metadata["activityRoles"] = Device.activityRoles.joined(separator:",")
            metadata["openPromptSHA256"] = digest(Data(Device.openPrompt.utf8))
            metadata["openRoles"] = Device.openRoles.joined(separator:",")
            metadata["emptyPromptSHA256"] = digest(Data(Device.emptyPrompt.utf8))
            metadata["emptyRoles"] = Device.emptyRoles.joined(separator:",")
            metadata["shelfPromptSHA256"] = digest(Data(Device.shelfPrompt.utf8))
            metadata["shelfRoles"] = Device.shelfRoles.joined(separator:",")
            metadata["packCue"] = Device.packCue
            metadata["correctionPromptSHA256"] = digest(Data(Device.correctionPrompt.utf8))
        }
        for stage in Gate.Stage.allCases { metadata["stage." + stage.rawValue] = String(stages[stage,default:0]) }
        try rows.write(to: output, options: .withoutOverwriting)
        try encoder.encode(metadata).write(to: manifest, options: .withoutOverwriting)
        print("Rows", ids.count, "model calls", calls, "model errors", failures)
    }
}
