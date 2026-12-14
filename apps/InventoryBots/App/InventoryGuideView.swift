import SwiftUI

struct InventoryGuideView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    @State private var industry: Industry?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Shared guidance · v" + InventoryGuide.version)
                        .font(.headline)
                    Text("Examples use fictional quantities. Check local policy and current records before acting.")
                        .foregroundStyle(.secondary)
                    NavigationLink("Practice and test the bots") { CurriculumView() }
                    Picker("Industry", selection: $industry) {
                        Text("All topics").tag(nil as Industry?)
                        ForEach(Industry.allCases) { Text($0.rawValue).tag(Optional($0)) }
                    }
                    TextField("Search by topic or question", text: $query)
                        .textFieldStyle(.roundedBorder)
                }
                let topics = query.isEmpty ? InventoryGuide.lessons : InventoryGuide.search(query)
                let matches = topics.filter { topic in
                    industry?.lessons.contains(where: { $0.id == topic.id }) ?? true
                }
                if matches.isEmpty {
                    Text("No matching topic. Try barcode, six-pack, delivery or variance.")
                }
                ForEach(matches) { lesson in
                    DisclosureGroup(lesson.title) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(lesson.guidance)
                            Text(lesson.citation).font(.caption).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled).padding(.vertical, 6)
                    }
                }
            }
            .navigationTitle("Inventory guide")
            .toolbar { Button("Done") { dismiss() } }
        }
        #if os(macOS)
        .frame(minWidth: 560, minHeight: 560)
        #endif
    }
}
