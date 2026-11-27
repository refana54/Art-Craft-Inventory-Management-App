import SwiftUI

struct SettingsView: View {
    @ObservedObject var auth: AuthViewModel
    @ObservedObject var store: SupplyStore
    @StateObject private var viewModel: SettingsViewModel

    @State private var showingEditProfile = false
    @State private var showingChangePassword = false
    @State private var showingLogoutConfirmation = false
    @State private var showingDeleteAccountConfirmation = false
    @State private var showingResetConfirmation = false
    @State private var accountErrorMessage: String?

    init(auth: AuthViewModel, store: SupplyStore) {
        self.auth = auth
        self.store = store
        _viewModel = StateObject(wrappedValue: SettingsViewModel(auth: auth))
    }

    var body: some View {
        NavigationStack {
            List {
                profileHeaderSection
                accountManagementSection
                securitySection
                inventoryDataSection
                aboutSection
                logoutSection
            }
            .scrollContentBackground(.hidden)
            .background(Theme.screenBackground.ignoresSafeArea())
            .navigationTitle("Profile")
            .safeAreaInset(edge: .bottom) {
                Color.clear.frame(height: 88)
            }
            .sheet(isPresented: $showingEditProfile) {
                EditProfileSheet(auth: auth)
            }
            .sheet(isPresented: $showingChangePassword) {
                ChangePasswordSheet(auth: auth)
            }
            .confirmationDialog(
                "Log Out of CraftStock?",
                isPresented: $showingLogoutConfirmation,
                titleVisibility: .visible
            ) {
                Button("Log Out", role: .destructive) {
                    viewModel.logout()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("You will return to the Login / Sign Up screen.")
            }
            .confirmationDialog(
                "Delete This Account?",
                isPresented: $showingDeleteAccountConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete Account", role: .destructive) {
                    if let error = auth.deleteCurrentAccount() {
                        accountErrorMessage = error
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Removes your local account credentials from Keychain. Your studio inventory items remain saved.")
            }
            .confirmationDialog(
                "Load CraftStock Sample Catalog?",
                isPresented: $showingResetConfirmation,
                titleVisibility: .visible
            ) {
                Button("Load Sample Catalog", role: .destructive) {
                    store.resetToSampleCatalog()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This replaces current items with the 11 CraftStock art & craft sample products.")
            }
            .alert(
                "Account Notice",
                isPresented: Binding(
                    get: { accountErrorMessage != nil },
                    set: { if !$0 { accountErrorMessage = nil } }
                )
            ) {
                Button("OK", role: .cancel) { accountErrorMessage = nil }
            } message: {
                Text(accountErrorMessage ?? "")
            }
        }
    }

    // MARK: - Sections

    private var profileHeaderSection: some View {
        Section {
            HStack(spacing: 14) {
                Text(viewModel.initials)
                    .font(.system(.title3, design: .rounded, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 58, height: 58)
                    .background(Theme.primaryGradient, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .shadow(color: Theme.blueAccent.opacity(0.25), radius: 8, x: 0, y: 4)

                VStack(alignment: .leading, spacing: 3) {
                    Text(viewModel.displayName)
                        .font(.headline)
                    Text(viewModel.usernameTag)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.blueAccent)
                    Text("\(viewModel.studioName) • \(viewModel.email)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)
            }
            .padding(.vertical, 6)
        }
    }

    private var accountManagementSection: some View {
        Section("Account Management") {
            Button {
                showingEditProfile = true
            } label: {
                Label("Edit Profile Details", systemImage: "person.crop.circle.badge.checkmark")
            }

            Button {
                showingChangePassword = true
            } label: {
                Label("Change Password", systemImage: "key.fill")
            }

            Button {
                auth.logout(to: .register)
            } label: {
                Label("Create New Studio Account", systemImage: "person.badge.plus")
            }

            if auth.accounts.count > 1 {
                Menu {
                    ForEach(auth.accounts) { account in
                        Button {
                            auth.switchQuickAccount(account)
                            viewModel.logout()
                        } label: {
                            Label("\(account.fullName) (@\(account.username))", systemImage: "person.fill")
                        }
                    }
                } label: {
                    Label("Switch Account (\(auth.accounts.count))", systemImage: "arrow.left.arrow.right.circle")
                }
            }

            Button(role: .destructive) {
                showingDeleteAccountConfirmation = true
            } label: {
                Label("Delete Current Account", systemImage: "person.crop.circle.badge.xmark")
            }
        }
    }

    private var securitySection: some View {
        Section("Security & Preferences") {
            if auth.isBiometricAvailable {
                Toggle(isOn: $auth.biometricsEnabled) {
                    Label(
                        "Unlock with \(viewModel.biometricName)",
                        systemImage: auth.biometricKind.symbolName
                    )
                }
            }

            Toggle(isOn: $auth.autoLockOnBackground) {
                Label("Auto-Lock When App Closes", systemImage: "lock.shield.fill")
            }

            Button {
                viewModel.lockNow()
            } label: {
                Label("Lock Screen Now", systemImage: "lock.fill")
            }
        }
    }

    private var inventoryDataSection: some View {
        Section("Inventory Data & Export") {
            ShareLink(
                item: store.inventoryCSV(),
                subject: Text("CraftStock Inventory Export (CSV)")
            ) {
                Label("Export Inventory (CSV)", systemImage: "square.and.arrow.up")
            }

            Button {
                showingResetConfirmation = true
            } label: {
                Label("Load CraftStock Sample Catalog", systemImage: "arrow.clockwise")
            }
        }
    }

    private var aboutSection: some View {
        Section("About") {
            LabeledContent("Application", value: "CraftStock")
            LabeledContent("Studio", value: viewModel.studioName)
            LabeledContent("Version", value: viewModel.appVersion)
        }
    }

    private var logoutSection: some View {
        Section {
            Button(role: .destructive) {
                showingLogoutConfirmation = true
            } label: {
                HStack {
                    Spacer()
                    Label("Log Out", systemImage: "rectangle.portrait.and.arrow.right")
                        .font(.headline)
                    Spacer()
                }
            }
        }
    }
}

// MARK: - Edit Profile Sheet

private struct EditProfileSheet: View {
    @ObservedObject var auth: AuthViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var fullName: String
    @State private var email: String
    @State private var studioName: String
    @State private var role: String
    @State private var errorMessage: String?

    init(auth: AuthViewModel) {
        self.auth = auth
        _fullName = State(initialValue: auth.currentAccount?.fullName ?? "")
        _email = State(initialValue: auth.currentAccount?.email ?? "")
        _studioName = State(initialValue: auth.currentAccount?.studioName ?? "CraftStock Studio")
        _role = State(initialValue: auth.currentAccount?.role ?? "Studio Owner")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Profile Information") {
                    TextField("Full Name", text: $fullName)
                        .textContentType(.name)
                    TextField("Email Address", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Studio / Business Name", text: $studioName)
                        .textContentType(.organizationName)
                    Picker("Role", selection: $role) {
                        ForEach(auth.availableRoles, id: \.self) { option in
                            Text(option).tag(option)
                        }
                    }
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                            .font(.footnote)
                    }
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if let error = auth.updateProfile(
                            fullName: fullName,
                            email: email,
                            studioName: studioName,
                            role: role
                        ) {
                            errorMessage = error
                        } else {
                            dismiss()
                        }
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

// MARK: - Change Password Sheet

private struct ChangePasswordSheet: View {
    @ObservedObject var auth: AuthViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var currentPassword = ""
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Verify & Update Password") {
                    SecureField("Current Password", text: $currentPassword)
                        .textContentType(.password)
                    SecureField("New Password (min 6 chars, letter + number)", text: $newPassword)
                        .textContentType(.newPassword)
                    SecureField("Confirm New Password", text: $confirmPassword)
                        .textContentType(.newPassword)
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                            .font(.footnote)
                    }
                }
            }
            .navigationTitle("Change Password")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Update") {
                        if let error = auth.changePassword(
                            currentPassword: currentPassword,
                            newPassword: newPassword,
                            confirmNewPassword: confirmPassword
                        ) {
                            errorMessage = error
                        } else {
                            dismiss()
                        }
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

#Preview {
    SettingsView(auth: AuthViewModel(), store: .preview)
}
