import SwiftUI

struct AuthView: View {
    @ObservedObject var viewModel: AuthViewModel
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            Theme.heroGradient.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 22) {
                    header
                    modeSwitcher
                    formCard

                    if viewModel.screen == .login && viewModel.canUseBiometricsOnLogin {
                        biometricButton
                    }

                    if viewModel.screen == .login && viewModel.accounts.count > 1 {
                        savedAccountsStrip
                    }
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 32)
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .task {
            if scenePhase == .active { await viewModel.promptBiometricsIfNeeded() }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                Task { await viewModel.promptBiometricsIfNeeded() }
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 12) {
            Image(systemName: "paintpalette.fill")
                .font(.system(size: 38, weight: .semibold))
                .foregroundStyle(Color.white)
                .frame(width: 82, height: 82)
                .background(Color.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.28), lineWidth: 1)
                }
                .accessibilityHidden(true)

            Text(viewModel.headline)
                .font(.system(.title, design: .rounded, weight: .bold))
                .foregroundStyle(Color.white)
                .multilineTextAlignment(.center)

            Text(viewModel.subheadline)
                .font(.subheadline)
                .foregroundStyle(Color.white.opacity(0.86))
                .multilineTextAlignment(.center)
        }
    }

    // MARK: - Login / Sign Up Switcher

    private var modeSwitcher: some View {
        HStack(spacing: 6) {
            ForEach(AuthViewModel.Screen.allCases) { tab in
                let isSelected = viewModel.screen == tab
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        viewModel.screen = tab
                    }
                } label: {
                    Text(tab.rawValue)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(isSelected ? Theme.primary : Color.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background {
                            if isSelected {
                                Capsule().fill(Color.white)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Color.white.opacity(0.18), in: Capsule())
    }

    // MARK: - Form Card

    private var formCard: some View {
        VStack(spacing: 14) {
            if viewModel.screen == .register {
                IconTextField(
                    placeholder: "Full name",
                    systemImage: "person.text.rectangle.fill",
                    text: $viewModel.fullName,
                    capitalization: .words,
                    contentType: .name
                )

                IconTextField(
                    placeholder: "Studio / business name (optional)",
                    systemImage: "building.2.fill",
                    text: $viewModel.studioName,
                    capitalization: .words,
                    contentType: .organizationName
                )

                IconTextField(
                    placeholder: "Email address",
                    systemImage: "envelope.fill",
                    text: $viewModel.email,
                    keyboard: .emailAddress,
                    capitalization: .never,
                    disableAutocorrect: true,
                    contentType: .emailAddress
                )

                HStack {
                    Label("Role", systemImage: "briefcase.fill")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Picker("Role", selection: $viewModel.selectedRole) {
                        ForEach(viewModel.availableRoles, id: \.self) { role in
                            Text(role).tag(role)
                        }
                    }
                    .tint(Theme.blueAccent)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    Color(.tertiarySystemFill),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                )
            }

            IconTextField(
                placeholder: viewModel.screen == .login ? "Username or email" : "Username (min 3 chars)",
                systemImage: "person.fill",
                text: $viewModel.username,
                capitalization: .never,
                disableAutocorrect: true,
                contentType: .username
            )

            IconTextField(
                placeholder: viewModel.screen == .register ? "Password (min 6 chars, letter + number)" : "Password",
                systemImage: "lock.fill",
                text: $viewModel.password,
                isSecure: true,
                contentType: viewModel.screen == .register ? .newPassword : .password
            )

            if viewModel.screen == .register {
                IconTextField(
                    placeholder: "Confirm password",
                    systemImage: "lock.rotation",
                    text: $viewModel.confirmPassword,
                    isSecure: true,
                    contentType: .newPassword
                )
            }

            if let message = viewModel.errorMessage {
                Label(message, systemImage: "exclamationmark.circle.fill")
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isStaticText)
            }

            Button(viewModel.primaryButtonTitle) { viewModel.submit() }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.top, 4)

            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    viewModel.screen = (viewModel.screen == .login) ? .register : .login
                }
            } label: {
                Text(viewModel.screen == .login
                     ? "New to CraftStock? Create an account"
                     : "Already have an account? Log In")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.blueAccent)
            }
            .buttonStyle(.plain)
            .padding(.top, 2)
        }
        .padding(20)
        .background(
            Color(.systemBackground),
            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
        )
        .shadow(color: Color.black.opacity(0.18), radius: 20, x: 0, y: 10)
        .onSubmit { viewModel.submit() }
        .animation(.easeInOut(duration: 0.2), value: viewModel.errorMessage)
        .animation(.easeInOut(duration: 0.2), value: viewModel.screen)
    }

    // MARK: - Biometrics & Saved Accounts

    private var biometricButton: some View {
        Button {
            Task { await viewModel.authenticateWithBiometrics() }
        } label: {
            Label("Unlock with \(viewModel.biometricKind.displayName)", systemImage: viewModel.biometricKind.symbolName)
                .font(.headline)
                .foregroundStyle(Color.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.white.opacity(0.2), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.4), lineWidth: 1)
                }
        }
        .disabled(viewModel.isAuthenticatingWithBiometrics)
    }

    private var savedAccountsStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Saved Studio Accounts")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.white.opacity(0.85))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(viewModel.accounts) { account in
                        let isSelected = account.username.caseInsensitiveCompare(viewModel.username) == .orderedSame
                        Button {
                            viewModel.switchQuickAccount(account)
                        } label: {
                            HStack(spacing: 8) {
                                Text(account.initials)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(Theme.primary)
                                    .frame(width: 28, height: 28)
                                    .background(Color.white, in: Circle())
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(account.fullName)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.white)
                                    Text("@\(account.username)")
                                        .font(.caption2)
                                        .foregroundStyle(.white.opacity(0.8))
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(
                                Color.white.opacity(isSelected ? 0.30 : 0.14),
                                in: Capsule()
                            )
                            .overlay {
                                Capsule()
                                    .strokeBorder(Color.white.opacity(isSelected ? 0.75 : 0.2), lineWidth: 1)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

#Preview {
    AuthView(viewModel: AuthViewModel())
}
