import Foundation
@main struct Preview {
 static func main() async throws {
  while let q = readLine() {
   let s = try Gate.normalize(q)
   guard let plan = try? Gate.plan(s) else { print("No plan"); continue }
   let labels = try await Device.read(s,count:Gate.index(s).count)
   let names = try JSONDecoder().decode([String].self,from:labels)
   let scope = Device.domain(s)?.name ?? "-"
   if case .number = Gate.evaluate(q,path:.both,json:labels) {
    print("OK",scope)
   } else {print(scope,names.joined(separator:","),"vs",plan.labels.joined(separator:","))}
  }
 }
}
