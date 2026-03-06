//
//  SignunVM.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-27.
//

import Foundation
import FirebaseAuth

@MainActor
final class SigninVM: ObservableObject {
    @Published var email: String = ""
    @Published var password: String = ""
    
    @Published var emailError: String? = nil
    @Published var passwordError: String? = nil
    
    func signInEmail() async -> AuthenticationState {
        guard verifyTextFields() else {
            return .unauthenticated
        }
        
        do {
            let user = try await AuthenticationManager.shared.loginUser(email: email, password: password)
            print("Connexion réussie : \(user)")
            return .authenticated
        } catch {
            print("Échec de la connexion : \(error.localizedDescription)")
            emailError = "incorrect_username_or_password".localizedFirstCapitalized + "please_check_your_login".localizedFirstCapitalized
            passwordError = emailError
            return .unauthenticated
        }
    }
    
    func resetFields() {
        email = ""
        password = ""
    }
    
    func verifyEmailForResetPassword() async -> Bool {
        guard !email.isEmpty else {
            emailError = "please_enter_a_valid".localizedFirstCapitalized
            return false
        }
        
        do {
            let exists = try await AuthenticationManager.shared.doesEmailMethodExist(for: email)
            
            guard exists else {
                emailError = "no_account_associated_with".localizedFirstCapitalized
                return false
            }

            try await AuthenticationManager.shared.resetPassword(email: email)
            return true
        } catch {
            emailError = "unable_to_reset_password".localizedFirstCapitalized
            return false
        }
    }
    
    private func verifyTextFields() -> Bool {
        emailError = nil
        passwordError = nil
        
        if email.isEmpty {
            emailError = "please_enter_a_valid".localizedFirstCapitalized
            return false
        }
        
        if !email.contains("@") || !email.contains(".") {
            emailError = "please_enter_a_valid_3".localizedFirstCapitalized
            return false
        }
        
        if password.isEmpty {
            passwordError = "please_enter_your_password".localizedFirstCapitalized
            return false
        }
        
        return true
    }
}
