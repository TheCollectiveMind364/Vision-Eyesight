import SwiftUI
import SwiftData

struct CurriculumView: View {
    @Query(sort: \Bot.name) private var bots: [Bot]
    @State private var selected = "Counter"
    @State private var run: Task<Void, Never>?
    @State private var results: [String: Trial] = [:]
    @State private var attempted = 0

    private struct Trial {
        let reply: String?
        let grade: InventoryProblem.Grade
    }

    private var problems: [InventoryProblem] { InventoryProblem.cases }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Practice set v" + InventoryProblem.version).font(.title2.bold())
                Text("Fictional cases only. Each question starts a fresh local chat. No tools run and no results are saved.")
                Picker("Bot", selection: $selected) {
                    ForEach(bots) { bot in Text(bot.name).tag(bot.name) }
                }.disabled(run != nil).onChange(of: selected) { clear() }
                HStack {
                    if run == nil {
                        Button("Run 16 cases") { start() }
                            .buttonStyle(.borderedProminent)
                            .disabled(!bots.contains { $0.name == selected })
                    } else {
                        Button("Stop test") { stop() }
                        ProgressView(value: Double(attempted), total: Double(problems.count))
                    }
                }
                let hits = problems.filter { p in p.references.contains { $0.id == p.topic } }.count
                Text("Guide matches · \(hits)/\(problems.count) in the first two topics")
                Text("Bot score · " + score(problems)).font(.headline)
                Text("Exact means a single correct number or UNKNOWN. Review includes wrong answers and extra wording. Unavailable means no draft.").font(.caption)
                ForEach(Industry.allCases) { industry in
                    let cases = problems.filter { $0.industry == industry }
                    Divider()
                    Text(industry.rawValue).font(.headline)
                    Text(score(cases)).font(.caption)
                    ForEach(cases) { problem in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(problem.id + " · " + problem.question)
                            if let result = results[problem.id] {
                                Text(result.grade.rawValue + " · " + (result.reply ?? "No model answer"))
                                    .font(.callout.bold()).textSelection(.enabled)
                            }
                            DisclosureGroup("Answer and reasoning") {
                                Text(problem.expected + " · " + problem.reason)
                                Text("Expected guide topic · " + problem.topic)
                                Text("Retrieved · " + problem.references.map(\.id).joined(separator: ", "))
                            }.font(.caption)
                        }.padding(.vertical, 5)
                    }
                }
            }.padding().frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Bot practice")
        .onDisappear { stop() }
    }

    private func score(_ cases: [InventoryProblem]) -> String {
        let trials = cases.compactMap { results[$0.id] }
        let exact = trials.filter { $0.grade == .exact }.count
        let missing = trials.filter { $0.grade == .unavailable }.count
        return "\(exact)/\(cases.count) exact · \(trials.count - exact - missing) review · \(missing) unavailable · \(cases.count - trials.count) left"
    }

    private func clear() { results = [:]; attempted = 0 }
    private func stop() { run?.cancel(); run = nil }

    private func start() {
        guard let bot = bots.first(where: { $0.name == selected }), run == nil else { return }
        clear()
        run = Task { @MainActor in
            for problem in problems {
                guard !Task.isCancelled else { return }
                let turn = ConversationTurn(bot.name, "You", problem.prompt)
                let reply = await inventoryDraft(bot, history: [turn],
                    reference: InventoryGuide.reference(for: problem.prompt))
                guard !Task.isCancelled else { return }
                results[problem.id] = Trial(reply: reply, grade: problem.grade(reply))
                attempted += 1
            }
            run = nil
        }
    }
}
