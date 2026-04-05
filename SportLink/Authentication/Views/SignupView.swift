//
//  SignupView.swift
//  SportLink
//
//  Created by Michel Lamothe on 2025-06-17.
//

import SwiftUI

struct SignupView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colourScheme
    
    @StateObject private var googleAndAppleVM = GoogleAndAppleAuthVM()
    
    @ObservedObject var signupVM: SignupVM
    @Binding var path: [AuthRoute]
    
    let onStateChange: (AuthenticationState) -> Void
    let onInscriptionComplete: () -> Void
    
    @State private var isPasswordVisible = false
    @State private var isConfirmPasswordVisible = false
    @State private var showPopover = false
    
    @State private var showPrivacyPolicy = false
    @State private var showTermsOfService = false
    
    let contentHeight: CGFloat = 150

    var body: some View {
        ZStack(alignment: .top) {
            Color.customBackground
                .ignoresSafeArea() 

            VStack(spacing: 0) {
                VStack {
                    Text("get_started".localizedFirstCapitalized)
                        .font(.system(size: 36, weight: .bold, design: .serif))
                        .foregroundStyle(
                            colourScheme == .light
                            ? .defaultColourPrimary
                            : .white
                        )
                }
                .frame(height: contentHeight)

                VStack(spacing: 48) {
                    VStack(spacing: 16) {
                        signInOptions

                        HStack {
                            Spacer()
                            Text("already_have_an_account".localizedFirstCapitalized)
                                .font(.subheadline)

                            Button {
                                signupVM.resetFields()
                                dismiss()
                            } label: {
                                Text("login".localizedFirstCapitalized)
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
            }
            .padding(.horizontal, 30)
            .ignoresSafeArea(.keyboard, edges: .bottom)
        }
        .onTapGesture { hideKeyboard() }
        .navigationBarBackButtonHidden()
        .toolbar { toolbarContent }
        .onDisappear { signupVM.resetErrors() }
        .sheet(isPresented: $showPrivacyPolicy) {
            SafariView(url: URL(string: "https://sportlink-web.github.io/privacy-policy")!)
        }
        .sheet(isPresented: $showTermsOfService) {
            SafariView(url: URL(string: "https://sportlink-web.github.io/terms-and-conditions")!)
        }
    }
    
    @ViewBuilder
    private var signInOptions: some View {
        VStack(spacing: 30) {
            /// Form fields & Sign up button
            VStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    SimpleField(
                        text: $signupVM.email,
                        placeholder: "email_2".localizedFirstCapitalized,
                        error: $signupVM.emailError
                    )
                    .autocorrectionDisabled(true)
                    .keyboardType(.emailAddress)
                    Text(signupVM.emailError ?? " ").foregroundStyle(.red).font(.caption)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    PasswordFieldWithEye(
                        text: $signupVM.password,
                        placeholder: "password_2".localizedFirstCapitalized,
                        isVisible: $isPasswordVisible,
                        error: $signupVM.passwordError
                    )
                    .autocorrectionDisabled(true)
                    Text(signupVM.passwordError ?? " ").foregroundStyle(.red).font(.caption)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    PasswordFieldWithEye(
                        text: $signupVM.confirmPassword,
                        placeholder: "confirm_password".localizedFirstCapitalized,
                        isVisible: $isConfirmPasswordVisible,
                        error: $signupVM.passwordConfirmError
                    )
                    .autocorrectionDisabled(true)
                    Text(signupVM.passwordConfirmError ?? " ").foregroundStyle(.red).font(.caption)
                }
                
                /// Sign up button
                RoundedFilledButton(height: 30, fill: .defaultColourPrimary) {
                    Task {
                        let succes = await signupVM.signupFirebase()
                        if succes { onInscriptionComplete() }
                    }
                } label: {
                    Text("sign_up".localizedFirstCapitalized)
                }
            }
            
            /// Splitter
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
                RoundedStrokeButton(height: 30, fill: .customBackground, strokeColor: Color(.systemGray4), strokeWidth: 2) {
                    Task {
                        do {
                            let newState = try await googleAndAppleVM.signInGoogle()
                            if newState == .onboardingPending {
                                onInscriptionComplete()
                            } else {
                                onStateChange(newState)
                            }
                        } catch {
                            print(error)
                        }
                    }
                } label: {
                    HStack {
                        Image("google-icon").resizable().scaledToFit().frame(height: 24)
                        Text("sign_up_with_google".localizedFirstCapitalized)
                    }
                }
                
                // Apple
                RoundedStrokeButton(height: 30, fill: .customBackground, strokeColor: Color(.systemGray4), strokeWidth: 2) {
                    googleAndAppleVM.signInApple()
                } label: {
                    HStack {
                        Image("apple-icon").resizable().scaledToFit().frame(height: 24)
                        Text("sign_up_with_apple".localizedFirstCapitalized)
                    }
                }
            }
            .onAppear {
                // Reflect the change of the view model to the view
                googleAndAppleVM.onAppleSignInSuccess = { state, firstname, lastname, email in
                    if state == .onboardingPending {
                        signupVM.configureAppleOnboarding(
                            firstname: firstname,
                            lastname: lastname,
                            fallbackEmail: email
                        )
                        onInscriptionComplete()
                    } else {
                        onStateChange(state)
                    }
                }
            }
        }
    }

    private var legalDisclaimer: some View {
        VStack(spacing: 4) {
            Text("by_signing_up_you_agree_to".localizedFirstCapitalized)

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

struct SignupView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            SignupView(signupVM: SignupVM(), path: .constant([.signup]), onStateChange: { etat in print("État changé vers: \(etat)") }, onInscriptionComplete: {})
                .preferredColorScheme(.light)
            
            SignupView(signupVM: SignupVM(), path: .constant([.signup]), onStateChange: { etat in print("État changé vers: \(etat)") }, onInscriptionComplete: {})
                .preferredColorScheme(.dark)
        }
    }
}
