import Foundation

/// Evaluation-only contract for the CPU model's relationship prompts.
/// Run against developer-authored TSV files. Never supply a private test set.
@main struct DomainChecks {
    struct Issue: Error { let detail: String }
    static func check(_ ok: Bool, _ detail: String) throws {
        guard ok else { throw Issue(detail: detail) }
    }

    static func main() throws {
        var examples = 0, controls = 0, rejected = 0
        let marker = try NSRegularExpression(pattern: #"\[q([0-9]+):[^\]]+\]"#)
        for domain in Device.domains {
            let lines = domain.instructions.components(separatedBy: "\n")
            var tasks = Set<String>()
            for (i, line) in lines.enumerated() where line.contains("[q0:") {
                let tag = "\(domain.name) line \(i + 1)"
                let matches = marker.matches(in: line, range: NSRange(line.startIndex..., in: line))
                try check(i + 1 < lines.count && !matches.isEmpty, tag)
                let roles = try JSONDecoder().decode([String:String].self, from: Data(lines[i+1].utf8))
                let scope = roles["scope"] ?? ""
                try check(domain.scopes.contains(scope) && roles.count == matches.count + 1, tag)
                tasks.insert(scope)
                for (n, match) in matches.enumerated() {
                    let id = (line as NSString).substring(with: match.range(at: 1))
                    try check(id == String(n) && domain.roles.contains(roles["q" + id] ?? ""), tag)
                }
                examples += 1
            }
            try check(tasks.isSuperset(of: Set(domain.scopes).subtracting(["missing", "conflict"])),
                      "Undemonstrated scope in \(domain.name)")
        }
        for file in CommandLine.arguments.dropFirst() {
            for line in try String(contentsOfFile: file, encoding: .utf8).split(separator: "\n") {
                let row = line.components(separatedBy: "\t")
                try check(row.count == 5, "Malformed developer case")
                let q = row[4]
                guard let text = try? Gate.normalize(q), let domain = Device.domain(text),
                      let plan = try? Gate.plan(text), domain.scopes.contains(plan.scope) else { continue }
                let labels = plan.labels
                let original = try JSONEncoder().encode(labels)
                func refused(_ json: Data?) -> Bool {
                    if case .clarify = Gate.evaluate(q, path: .both, json: json) { return true }
                    return false
                }
                if row[2] == "?" {
                    try check(refused(original), "Original safety objection released for \(row[0])")
                    continue
                }
                guard case .number(let value) = Gate.evaluate(q, path: .both, json: original) else {
                    throw Issue(detail: "Cannot verify positive \(row[0])")
                }
                try check(value.answer == row[2] && value.unit == row[3], "Value/unit mismatch \(row[0])")
                controls += 1
                var variants = [Array(labels.dropLast()), labels + [labels.last!]]
                for idx in labels.indices {
                    let options = idx == 0 ? domain.scopes : domain.roles.map { "q\(idx-1):" + $0 }
                    try check(options.contains(labels[idx]), "Unrepresentable label \(labels[idx]) for \(row[0])")
                    for option in options where labels[idx] != option {
                        var bad = labels
                        bad[idx] = option
                        variants.append(bad)
                    }
                }
                try check(refused(nil), "No proposal accepted for \(row[0])")
                rejected += 1
                for bad in variants {
                    try check(refused(try JSONEncoder().encode(bad)), "Accepted \(bad) for \(row[0])")
                    rejected += 1
                }
            }
        }
        try check(controls > 0, "Supply developer test files with answerable relationships")
        print("Examples", examples, "positive controls", controls, "invalid proposals refused", rejected)
    }
}
