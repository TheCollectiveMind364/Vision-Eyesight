import Foundation
import Testing
@testable import CollectiveVision

struct VisualReferenceTests {
    private func vector(_ x: Float, _ y: Float) -> Data { [x, y].withUnsafeBytes { Data($0) } }
    @Test func rejectsUnrelatedAndAmbiguousMatches() {
        let water = VisualReference(name: "Water", data: vector(1, 0), isBox: false)
        let juice = VisualReference(name: "Juice", data: vector(0, 1), isBox: false)
        #expect(VisualReference.match(vector(1, 0.1), among: [water, juice]) == "Water")
        #expect(VisualReference.match(vector(0, 1), among: [water]) == nil)
        #expect(VisualReference.match(vector(1, 0), among: [water, water]) == nil)
        #expect(VisualReference.match(vector(0, 0), among: [water]) == nil)
        #expect(VisualReference.match(Data([1]), among: [water]) == nil)
    }
}
