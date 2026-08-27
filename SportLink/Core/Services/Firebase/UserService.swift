//
//  UserService.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-30.
//

import Foundation
import FirebaseCore
import FirebaseFirestore

@MainActor
class UserService: ObservableObject {
    static let shared = UserService()
    private let MAX_RECENT_TEAMMATES = 15
    
    func removeUserFCMToken(for uid: String) async throws {
        let ref = Firestore.firestore()
            .collection("users")
            .document(uid)
        
        try await ref.updateData([
            "fcmToken": FieldValue.delete(),
        ])
    }
    
    func fetchUserAsParticipant(for uid: String) async -> ParticipantInfo? {
        do {
            let ref = Firestore.firestore()
                .collection("users")
                .document(uid)
            
            let snapshot = try await ref.getDocument()
            
            guard
                let data = snapshot.data(),
                let firstname = data["firstName"] as? String,
                let lastname = data["lastName"] as? String
            else {
                return nil
            }
            
            let photoURL = (data["photoUrl"] as? String).flatMap(URL.init(string:))
            var photo: UIImage? = nil
            if let photoURL {
                do {
                    let (rawData, _) = try await URLSession.shared.data(from: photoURL)
                    photo = UIImage(data: rawData)
                } catch {
                    if let urlError = error as? URLError, urlError.code == .cancelled {
                        // Normal when parent task/view gets cancelled.
                    } else {
                        print("Erreur téléchargement photo pour \(uid): \(error)")
                    }
                }
            } else {
                print("Pas de photoURL pour \(uid)")
            }
            
            return ParticipantInfo(
                id: uid,
                firstname: firstname,
                lastname: lastname,
                image: photo,
                imageURL: photoURL
            )
        } catch {
            print("Unable to retrieve this user info: \(uid)")
            return nil
        }
    }
    
    func fetchUserAsTeammate(for uid: String, nbOfGames: Int) async -> ShortUserProfileDescription? {
        do {
            let ref = Firestore.firestore()
                .collection("users")
                .document(uid)
            
            let snapshot = try await ref.getDocument()
      
            guard
                let data = snapshot.data(),
                let firstname = data["firstName"] as? String,
                let lastname = data["lastName"] as? String,
                let favouriteSports = data["favouriteSports"] as? [String],
                let lastPlayedSportDecoded = data["lastSportPlayed"] as? String,
                let statisticsArray = data["statistics"] as? [[String: Any]]
            else {
                print("Decoding failed for user \(uid)")
                return nil
            }
            
            let city = data["city"] as? String ?? nil
            let bio = data["bio"] as? String ?? nil
            
            let lastPlayedSport: Sport = Sport(rawValue: lastPlayedSportDecoded) ?? .soccer
            let statistics: [UserStatistics] = statisticsArray.compactMap { UserStatistics(from: $0) }
            let trendOfLastPlayedSport: [String] = statistics.first(
                where: { $0.sport == lastPlayedSport }
            )?.trend ?? []
            
            var photo: UIImage? = nil
            if let urlString = data["photoUrl"] as? String,
               let url = URL(string: urlString) {
                do {
                    let (rawData, _) = try await URLSession.shared.data(from: url)
                    photo = UIImage(data: rawData)
                } catch {
                    if let urlError = error as? URLError, urlError.code == .cancelled {
                        // Normal when parent task/view gets cancelled.
                    } else {
                        print("Erreur téléchargement photo pour \(uid): \(error)")
                    }
                }
            } else {
                print("Pas de photoURL pour \(uid)")
            }
            
            return ShortUserProfileDescription(
                id: uid,
                firstName: firstname,
                lastName: lastname,
                image: photo,
                city: city,
                bio: bio,
                favouriteSports: favouriteSports.map { Sport(rawValue: $0) ?? .soccer },
                playedTogetherCount: nbOfGames,
                lastSportPlayed: lastPlayedSport,
                trend: trendOfLastPlayedSport
            )
        } catch {
            print("Unable to retrieve this user info: \(uid)")
            return nil
        }
    }
    
    func fetchParticipants(participantIds: [UserID]) async -> [ParticipantInfo] {
        var participants: [ParticipantInfo] = []
        
        for uid in participantIds {
            if let userInfo = await fetchUserAsParticipant(for: uid.value) {
                participants.append(userInfo)
            }
        }
        
        return participants
    }
    
    func fetchTeammates(teammateIds: [String: Int]) async -> [ShortUserProfileDescription] {
        var teammates: [ShortUserProfileDescription] = []
        
        for (uidString, nbOfGames) in teammateIds {
            print(uidString, nbOfGames)
            if let userInfo = await fetchUserAsTeammate(for: uidString, nbOfGames: nbOfGames) {
                teammates.append(userInfo)
            }
        }
        
        return Array(teammates.prefix(MAX_RECENT_TEAMMATES)).sorted(by: { $0.playedTogetherCount > $1.playedTogetherCount })
    }
}
