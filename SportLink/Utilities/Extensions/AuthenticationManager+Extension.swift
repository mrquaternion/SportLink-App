//
//  AuthenticationManager+Extension.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-11.
//

import FirebaseAuth
import FirebaseFirestore

// MARK: SIGN IN SSO
extension AuthenticationManager {
    func createUser(email: String, password: String) async throws -> AuthDataResultModel {
        let authDataResult = try await Auth.auth().createUser(withEmail: email, password: password)
        return AuthDataResultModel(user: authDataResult.user)
    }
    
    func loginUser(email: String, password: String) async throws -> AuthDataResultModel {
        let authDataResult = try await Auth.auth().signIn(withEmail: email, password: password)
        return AuthDataResultModel(user: authDataResult.user)
    }
    
    func resetPassword(email: String) async throws {
        try await Auth.auth().sendPasswordReset(withEmail: email)
    }
    
    func doesEmailMethodExist(for email: String) async throws -> Bool {
        let snapshot = try await Firestore.firestore()
            .collection("users")
            .getDocuments()
        
        let exists = snapshot.documents.contains { doc in
            let data = doc.data()
            
            guard
                let dataEmail = data["email"] as? String,
                let hasSignedUpWithEmail = data["hasSignedUpWithEmail"] as? Bool
            else {
                return false
            }
            
            guard dataEmail.lowercased() == email.lowercased() else {
                print("No email found in the user document (empty or different)")
                return false
            }
            
            return hasSignedUpWithEmail
        }

        return exists
    }
    
    func updatePassword(password: String) async throws {
        guard let user = Auth.auth().currentUser else {
            throw URLError(.badServerResponse)
        }
        try await user.updatePassword(to: password)
    }
}

// MARK: SIGN IN SSO
extension AuthenticationManager {
    func signInWithGoogle(tokens: GoogleSignInResultModel) async throws -> AuthDataResultModel {
        let credential = GoogleAuthProvider.credential(withIDToken: tokens.idToken, accessToken: tokens.accessToken)
        return try await signIn(credential: credential)
    }
    
    func signInWithApple(tokens: SignInWithAppleResult) async throws -> AuthDataResultModel {
        let credential = OAuthProvider.credential(providerID: AuthProviderID.apple, idToken: tokens.token, rawNonce: tokens.nonce)
        return try await signIn(credential: credential)
    }
    
    func signIn(credential: AuthCredential) async throws -> AuthDataResultModel {
        let authDataResult = try await Auth.auth().signIn(with: credential)        
        return AuthDataResultModel(user: authDataResult.user)
    }
    
    func userExists(uid: String) async throws -> Bool {
        let doc = try await Firestore.firestore()
            .collection("users")
            .document(uid)
            .getDocument()
        
        return doc.exists
    }
}
