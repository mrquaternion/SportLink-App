//
//  SigninView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-07.
//

import SwiftUI
import FirebaseAuth

enum AuthRoute: Hashable {
    case signin, signup
}

struct SigninView: View {
    @Environment(\.colorScheme) var colourScheme
    @EnvironmentObject var signinVM: SigninVM
    @EnvironmentObject var signupVM: SignupVM
    
    @StateObject private var googleAndAppleVM = GoogleAndAppleAuthVM()
    
    @State private var isPasswordVisible = false
    @State private var isResetPasswordTapped = false
    @State private var showResetPasswordMessage = false
    @State private var showPrivacyPolicy = false
    @State private var showTermsOfService = false
    
    @Binding var path: [AuthRoute]
    @Binding var showOnboarding: Bool
    
    let onStateChange: (AuthenticationState) -> Void
    
    let contentHeight: CGFloat = 150
    
    var body: some View {
        ZStack(alignment: .top) {
            Color.customBackground
                .ignoresSafeArea()

            VStack(spacing: 0) {

                // Title
                VStack {
                    Text("welcome_back".localizedFirstCapitalized)
                        .font(.system(size: 36, weight: .bold, design: .serif))
                        .foregroundStyle(
                            colourScheme == .light
                            ? .defaultColourPrimary
                            : .white
                        )
                }
                .frame(height: contentHeight)

                // Main content
                VStack(spacing: 48) {
                    VStack(spacing: 16) {
                        signInOptions
                         
                        HStack {
                            Spacer()

                            Text("don_t_have_an".localizedFirstCapitalized)
                                .font(.subheadline)

                            Button {
                                path.append(.signup)
                                signinVM.resetFields()
                            } label: {
                                Text("register".localizedFirstCapitalized)
                                    .font(.subheadline.bold())
                                    .foregroundColor(
                                        colourScheme == .light
                                        ? .defaultColourPrimary
                                        : .defaultColourSecondary
                                    )
                            }

                            Spacer()
                        }
                    }

                    legalDisclaimer
                }
            
                HStack { }
                    .frame(height: 20)
            }
            .padding(.horizontal, 30)
            .ignoresSafeArea(.keyboard, edges: .bottom)
        }
        .onTapGesture { hideKeyboard() }
        .disableHorizontalGestures()
        .navigationBarBackButtonHidden()
        .toolbar { toolbarContent }
        .sheet(isPresented: $showPrivacyPolicy) {
            SafariView(url: URL(string: "https://sportlink-web.github.io/privacy-policy")!)
        }
        .sheet(isPresented: $showTermsOfService) {
            SafariView(url: URL(string: "https://sportlink-web.github.io/terms-and-conditions")!)
        }
        .onAppear {
            googleAndAppleVM.onAppleSignInSuccess = { state, firstname, lastname, email in
                if state == .onboardingPending {
                    signupVM.configureAppleOnboarding(
                        firstname: firstname,
                        lastname: lastname,
                        fallbackEmail: email
                    )
                }
                onStateChange(state)
            }
        }
        .onChange(of: isResetPasswordTapped) {
            Task {
                if await signinVM.verifyEmailForResetPassword() {
                    showResetPasswordMessage = true
                }
            }
        }
        .alert(
            "instructions_sent".localizedFirstCapitalized,
            isPresented: $showResetPasswordMessage
        ) {
            Button("okay".localizedFirstCapitalized) { }
        } message: {
            Text(
                "we sent a link to change your password to \(signinVM.email), please check both your inbox and spam."
                    .localizedFirstCapitalized
            )
        }
    }
    
    @ViewBuilder
    private var signInOptions: some View {
        VStack(spacing: 30) {
            VStack(spacing: 78) {
                VStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 4) {
                        SimpleField(
                            text: $signinVM.email,
                            placeholder: "email".localizedFirstCapitalized,
                            error: $signinVM.emailError
                        )
                        .autocorrectionDisabled(true)
                        .keyboardType(.emailAddress)

                        Text(signinVM.emailError ?? " ")
                            .foregroundStyle(.red)
                            .font(.caption)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        PasswordFieldWithEye(
                            text: $signinVM.password,
                            placeholder: "password".localizedCapitalized,
                            isVisible: $isPasswordVisible,
                            error: $signinVM.passwordError
                        )
                        .autocorrectionDisabled(true)

                        HStack {
                            Text(signinVM.passwordError ?? " ")
                                .foregroundStyle(.red)
                                .font(.caption)

                            Spacer()

                            Button {
                                isResetPasswordTapped.toggle()
                            } label: {
                                Text("forgot_password".localizedFirstCapitalized)
                                    .font(.caption)
                                    .underline()
                                    .foregroundStyle(
                                        colourScheme == .light
                                        ? .defaultColourPrimary
                                        : .defaultColourSecondary
                                    )
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                }

                RoundedFilledButton(height: 30, fill: .defaultColourPrimary) {
                    Task {
                        let newState = await signinVM.signInEmail()
                        if newState != .unauthenticated {
                            onStateChange(newState)
                        }
                    }
                } label: {
                    Text("sign_in".localizedFirstCapitalized)
                }
            }

            HStack {
                Rectangle()
                    .frame(height: 1)
                    .foregroundStyle(Color(.systemGray2))

                Text("or".localizedLowercase)
                    .font(.system(size: 14))
                    .foregroundStyle(.primary)

                Rectangle()
                    .frame(height: 1)
                    .foregroundStyle(Color(.systemGray2))
            }
            
            /// Other sign in methods
            VStack(spacing: 20) {
                // Google
                RoundedStrokeButton(height: 30, fill: Color.customBackground, strokeColor: Color(.systemGray4), strokeWidth: 2) {
                    Task {
                        do {
                            let newState = try await googleAndAppleVM.signInGoogle()
                            onStateChange(newState)
                        } catch {
                            print(error)
                        }
                    }
                } label: {
                    HStack {
                        Image("google-icon").resizable().scaledToFit().frame(height: 24)
                        Text("continue_with_google".localizedFirstCapitalized)
                    }
                }

                // Apple
                RoundedStrokeButton(height: 30, fill: Color.customBackground, strokeColor: Color(.systemGray4), strokeWidth: 2) {
                    googleAndAppleVM.signInApple()
                } label: {
                    HStack {
                        Image("apple-icon").resizable().scaledToFit().frame(height: 24)
                        Text("continue_with_apple".localizedFirstCapitalized)
                    }
                }
            }
        }
    }

    private var legalDisclaimer: some View {
        VStack(spacing: 4) {
            Text("by_continuing_you_agree_to".localizedFirstCapitalized)

            HStack(spacing: 4) {
                legalLinkButton(
                    title: "terms_of_service".localizedFirstCapitalized,
                    action: { showTermsOfService = true }
                )
                Text(NSLocalizedString("and_word", comment: ""))
                legalLinkButton(
                    title: "privacy_policy".localizedFirstCapitalized,
                    action: { showPrivacyPolicy = true }
                )
            }
        }
        .font(.subheadline)
        .multilineTextAlignment(.center)
    }

    private func legalLinkButton(title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .fontWeight(.semibold)
                .underline()
                .foregroundStyle(
                    colourScheme == .light
                    ? .defaultColourPrimary
                    : .defaultColourSecondary
                )
        }
        .buttonStyle(.plain)
    }

    
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .keyboard) {
            Spacer()
            Button {
                UIApplication.shared.sendAction(
                    #selector(UIResponder.resignFirstResponder),
                    to: nil, from: nil, for: nil
                )
            } label: {
                Image(systemName: "keyboard.chevron.compact.down")
            }
        }
    }
}

struct SigninView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            SigninView(
                path: .constant([.signin]),
                showOnboarding: .constant(false),
                onStateChange: { etat in print("État changé vers: \(etat)") }
            )
            .environmentObject(SigninVM())
            .environmentObject(SignupVM())
            .preferredColorScheme(.light)
            
            SignupView(signupVM: SignupVM(), path: .constant([.signup]), onStateChange: { etat in print("État changé vers: \(etat)") }, onInscriptionComplete: {})
            
            SigninView(
                path: .constant([.signin]),
                showOnboarding: .constant(false),
                onStateChange: { etat in print("État changé vers: \(etat)") }
            )
            .environmentObject(SigninVM())
            .environmentObject(SignupVM())
            .preferredColorScheme(.dark)
        }
    }
}
