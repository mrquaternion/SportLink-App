//
//  GoogleAndAppleAuthVM.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-11.
//

import SwiftUI
import CryptoKit
import AuthenticationServices

@MainActor
final class GoogleAndAppleAuthVM: NSObject, ObservableObject {
    // Unhashed nonce.
    private var currentNonce: String?
    var onAppleSignInSuccess: ((AuthenticationState, String?, String?, String?) -> Void)?
    
    func signInGoogle() async throws -> AuthenticationState {
        let helper = SignInGoogleHelper()
        let tokens = try await helper.signIn()
        let authDataResult: AuthDataResultModel = try await AuthenticationManager.shared.signInWithGoogle(tokens: tokens)
        
        if try await !AuthenticationManager.shared.userExists(uid: authDataResult.uid) {
            try await AuthenticationManager.shared.createUserDoc(uid: authDataResult.uid)
            return .onboardingPending
        }
        
        return .authenticated
    }
    
    func signInApple() {
        startSignInWithAppleFlow()
    }
    
    // Source : https://firebase.google.com/docs/auth/ios/apple#swift_1
    @available(iOS 13, *)
    func startSignInWithAppleFlow() {
        let helper = SignInAppleHelper()

        guard let topViewController = helper.topViewController() else {
            return
        }
        
        let nonce = randomNonceString()
        currentNonce = nonce
        let appleIDProvider = ASAuthorizationAppleIDProvider()
        let request = appleIDProvider.createRequest()
        request.requestedScopes = [.fullName, .email]
        request.nonce = sha256(nonce)
        
        let authorizationController = ASAuthorizationController(authorizationRequests: [request])
        authorizationController.delegate = self
        authorizationController.presentationContextProvider = topViewController
        authorizationController.performRequests()
    }
    
    private func randomNonceString(length: Int = 32) -> String {
        precondition(length > 0)
        var randomBytes = [UInt8](repeating: 0, count: length)
        let errorCode = SecRandomCopyBytes(kSecRandomDefault, randomBytes.count, &randomBytes)
        if errorCode != errSecSuccess {
            fatalError(
                "Unable to generate nonce. SecRandomCopyBytes failed with OSStatus \(errorCode)"
            )
        }
        
        let charset: [Character] =
        Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        
        let nonce = randomBytes.map { byte in
            // Pick a random character from the set, wrapping around if needed.
            charset[Int(byte) % charset.count]
        }
        
        return String(nonce)
    }
    
    @available(iOS 13, *)
    private func sha256(_ input: String) -> String {
        let inputData = Data(input.utf8)
        let hashedData = SHA256.hash(data: inputData)
        let hashString = hashedData.compactMap {
            String(format: "%02x", $0)
        }.joined()
        
        return hashString
    }
}

@available(iOS 13.0, *)
extension GoogleAndAppleAuthVM: ASAuthorizationControllerDelegate {
    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        guard
            let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential,
            let appleIDToken = appleIDCredential.identityToken,
            let idTokenString = String(data: appleIDToken, encoding: .utf8),
            let nonce = currentNonce else {
                print("error")
                return
            }
        
        let tokens = SignInWithAppleResult(token: idTokenString, nonce: nonce)
       
        Task {
            do {
                let authDataResult: AuthDataResultModel =
                    try await AuthenticationManager.shared.signInWithApple(tokens: tokens)
 
                // Same onboarding logic as Google (optional)
                if try await !AuthenticationManager.shared.userExists(uid: authDataResult.uid) {
                    let firstname = appleIDCredential.fullName?.givenName
                    let lastname = appleIDCredential.fullName?.familyName
                    try await AuthenticationManager.shared.createUserDoc(
                        uid: authDataResult.uid,
                        firstname: firstname,
                        lastname: lastname
                    )
                    onAppleSignInSuccess?(
                        .onboardingPending,
                        firstname,
                        lastname,
                        authDataResult.email
                    )
                } else {
                    onAppleSignInSuccess?(.authenticated, nil, nil, authDataResult.email)
                }
            } catch {
                print("Apple sign-in failed:", error)
            }
        }
    }
    
    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        // Handle error.
        print("Sign in with Apple errored: \(error)")
    }
}

extension UIViewController: ASAuthorizationControllerPresentationContextProviding {
    public func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        return self.view.window!
    }
}
