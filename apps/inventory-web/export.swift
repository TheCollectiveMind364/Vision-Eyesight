import Foundation
@main struct Export {
    static func main() throws {
        let lessons = InventoryGuide.lessons.map { ["id":$0.id, "title":$0.title, "text":$0.guidance, "basis":$0.basis.rawValue] }
        let cases = InventoryProblem.fullSet.map { ["id":$0.id,"industry":$0.industry.rawValue,"question":$0.question,"answer":$0.expected,"reason":$0.reason] }
        precondition(cases.count == 100)
        let json = try JSONSerialization.data(withJSONObject:["version":InventoryGuide.version,"lessons":lessons,"questions":cases], options:[.sortedKeys,.prettyPrinted])
        FileHandle.standardOutput.write(json)
    }
}
