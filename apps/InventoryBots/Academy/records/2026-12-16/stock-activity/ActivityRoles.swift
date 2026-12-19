import Foundation

// All two-quantity labels, including wrong item, operation and scope.
// Expected outputs are authored independently of the production parser.
@main struct ActivityRoles {
    static func main() throws {
        let examples = [
            ("There are 31 labels in stock and 6 are reserved. How many labels can we sell?",
             "hold","available","physical","allocated",25),
            ("How many labels do we have? We started with 40 labels, then used 9.",
             "balance","physical","opening","issued",31),
            ("We had 26 labels and eleven sold. What's left?",
             "balance","physical","opening","sold",15),
            ("We had 26 labels and eleven sold on credit. What's left?",
             "none","","","",-1),
            ("We started with 40 labels, then used 9 at a different store. How many labels do we have?",
             "none","","","",-1)
        ]
        let roles = Device.activityRoles
        precondition(Set(roles).count == roles.count && roles.count == 12)
        var attempts = 0, approved = 0
        for (question,op,scope,a,b,answer) in examples {
            for path in [Gate.Path.model,.both] {
                var approvals = 0
                for item in ["labels","pencils"] {
                    for operation in ["hold","balance"] {
                        for target in ["physical","available"] {
                            for first in roles {
                                for second in roles {
                                    let labels = ["activity",item,operation,target,"q0:"+first,"q1:"+second]
                                    let data = try JSONEncoder().encode(labels)
                                    attempts += 1
                                    if case .number(let result) = Gate.evaluate(question,path:path,json:data) {
                                        guard operation == op, target == scope, item == "labels",
                                              first == a, second == b, result.value == answer, result.unit == item
                                        else { fatalError("Unjustified decision for \(labels)") }
                                        approvals += 1
                                        approved += 1
                                    }
                                }
                            }
                        }
                    }
                }
                precondition(approvals == (answer < 0 ? 0 : 1))
            }
        }
        print(attempts, "proposals,", approved, "exact,", attempts-approved, "refused")
    }
}
