//
//  AuthenticationManager.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-25.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore
import FirebaseStorage
import SwiftUI

struct AuthDataResultModel {
    let uid: String
    let email: String?
    let photoUrl: String?
    
    init(user: FirebaseAuth.User) {
        self.uid = user.uid
        self.email = user.email
        self.photoUrl = user.photoURL?.absoluteString
    }
}

enum AuthProviderOption: String, CaseIterable {
    case email = "password"
    case google = "google.com"
    case apple = "apple.com"
}

enum OnboardingCancellationResult {
    case accountDeleted
    case signedOutNeedsRecentLogin
    case signedOutDeleteFailed
}

enum DeleteAccountResult {
    case deleted
    case requiresRecentLogin
    case failed
}

@MainActor
final class AuthenticationManager {
    static let shared = AuthenticationManager()
    private init() { }
    
    func getAuthenticatedUserResult() throws -> AuthDataResultModel {
        guard let user = Auth.auth().currentUser else {
            throw URLError(.badServerResponse)
        }
        return AuthDataResultModel(user: user)
    }
    
    private func deleteUser(for user: FirebaseAuth.User) async throws -> Bool {
        return try await withCheckedThrowingContinuation { continuation in
            user.delete { error in
                if let error = error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: true)
                }
            }
        }
    }
    
    func deleteUserPermanently() async -> DeleteAccountResult {
        guard let user = Auth.auth().currentUser else {
            return .failed
        }

        do {
            let _ = try await deleteUser(for: user)
            
            try await Firestore.firestore()
                .collection("users")
                .document(user.uid)
                .delete()
            
            let snapshot = try await Firestore.firestore()
                .collection("activities")
                .whereField("organizerId", isEqualTo: user.uid)
                .getDocuments()
            
            let batch = Firestore.firestore().batch()
            snapshot.documents.forEach { doc in
                batch.deleteDocument(doc.reference)
            }
            try await batch.commit()
            
            return .deleted
        } catch {
            let nsError = error as NSError
            if nsError.domain == AuthErrorDomain,
               nsError.code == AuthErrorCode.requiresRecentLogin.rawValue {
                return .requiresRecentLogin
            }

            print("Failed deleting auth user: \(error.localizedDescription)")
            return .failed
        }
    }

    func cancelIncompleteOnboarding() async -> OnboardingCancellationResult {
        guard let user = Auth.auth().currentUser else {
            return .signedOutDeleteFailed
        }

        do {
            try await Firestore.firestore()
                .collection("users")
                .document(user.uid)
                .delete()
        } catch {
            print("Failed deleting onboarding user doc: \(error.localizedDescription)")
        }

        do {
            _ = try await deleteUser(for: user)
            return .accountDeleted
        } catch {
            let nsError = error as NSError
            if nsError.domain == AuthErrorDomain,
               nsError.code == AuthErrorCode.requiresRecentLogin.rawValue {
                try? logout()
                return .signedOutNeedsRecentLogin
            }

            print("Failed deleting auth user: \(error.localizedDescription)")
            try? logout()
            return .signedOutDeleteFailed
        }
    }
    
    // To be used in the settings if there is option about re-setting email/password
    func getProviders() throws -> [AuthProviderOption] {
        guard let providerData = Auth.auth().currentUser?.providerData else {
            throw URLError(.badServerResponse)
        }
        
        var providers: [AuthProviderOption] = []
        for provider in providerData {
            if let option = AuthProviderOption(rawValue: provider.providerID) {
                providers.append(option)
            } else {
                assertionFailure("Provider option not found: \(provider.providerID)")
            }
        }
        
        return providers
    }
    
    func checkAuthenticationState() async -> AuthenticationState {
        do {
            let res = try getAuthenticatedUserResult()
            let snapshot = try await Firestore.firestore()
                .collection("users")
                .document(res.uid)
                .getDocument()

            guard snapshot.exists else {
                try? logout()
                return .unauthenticated
            }

            let onboardingCompleted = snapshot.data()?["isOnboardingCompleted"] as? Bool ?? false
            
            if onboardingCompleted { return .authenticated }
            return .onboardingPending
        } catch {
            return .unauthenticated
        }
    }
    
    func isOnboardingCompleted(for uid: String) async throws -> Bool {
        let refDocument = Firestore.firestore()
            .collection("users")
            .document(uid)

        let snapshot = try await refDocument.getDocument()
        let data = snapshot.data()

        let completed = data?["isOnboardingCompleted"] as? Bool ?? false
        
        if data?["isOnboardingCompleted"] == nil {
            print("Champ `isOnboardingCompleted` absent : default = false")
        }
        
        return completed
    }
    
    func createUserDoc(
        uid: String,
        firstname: String? = nil,
        lastname: String? = nil
    ) async throws {
        guard let uid = Auth.auth().currentUser?.uid else {
            throw NSError(domain: "Utilisateur", code: 1, userInfo: [NSLocalizedDescriptionKey: "Utilisateur non connecté"])
        }
        
        var data: [String: Any] = [
            "uid": uid,
            "isOnboardingCompleted": false
        ]

        if let firstname, !firstname.isEmpty {
            data["firstName"] = firstname
        }

        if let lastname, !lastname.isEmpty {
            data["lastName"] = lastname
        }
        
        try await Firestore.firestore()
            .collection("users")
            .document(uid)
            .setData(data)
    }
    
    func saveProfile(
        uid: String,
        email: String,
        hasSignedUpWithEmail: Bool,
        firstname: String,
        lastname: String,
        sports: [String],
        disponibilities: [String: [(Date, Date)]],
        photo: UIImage?
    ) async throws {
        guard let uid = Auth.auth().currentUser?.uid else {
            throw NSError(domain: "Utilisateur", code: 1, userInfo: [NSLocalizedDescriptionKey: "Utilisateur non connecté"])
        }

        var photoUrl: String? = nil
        if let image = photo {
            photoUrl = try await loadImage(image, for: uid)
        }
        
        let mappedAvailabilities = timeWindowstoString(for: disponibilities)
        
        let data: [String: Any] = [
            "uid": uid,
            "firstName": firstname,
            "lastName": lastname,
            "email": email,
            "photoUrl": photoUrl ?? "",
            "city": NSNull(),
            "bio": NSNull(),
            "availabilities": mappedAvailabilities,
            "favouriteSports": sports,
            "bookmarkedActivities": [],
            "recentTeammates": [:],
            "statistics": [],
            "lastSportPlayed": NSNull(),
            "isOnboardingCompleted": true,
            "hasSignedUpWithEmail": hasSignedUpWithEmail
        ]
        
        try await Firestore.firestore()
            .collection("users")
            .document(uid)
            .setData(data)
    }
    
    /**
        Update user data when editing profile.
     
        - Parameter user: The user object from which the update will be made.
  
        - Throws: Unauthenticated error
     */
    func updateProfile(
        for user: User?,
        firstname: String,
        lastname: String,
        profilePicture: UIImage?,
        city: String?,
        bio: String?,
        favouriteSports: [String],
        availabilities: [String: [String]]
    ) async throws {
        if let id = user?.id {
            // get user doc
            let refDoc = Firestore.firestore()
                .collection("users")
                .document(id)
            
            var photoUrl: String = ""
            if let image = profilePicture {
                // load the image in Storage and get back the url
                photoUrl = try await loadImage(image, for: id)
            }
            
            // finish the update
            try await refDoc.updateData([
                "firstName": firstname,
                "lastName": lastname,
                "photoUrl": photoUrl,
                "city": city ?? NSNull(),
                "bio": bio ?? NSNull(),
                "favouriteSports": favouriteSports,
                "availabilities": availabilities
            ])
            
        } else {
            throw URLError(.userAuthenticationRequired)
        }
    }
    
    private func loadImage(_ image: UIImage, for uid: String) async throws -> String {
        let refStockage = Storage.storage().reference().child("users/\(uid)/photo.jpg")
        guard let donnee = image.jpegData(compressionQuality: 0.8) else {
            throw NSError(domain: "Compression", code: 0, userInfo: [NSLocalizedDescriptionKey: "Erreur compression image."])
        }
        
        let _ = try await refStockage.putDataAsync(donnee)
        return try await refStockage.downloadURL().absoluteString
    }
    
    func downloadPhoto() async throws -> UIImage? {
        let user = try getAuthenticatedUserResult()
        let refDocument = Firestore.firestore()
            .collection("users")
            .document(user.uid)

        let snapshot = try await refDocument.getDocument()
        guard let donnees = snapshot.data(),
              let urlString = donnees["photoUrl"] as? String,
              let url = URL(string: urlString)
        else {
            print("Aucune URL trouvée, ou URL invalide")
            return nil
        }

        let (donneesImage, _) = try await URLSession.shared.data(from: url)
        return UIImage(data: donneesImage)
    }
    
    func logout() throws {
        try Auth.auth().signOut()
    }
}
