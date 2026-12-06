import SwiftUI

struct HiveAdminScreen: View {
    @Bindable var model: HiveNodeViewModel
    @State private var tokenDraft = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("COLLECTIVE VISION")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(Color(red: 1.0, green: 0.78, blue: 0.28))
                    Text("HIVE NODE CONTROL")
                        .font(.caption.weight(.semibold))
                        .tracking(2)
                        .foregroundStyle(.secondary)
                }

                GroupBox("This iPhone's node identity") {
                    VStack(alignment: .leading, spacing: 12) {
                        TextField("Node ID provisioned by the Hive administrator", text: $model.nodeIDInput)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .textFieldStyle(.roundedBorder)
                        SecureField("Bearer token (stored in Keychain)", text: $tokenDraft)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .textFieldStyle(.roundedBorder)
                        Button {
                            let token = tokenDraft
                            tokenDraft = ""
                            Task { await model.configure(token: token) }
                        } label: {
                            Label("Save credentials and connect", systemImage: "lock.shield")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Color(red: 0.72, green: 0.49, blue: 0.12))
                        .disabled(model.isBusy)
                        if model.hasSavedCredentials {
                            Button {
                                Task { await model.refresh() }
                            } label: {
                                Label("Refresh node status", systemImage: "arrow.clockwise")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                            .disabled(model.isBusy)
                            Button("Clear this device's saved credentials", role: .destructive) {
                                model.forgetCredentials()
                                tokenDraft = ""
                            }
                            .font(.caption)
                        }
                    }
                }

                GroupBox("Hive connection") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(model.roleText)
                            .font(.title3.weight(.bold))
                            .foregroundStyle(Color(red: 1.0, green: 0.78, blue: 0.28))
                        Text(model.statusText)
                            .font(.subheadline)
                            .textSelection(.enabled)
                        if model.isBusy {
                            ProgressView("Contacting Hive…")
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                if !model.nodes.isEmpty {
                    GroupBox("Connected node registry") {
                        VStack(alignment: .leading, spacing: 12) {
                            ForEach(model.nodes) { node in
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(node.nodeId).font(.headline)
                                        Spacer()
                                        Text(node.role == .primaryAdmin ? "PRIMARY / ADMIN" : "SECONDARY")
                                            .font(.caption2.weight(.bold))
                                            .foregroundStyle(.secondary)
                                    }
                                    Text("Status: \(node.status)")
                                        .font(.subheadline)
                                    Text("Last heartbeat: \(node.lastSeenAt ?? "Not yet seen")")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Text("Capabilities: \(node.capabilities.joined(separator: ", "))")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                if node.id != model.nodes.last?.id {
                                    Divider()
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                Text("Admin access is assigned by Render's trusted node registry. This screen cannot grant itself admin privileges. Credentials stay in this iPhone's Keychain and are never shared with Android.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Hive")
    }
}
