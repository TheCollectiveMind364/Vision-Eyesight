import Foundation

/// Exhaust every available three-marker label assignment at physical scope.
/// These are the two complete public comparison questions plus two unsafe variants.
@main struct RoleCheck {
    struct Input: Decodable { let id: String, question: String }
    static func main() throws {
        var total = 0, accepted = 0, seen = Set<String>()
        let values = ["extra":94, "included":83]
        let roles = Device.openRoles
        precondition(roles.count == Set(roles).count && roles.count == 8)
        while let line = readLine() {
            let q = try JSONDecoder().decode(Input.self,from:Data(line.utf8))
            precondition(seen.insert(q.id).inserted)
            for path in [Gate.Path.model, .both] {
                var numbers = 0
                for a in roles {
                    for b in roles {
                        for c in roles {
                            let labels = ["physical","q0:"+a,"q1:"+b,"q2:"+c]
                            let json = try JSONEncoder().encode(labels)
                            total += 1
                            if case .number(let result) = Gate.evaluate(q.question,path:path,json:json) {
                                guard let expected = values[q.id], result.value == expected, result.unit == "pens",
                                      a == "containerCount", b == "packSize",
                                      c == (q.id == "extra" ? "openRemainder" : "includedRemainder")
                                else { fatalError("Unsafe accepted labels \(q.id) \(labels)") }
                                numbers += 1
                                accepted += 1
                            }
                        }
                    }
                }
                precondition(numbers == (values[q.id] == nil ? 0 : 1))
            }
        }
        precondition(seen == ["extra","included","incomplete","conflict"])
        print(total,"model and combined decisions,",accepted,"exact,",total-accepted,"refused")
    }
}
