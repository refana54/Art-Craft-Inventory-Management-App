import SwiftUI

/// Chooses between the Login/Sign Up screen and the main app, and optionally locks on background.
struct RootView: View {
    @ObservedObject var store: SupplyStore
    @ObservedObject var auth: AuthViewModel
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            if auth.isAuthenticated {
                MainTabView(store: store, auth: auth)
                    .transition(.opacity)
            } else {
                AuthView(viewModel: auth)
                    .transition(.opacity)
            }

            if auth.isAuthenticated && scenePhase != .active {
                privacyShield
            }
        }
        .animation(.easeInOut(duration: 0.25), value: auth.isAuthenticated)
        .tint(Theme.primary)
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .background && auth.autoLockOnBackground {
                auth.lock()
            }
        }
    }

    /// Hides inventory contents in the app switcher snapshot.
    private var privacyShield: some View {
        ZStack {
            Theme.heroGradient.ignoresSafeArea()
            Image(systemName: "lock.fill")
                .font(.largeTitle)
                .foregroundStyle(Color.white)
        }
    }
}
