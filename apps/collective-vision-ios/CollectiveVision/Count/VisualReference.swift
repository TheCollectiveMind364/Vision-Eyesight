import Foundation

struct VisualReference: Sendable {
    let name: String
    let data: Data
    let isBox: Bool
    var identity: UUID? = nil

    // Provisional similarity thresholds for suggestions only. A single saved
    // product must still meet the absolute cutoff. Reject near-ties.
    static func match(_ probe: Data, among candidates: [Self]) -> String? {
        guard !probe.isEmpty, probe.count.isMultiple(of: 4) else { return nil }
        var first = -Float.infinity, second = -Float.infinity
        var winner: String?
        var scores: [UUID: (String, Float)] = [:]
        for candidate in candidates where candidate.data.count == probe.count {
            let score = candidate.data.withUnsafeBytes { (a: UnsafeRawBufferPointer) in
                probe.withUnsafeBytes { (b: UnsafeRawBufferPointer) -> Float in
                    var dot: Float = 0, aa: Float = 0, bb: Float = 0
                    for i in stride(from: 0, to: a.count, by: 4) {
                        let x = a.loadUnaligned(fromByteOffset: i, as: Float.self)
                        let y = b.loadUnaligned(fromByteOffset: i, as: Float.self)
                        dot += x * y
                        aa += x * x
                        bb += y * y
                    }
                    return dot / (aa * bb).squareRoot()
                }
            }
            guard score.isFinite else { continue }
            let key = candidate.identity ?? UUID()
            if score > (scores[key]?.1 ?? -.infinity) { scores[key] = (candidate.name, score) }
        }
        for (name, score) in scores.values {
            if score > first {
                second = first
                first = score
                winner = name
            } else { second = max(second, score) }
        }
        return first >= 0.82 && first - second >= 0.05 ? winner : nil
    }
}
