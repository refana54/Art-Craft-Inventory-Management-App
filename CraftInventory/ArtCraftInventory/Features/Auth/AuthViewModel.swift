import Foundation

/// Drives CraftStock Login, Sign Up, biometric unlock, and account management.
@MainActor
final class AuthViewModel: ObservableObject {
    enum Screen: String, CaseIterable, Identifiable {
        case login = "Log In"
        case register = "Sign Up"
        var id: String { rawValue }
    }

    @Published private(set) var isAuthenticated = false
    @Published var screen: Screen {
        didSet {
            if oldValue != screen {
                errorMessage = nil
                password = ""
                confirmPassword = ""
            }
        }
    }
    @Published private(set) var biometricKind: BiometricKind
    @Published private(set) var isAuthenticatingWithBiometrics = false
    @Published private(set) var currentAccount: UserAccount?
    @Published private(set) var accounts: [UserAccount] = []

    // Login / Sign Up fields
    @Published var fullName = ""
    @Published var studioName = ""
    @Published var email = ""
    @Published var username = ""
    @Published var password = ""
    @Published var confirmPassword = ""
    @Published var selectedRole = "Studio Owner"
    @Published var errorMessage: String?

    // Persisted security preferences
    @Published var biometricsEnabled: Bool {
        didSet { defaults.set(biometricsEnabled, forKey: Self.biometricsEnabledKey) }
    }
    @Published var autoLockOnBackground: Bool {
        didSet { defaults.set(autoLockOnBackground, forKey: Self.autoLockKey) }
    }

    let availableRoles = ["Studio Owner", "Inventory Manager", "Artist", "Warehouse Lead"]

    private let biometrics: BiometricAuthenticating
    private let credentials: CredentialStoring
    private let defaults: UserDefaults
    private var hasPromptedForBiometrics = false
    private var didExplicitlyLogout = false

    private static let biometricsEnabledKey = "craftstock.biometrics.enabled"
    private static let autoLockKey = "craftstock.autolock.background"

    init(
        biometrics: BiometricAuthenticating = BiometricService(),
        credentials: CredentialStoring = CredentialStore(),
        defaults: UserDefaults = .standard
    ) {
        self.biometrics = biometrics
        self.credentials = credentials
        self.defaults = defaults
        self.biometricKind = biometrics.kind

        if defaults.object(forKey: Self.biometricsEnabledKey) == nil {
            defaults.set(true, forKey: Self.biometricsEnabledKey)
        }
        if defaults.object(forKey: Self.autoLockKey) == nil {
            defaults.set(false, forKey: Self.autoLockKey)
        }
        self.biometricsEnabled = defaults.bool(forKey: Self.biometricsEnabledKey)
        self.autoLockOnBackground = defaults.bool(forKey: Self.autoLockKey)

        let existingAccounts = credentials.allAccounts
        self.accounts = existingAccounts
        self.currentAccount = credentials.activeAccount
        self.screen = credentials.hasCredentials ? .login : .register
        self.username = credentials.storedUsername ?? ""
    }

    var isBiometricAvailable: Bool {
        biometricKind != .unavailable && credentials.hasCredentials
    }

    var canUseBiometricsOnLogin: Bool {
        isBiometricAvailable && biometricsEnabled
    }

    var headline: String {
        screen == .register ? "Create CraftStock Account" : "Welcome to CraftStock"
    }

    var subheadline: String {
        switch screen {
        case .register:
            return "Set up your studio profile to manage supplies, stock alerts, and analytics."
        case .login:
            if let name = currentAccount?.fullName, !name.isEmpty {
                return "Sign in as \(name) or switch accounts to access your inventory."
            }
            return "Sign in to manage your art & craft inventory."
        }
    }

    var primaryButtonTitle: String {
        screen == .register ? "Create Account" : "Log In"
    }

    // MARK: - Auth Actions

    /// Offers biometrics once per lock cycle (skipped right after explicit logout).
    func promptBiometricsIfNeeded() async {
        guard screen == .login,
              canUseBiometricsOnLogin,
              !hasPromptedForBiometrics,
              !didExplicitlyLogout else { return }
        hasPromptedForBiometrics = true
        await authenticateWithBiometrics()
    }

    func authenticateWithBiometrics() async {
        guard canUseBiometricsOnLogin, !isAuthenticatingWithBiometrics else { return }
        isAuthenticatingWithBiometrics = true
        errorMessage = nil
        defer { isAuthenticatingWithBiometrics = false }

        do {
            try await biometrics.authenticate(reason: "Unlock your CraftStock studio inventory")
            if let active = credentials.activeAccount {
                currentAccount = active
                completeAuthentication()
            } else {
                errorMessage = "Please sign up or log in with a password first."
            }
        } catch let error as BiometricError {
            if error != .cancelled && error != .fallbackRequested {
                errorMessage = error.localizedDescription
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func submit() {
        switch screen {
        case .register: signUp()
        case .login: login()
        }
    }

    func switchQuickAccount(_ account: UserAccount) {
        credentials.setActiveAccount(username: account.username)
        currentAccount = account
        username = account.username
        password = ""
        errorMessage = nil
    }

    /// Locks the current session (can be unlocked via biometrics or password).
    func lock() {
        guard isAuthenticated else { return }
        isAuthenticated = false
        didExplicitlyLogout = false
        hasPromptedForBiometrics = false
        biometricKind = biometrics.kind
        screen = credentials.hasCredentials ? .login : .register
        username = currentAccount?.username ?? credentials.storedUsername ?? ""
        password = ""
        confirmPassword = ""
        errorMessage = nil
    }

    /// Signs out of the active user session and returns to the Login / Sign Up screen.
    func logout(to targetScreen: Screen? = nil) {
        isAuthenticated = false
        didExplicitlyLogout = true
        hasPromptedForBiometrics = false
        biometricKind = biometrics.kind
        let destination = targetScreen ?? (credentials.hasCredentials ? .login : .register)
        screen = destination
        if destination == .register {
            fullName = ""
            studioName = ""
            email = ""
            username = ""
        } else {
            username = currentAccount?.username ?? credentials.storedUsername ?? ""
        }
        password = ""
        confirmPassword = ""
        errorMessage = nil
    }

    // MARK: - Account Management Actions

    func updateProfile(fullName: String, email: String, studioName: String, role: String) -> String? {
        guard let targetUsername = currentAccount?.username else {
            return "No active account found."
        }
        if fullName.trimmed.isEmpty {
            return CredentialValidationError.fullNameRequired.localizedDescription
        }
        if !CredentialValidator.isValidEmail(email.trimmed) {
            return CredentialValidationError.invalidEmail.localizedDescription
        }
        do {
            let updated = try credentials.updateProfile(
                for: targetUsername,
                fullName: fullName,
                email: email,
                studioName: studioName,
                role: role
            )
            currentAccount = updated
            accounts = credentials.allAccounts
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    func changePassword(currentPassword: String, newPassword: String, confirmNewPassword: String) -> String? {
        guard let targetUsername = currentAccount?.username else {
            return "No active account found."
        }
        if let validationError = CredentialValidator.validatePasswordChange(
            newPassword: newPassword,
            confirmation: confirmNewPassword
        ) {
            return validationError.localizedDescription
        }
        do {
            let changed = try credentials.changePassword(
                for: targetUsername,
                currentPassword: currentPassword,
                newPassword: newPassword
            )
            return changed ? nil : CredentialValidationError.incorrectCurrentPassword.localizedDescription
        } catch {
            return error.localizedDescription
        }
    }

    func deleteCurrentAccount() -> String? {
        guard let targetUsername = currentAccount?.username else {
            return "No active account found."
        }
        do {
            try credentials.deleteAccount(username: targetUsername)
            accounts = credentials.allAccounts
            currentAccount = credentials.activeAccount
            isAuthenticated = false
            didExplicitlyLogout = true
            hasPromptedForBiometrics = false
            screen = credentials.hasCredentials ? .login : .register
            username = credentials.storedUsername ?? ""
            password = ""
            confirmPassword = ""
            fullName = ""
            email = ""
            studioName = ""
            errorMessage = nil
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    // MARK: - Private

    private func login() {
        guard let account = credentials.authenticate(identifier: username, password: password) else {
            errorMessage = "Incorrect username/email or password."
            password = ""
            return
        }
        currentAccount = account
        accounts = credentials.allAccounts
        completeAuthentication()
    }

    private func signUp() {
        if let validationError = CredentialValidator.validateSignUp(
            fullName: fullName,
            email: email,
            username: username,
            password: password,
            confirmation: confirmPassword
        ) {
            errorMessage = validationError.localizedDescription
            return
        }

        do {
            let created = try credentials.registerAccount(
                fullName: fullName,
                email: email,
                studioName: studioName,
                role: selectedRole,
                username: username,
                password: password
            )
            currentAccount = created
            accounts = credentials.allAccounts
            fullName = ""
            email = ""
            studioName = ""
            completeAuthentication()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func completeAuthentication() {
        isAuthenticated = true
        didExplicitlyLogout = false
        screen = .login
        password = ""
        confirmPassword = ""
        errorMessage = nil
    }
}
