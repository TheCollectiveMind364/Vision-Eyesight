import SwiftUI

struct InventoryGuideView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Shared guidance · v" + InventoryGuide.version)
                        .font(.headline)
                    Text("Examples use fictional quantities. Check local policy and current records before acting.")
                        .foregroundStyle(.secondary)
                    TextField("Search by topic or question", text: $query)
                        .textFieldStyle(.roundedBorder)
                }
                let matches = query.isEmpty ? InventoryGuide.lessons : InventoryGuide.search(query)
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
