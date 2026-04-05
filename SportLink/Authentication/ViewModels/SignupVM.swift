//
//  SignupVM.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-25.
//

import Foundation
import SwiftUI

@MainActor
final class SignupVM: ObservableObject {
    // Email & mot de passe
    @Published var email = ""
    @Published var password = ""
    @Published var confirmPassword = ""
    
    // Info profil
    @Published var firstname: String = ""
    @Published var lastname: String = ""
    @Published var favouriteSports: [String] = []
    @Published var availabilities: [String: [(Date, Date)]] = [:]
    @Published var picture: UIImage? = nil

    // Erreurs
    @Published var emailError: String? = nil
    @Published var passwordError: String? = nil
    @Published var passwordConfirmError: String? = nil
    
    @Published var hasSignedUpWithEmail: Bool = false
    @Published var onboardingStartStep: SignUpStep = .identification

    func signupFirebase() async -> Bool {
        guard verifyTextFields() else { return false }
        
        do {
            let user = try await AuthenticationManager.shared.createUser(email: email, password: password)
            
            // If we are able to create the user, and we are here (so he logs in with email), then the flag hasSignedUpWithEmail has to be turned on
            hasSignedUpWithEmail = true
            
            try await AuthenticationManager.shared.createUserDoc(uid: user.uid)
            
            print("Enregistrement réussie : \(user)")
            return true
        } catch {
            print("Échec de l'inscription : \(error.localizedDescription)")
            emailError = "this_email_is_already".localizedFirstCapitalized
            return false
        }
    }
    
    func deleteUncompleteOnboardingUser() async -> OnboardingCancellationResult {
        await AuthenticationManager.shared.cancelIncompleteOnboarding()
    }
    
    func saveProfile() async {
        do {
            let authUser = try AuthenticationManager.shared.getAuthenticatedUserResult()
            try await AuthenticationManager.shared.saveProfile(
                uid: authUser.uid,
                email: email,
                hasSignedUpWithEmail: hasSignedUpWithEmail,
                firstname: firstname,
                lastname: lastname,
                sports: favouriteSports,
                disponibilities: availabilities,
                photo: picture
            )
        } catch {
            print("Erreur enregistrement profil : \(error.localizedDescription)")
        }
    }

    func configureOnboardingStart(firstname: String? = nil, lastname: String? = nil) {
        let cleanedFirstname = firstname?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanedLastname = lastname?
            .trimmingCharacters(in: .whitespacesAndNewlines)

        if let cleanedFirstname, !cleanedFirstname.isEmpty {
            self.firstname = cleanedFirstname.localizedCapitalized
        }

        if let cleanedLastname, !cleanedLastname.isEmpty {
            self.lastname = cleanedLastname.localizedCapitalized
        }

        onboardingStartStep = self.firstname.isEmpty || self.lastname.isEmpty
            ? .identification
            : .favouriteSports
    }

    func configureAppleOnboarding(
        firstname: String?,
        lastname: String?,
        fallbackEmail: String?
    ) {
        let cleanedFirstname = firstname?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanedLastname = lastname?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanedEmail = fallbackEmail?
            .trimmingCharacters(in: .whitespacesAndNewlines)

        if let cleanedFirstname, !cleanedFirstname.isEmpty {
            self.firstname = cleanedFirstname.localizedCapitalized
        } else if let cleanedEmail, !cleanedEmail.isEmpty {
            self.firstname = SignupVM.derivedFirstname(from: cleanedEmail)
        }

        if let cleanedLastname, !cleanedLastname.isEmpty {
            self.lastname = cleanedLastname.localizedCapitalized
        } else {
            self.lastname = ""
        }

        if let cleanedEmail, !cleanedEmail.isEmpty {
            self.email = cleanedEmail
        }

        onboardingStartStep = .favouriteSports
    }
    
    func resetFields() {
        email = ""
        password = ""
        confirmPassword = ""
    }
    
    func resetErrors() {
        emailError = nil
        passwordError = nil
        passwordConfirmError = nil
    }

    func resetAll() {
        resetFields()
        firstname = ""
        lastname = ""
        favouriteSports = []
        availabilities = [:]
        picture = nil
        hasSignedUpWithEmail = false
        onboardingStartStep = .identification
        resetErrors()
    }
    
    private func verifyTextFields() -> Bool {
        resetErrors()
        
        // Courriel
        if email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            emailError = "please_enter_an_email".localizedFirstCapitalized
        } else if !email.isValidEmail {
            emailError = "please_enter_a_valid".localizedFirstCapitalized
        } else if password.count < 6 { // Mot de passe
            passwordError = "password_must_be_at".localizedFirstCapitalized
        } else if password.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            passwordError = "please_enter_a_valid_2".localizedFirstCapitalized
        } else if confirmPassword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { // Mot de passe confirmation
            passwordConfirmError = "please_confirm_your_password".localizedFirstCapitalized
        } else if confirmPassword != password {
            passwordConfirmError = "confirmed_password_must_be".localizedFirstCapitalized
        }
        
        return emailError == nil
            && passwordError == nil
            && passwordConfirmError == nil
    }

    private static func derivedFirstname(from email: String) -> String {
        let localPart = email.split(separator: "@").first.map(String.init) ?? email
        let tokens = localPart
            .split(whereSeparator: { ".-_+".contains($0) })
            .map(String.init)
            .filter { !$0.isEmpty }

        let preferredToken = tokens.first ?? localPart
        return preferredToken.localizedCapitalized
    }
}

extension String {
    var isValidEmail: Bool {
        let regex =
        #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        return NSPredicate(format: "SELF MATCHES %@", regex).evaluate(with: self)
    }
}
