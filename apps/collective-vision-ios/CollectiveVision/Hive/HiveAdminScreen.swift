import SwiftUI

struct HiveAdminScreen: View {
    @Bindable var model: HiveNodeViewModel
    @State private var tokenDraft = ""
    @State private var selectedNodeIDForRevocation = ""
    @State private var showRevokeConfirmation = false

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
                            Button("Clear credentials and unsent messages", role: .destructive) {
                                model.forgetCredentials()
                                tokenDraft = ""
                            }
                            .font(.caption)
                        }
                    }
                }

                if !model.signingPublicKeyBase64.isEmpty {
                    GroupBox("Device signing identity") {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Public Ed25519 key")
                                .font(.caption.weight(.semibold))
                            Text(model.signingPublicKeyBase64)
                                .font(.system(.caption, design: .monospaced))
                                .textSelection(.enabled)
                            Text("This public key must match the trusted node registry entry. The private key stays in this iPhone's Keychain.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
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
                        if model.queuedMessageCount > 0 {
                            Text("ENCRYPTED OUTBOX • \\(model.queuedMessageCount) message(s) waiting to retry")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Color(red: 1.0, green: 0.78, blue: 0.28))
                        }
                        if model.isBusy {
                            ProgressView("Contacting Hive…")
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                if model.hasSavedCredentials {
                    GroupBox("Send a signed Hive message") {
                        VStack(alignment: .leading, spacing: 10) {
                            TextField("Recipient node ID", text: $model.recipientNodeIDInput)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .textFieldStyle(.roundedBorder)
                            TextField("Message", text: $model.messageBodyInput, axis: .vertical)
                                .lineLimit(2...5)
                                .textFieldStyle(.roundedBorder)
                            Button {
                                Task { await model.sendMessage() }
                            } label: {
                                Label("Sign and send message", systemImage: "paperplane.fill")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(Color(red: 0.72, green: 0.49, blue: 0.12))
                            .disabled(model.isBusy || model.recipientNodeIDInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || model.messageBodyInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                            Text("The recipient must be active in the same tenant and both nodes must be authorized for the messages scope.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                if !model.inboxMessages.isEmpty || model.inboxNextCursor != nil {
                    GroupBox("Hive inbox • \(model.inboxMessages.count) loaded") {
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(model.inboxMessages) { message in
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(message.id)
                                        .font(.subheadline.weight(.semibold))
                                        .textSelection(.enabled)
                                    Text("From: \(message.senderNodeID ?? "Unknown node") • \(message.scope ?? "message")")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Text("Status: \(message.status)")
                                        .font(.caption)
                                    HStack {
                                        Button("Mark processed") {
                                            Task { await model.acknowledge(message: message, status: "processed") }
                                        }
                                        .buttonStyle(.borderedProminent)
                                        .disabled(model.isBusy)
                                        Button("Reject") {
                                            Task { await model.acknowledge(message: message, status: "rejected") }
                                        }
                                        .buttonStyle(.bordered)
                                        .disabled(model.isBusy)
                                    }
                                }
                                if message.id != model.inboxMessages.last?.id {
                                    Divider()
                                }
                            }
                            if model.inboxNextCursor != nil {
                                Button {
                                    Task { await model.loadMoreInbox() }
                                } label: {
                                    Label("Load more messages", systemImage: "arrow.down.circle")
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.bordered)
                                .disabled(model.isBusy)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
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
                                    if node.role == .secondary && node.status == "pending" {
                                        Button {
                                            Task { await model.approveNode(nodeID: node.nodeId) }
                                        } label: {
                                            Label("Approve node", systemImage: "checkmark.shield")
                                        }
                                        .buttonStyle(.borderedProminent)
                                        .tint(Color(red: 0.72, green: 0.49, blue: 0.12))
                                        .disabled(model.isBusy)
                                    }
                                    if node.role == .secondary && node.status == "active" {
                                        Button("Revoke access", role: .destructive) {
                                            selectedNodeIDForRevocation = node.nodeId
                                            showRevokeConfirmation = true
                                        }
                                        .buttonStyle(.bordered)
                                        .disabled(model.isBusy)
                                    }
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
        .confirmationDialog(
            "Revoke access for \\(selectedNodeIDForRevocation)?",
            isPresented: $showRevokeConfirmation,
            titleVisibility: .visible
        ) {
            Button("Revoke node", role: .destructive) {
                let nodeID = selectedNodeIDForRevocation
                Task { await model.revokeNode(nodeID: nodeID) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This immediately blocks the node from heartbeat, messaging, inbox retrieval, and acknowledgements.")
        }
    }
}
