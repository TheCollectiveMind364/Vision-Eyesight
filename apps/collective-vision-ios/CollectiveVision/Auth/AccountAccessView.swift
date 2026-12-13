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
    /// The business this person is working in. Required before content when they have several.
    @State private var activeBusiness: TenantMembership?

    private let client = try? SupabaseAuthClient()
    private let vault = SupabaseSessionVault()
    private let businessStore = ActiveBusinessStore()

    var body: some View {
        Group {
            if session != nil, let business = activeBusiness {
                VStack(spacing: 0) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("CONNECTED BUSINESS").font(.caption2.weight(.bold)).tracking(1.2).foregroundStyle(HivePalette.copper)
                            Text("\(business.displayName) · \(business.roleLabel)")
                                .font(.caption.weight(.semibold))
                        }
                        Spacer()
                        if memberships.count > 1 {
                            Button("Switch") { activeBusiness = nil }.font(.caption.weight(.semibold))
                        }
                        Button("Sign out", action: signOut).font(.caption.weight(.semibold))
                    }
                    .padding(.horizontal).padding(.vertical, 8)
                    content()
                        .environment(\.activeBusiness, business)
                        .environment(\.sessionUserId, session?.user.id)
                }
            } else if session != nil && !memberships.isEmpty {
                businessPicker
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

    /// Explicit business choice when the account belongs to more than one (issue #70).
    private var businessPicker: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(memberships.sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }) { membership in
                        Button { choose(membership) } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(membership.displayName).font(.body.weight(.semibold)).foregroundStyle(.primary)
                                    Text(membership.roleLabel).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                            }
                        }
                    }
                } header: {
                    Text("Choose a business")
                } footer: {
                    Text("Your account belongs to more than one business. Inventory you see and change will belong to the one you choose. You can switch later.")
                }
                Section {
                    Button("Sign out", role: .destructive, action: signOut)
                }
            }
            .navigationTitle("Which business?")
        }
    }

    @MainActor private func choose(_ membership: TenantMembership) {
        activeBusiness = membership
        if let user = session?.user.id { businessStore.save(membership.tenantId, for: user) }
    }

    /// Picks the business automatically when there's only one, or a still-valid saved choice.
    @MainActor private func resolveBusiness(for user: UUID) {
        switch ActiveBusinessResolution.resolve(memberships, savedTenantId: businessStore.load(for: user)) {
        case .selected(let membership): choose(membership)
        case .needsChoice: activeBusiness = nil; businessStore.clear(for: user)
        case .none: activeBusiness = nil
        }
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
            resolveBusiness(for: current.user.id)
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
            resolveBusiness(for: authenticated.user.id)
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
            activeBusiness = nil
        }
    }
}

// MARK: - Active business for the rest of the app

private struct ActiveBusinessKey: EnvironmentKey {
    static let defaultValue: TenantMembership? = nil
}

private struct SessionUserKey: EnvironmentKey {
    static let defaultValue: UUID? = nil
}

extension EnvironmentValues {
    /// The signed-in business, or nil in offline mode. Shared inventory calls must be
    /// scoped to this tenant; the server re-checks membership on every request.
    var activeBusiness: TenantMembership? {
        get { self[ActiveBusinessKey.self] }
        set { self[ActiveBusinessKey.self] = newValue }
    }

    /// Signed-in user id for a verified business context. Nil in offline mode.
    var sessionUserId: UUID? {
        get { self[SessionUserKey.self] }
        set { self[SessionUserKey.self] = newValue }
    }
}
