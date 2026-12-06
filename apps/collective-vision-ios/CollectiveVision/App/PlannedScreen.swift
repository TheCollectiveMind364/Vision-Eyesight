import SwiftUI

/// Placeholder for a tab that is designed but not built yet.
/// Says so plainly so no one mistakes it for a working feature.
struct PlannedScreen: View {
    let title: String
    let symbol: String
    let summary: String
    let steps: [String]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Image(systemName: symbol).font(.largeTitle).foregroundStyle(.tint)
                        Text(summary)
                    }
                    .padding(.vertical, 6)
                }
                Section("Planned flow") {
                    ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                        Label(step, systemImage: "\(index + 1).circle")
                    }
                }
                Section {
                    Label("Not built yet", systemImage: "hammer")
                        .foregroundStyle(.secondary)
                }
            }
            .scrollContentBackground(.hidden)
            .background(HivePalette.background)
            .navigationTitle(title)
            .toolbarBackground(HivePalette.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
    }
}
