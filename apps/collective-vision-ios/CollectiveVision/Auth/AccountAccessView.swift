import SwiftUI

/// Account entry point. Offline app functions remain available, but tenant-scoped
/// online features must wait for an authenticated, active business membership.
struct AccountAccessView<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @State private var email = ""
    @State private var password = ""
    @State private var session: SupabaseSession?
    @State private var memberships: [TenantMembership] = []
    @State private var isWorking = false
    @State private var errorMessage: String?
    @State private var hasCheckedSavedSession = false
    @State private var offlineMode = false

    private let client = try? SupabaseAuthClient()
    private let vault = SupabaseSessionVault()

    var body: some View {
        Group {
            if session != nil && !memberships.isEmpty {
                VStack(spacing: 0) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("CONNECTED BUSINESS").font(.caption2.weight(.bold)).tracking(1.2).foregroundStyle(HivePalette.copper)
                            Text(memberships.count == 1 ? "1 active membership" : "\(memberships.count) active memberships")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Sign out", action: signOut).font(.caption.weight(.semibold))
                    }
                    .padding(.horizontal).padding(.vertical, 8)
                    content()
                }
            } else if offlineMode {
                VStack(spacing: 0) {
                    Label("OFFLINE MODE · SHARED BUSINESS DATA UNAVAILABLE", systemImage: "wifi.slash")
                        .font(.caption2.weight(.bold)).foregroundStyle(.orange).padding(.vertical, 8)
                    content()
                }
            } else {
                signInPanel
            }
        }
        .task { await restoreSession() }
    }

    private var signInPanel: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("⬡").font(.system(size: 48)).foregroundStyle(HivePalette.copper)
                        Text("COLLECTIVE VISION").font(.title2.bold()).tracking(1)
                        Text("Sign in to connect this device to your business workspace.")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }.padding(.vertical, 12)
                }
                Section("Business account") {
                    TextField("Email", text: $email)
                        .textInputAutocapitalization(.never).keyboardType(.emailAddress).autocorrectionDisabled()
                    SecureField("Password", text: $password)
                    Button {
                        Task { await signIn() }
                    } label: {
                        HStack {
                            Spacer()
                            if isWorking { ProgressView() }
                            Text("Sign in securely")
                            Spacer()
                        }
                    }
                    .disabled(isWorking || email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password.isEmpty || client == nil)
                }
                if let errorMessage {
                    Section { Text(errorMessage).foregroundStyle(.orange) }
                }
                Section {
                    Button("Continue in offline mode") { offlineMode = true }
                        .frame(maxWidth: .infinity)
                }
                Section {
                    Label("Business access is verified by the server. This device's offline PIN does not grant online manager permissions.",
                          systemImage: "lock.shield")
                        .font(.caption).foregroundStyle(.secondary)
                    Text("You can still use offline glasses and device features. Shared inventory stays unavailable until you sign in with an active business membership.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Account access")
        }
    }

    @MainActor private func restoreSession() async {
        guard !hasCheckedSavedSession else { return }
        hasCheckedSavedSession = true
        guard let client, let saved = try? vault.load() else { return }
        isWorking = true
        defer { isWorking = false }
        do {
            let current = saved.needsRefresh ? try await client.refresh(saved) : saved
            let active = try await client.memberships(for: current)
            try vault.save(current)
            session = current
            memberships = active
            if active.isEmpty { errorMessage = "Your account is signed in, but it has no active business membership yet." }
        } catch {
            try? vault.clear()
            errorMessage = "Your saved session could not be verified. Please sign in again."
        }
    }

    @MainActor private func signIn() async {
        guard let client else { errorMessage = "Online account access is not configured on this build."; return }
        isWorking = true
        errorMessage = nil
        defer { isWorking = false }
        do {
            let authenticated = try await client.signIn(email: email, password: password)
            let active = try await client.memberships(for: authenticated)
            try vault.save(authenticated)
            session = authenticated
            memberships = active
            password = ""
            if active.isEmpty {
                errorMessage = "Sign-in succeeded, but no active business membership was found. Ask a business owner to add this account."
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    @MainActor private func signOut() {
        Task {
            if let session, let client { try? await client.signOut(session) }
            try? vault.clear()
            self.session = nil
            memberships = []
        }
    }
}
