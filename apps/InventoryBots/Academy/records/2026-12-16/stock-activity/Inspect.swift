import Foundation

@main struct Inspect {
    static func main() {
        while let line = readLine() {
            let cols = line.components(separatedBy:"\t")
            let q = cols[4]
            var stage = Gate.Stage.input
            let decision = Gate.evaluate(q, path:.parser, json:nil, stage:&stage)
            print(cols[0],stage.rawValue,InventorySolver.solve(q).explanation ?? "unsupported", String(describing:decision).prefix(98))
        }
    }
}
