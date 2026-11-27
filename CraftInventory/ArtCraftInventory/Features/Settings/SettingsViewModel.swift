import Foundation

@MainActor
final class SettingsViewModel: ObservableObject {
    private let auth: AuthViewModel

    init(auth: AuthViewModel) {
        self.auth = auth
    }

    var biometricName: String { auth.biometricKind.displayName }

    var displayName: String {
        auth.currentAccount?.fullName ?? "CraftStock User"
    }

    var usernameTag: String {
        if let account = auth.currentAccount {
            return "@\(account.username) • \(account.role)"
        }
        return "Studio Member"
    }

    var studioName: String {
        auth.currentAccount?.studioName ?? "CraftStock Studio"
    }

    var email: String {
        auth.currentAccount?.email ?? "studio@craftstock.local"
    }

    var initials: String {
        auth.currentAccount?.initials ?? "CS"
    }

    var appVersion: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(version) (\(build))"
    }

    func lockNow() {
        auth.lock()
    }

    func logout() {
        auth.logout()
    }
}
