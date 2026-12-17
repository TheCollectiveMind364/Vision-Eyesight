import Foundation

@main enum CheckCapacity {
    static func main() throws {
        let dir = URL(fileURLWithPath: CommandLine.arguments[1])
        var book = try PracticeShelf(directory: dir)
        precondition(book.count == 128)
        let first = book["0200000000011"]!
        let next = PracticeProfile(code: "0200000000004", name: "NORTH TEA", size: "250 mL", package: "can")
        precondition(!book.change(next, forget: false))
        precondition(book.change(first, forget: true))
        precondition(book.change(next, forget: false))
        let reopened = try PracticeShelf(directory: dir)
        precondition(reopened.count == 128 && reopened[first.code] == nil && reopened[next.code] == next)
        print("Swift passed capacity, removal, replacement and reload")
    }
}
