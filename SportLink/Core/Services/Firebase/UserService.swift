//
//  UserService.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-30.
//

import Foundation
import FirebaseCore
import FirebaseFirestore
import SwiftUI
import UniformTypeIdentifiers

struct ParticipantInfo: Identifiable, Hashable, Codable, Transferable {
    let id: String // uid Firestore
    let firstname: String
    let lastname: String
    let image: UIImage?
    
    static func == (lhs: ParticipantInfo, rhs: ParticipantInfo) -> Bool {
        lhs.id == rhs.id
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    private enum CodingKeys: String, CodingKey {
        case id, firstname, lastname, imageData
    }
    
    init(id: String, firstname: String, lastname: String, image: UIImage?) {
        self.id = id
        self.firstname = firstname
        self.lastname = lastname
        self.image = image
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.firstname = try container.decode(String.self, forKey: .firstname)
        self.lastname = try container.decode(String.self, forKey: .lastname)
        if let data = try container.decodeIfPresent(Data.self, forKey: .imageData) {
            self.image = UIImage(data: data)
        } else {
            self.image = nil
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(firstname, forKey: .firstname)
        try container.encode(lastname, forKey: .lastname)
        if let image, let data = image.pngData() {
            try container.encode(data, forKey: .imageData)
        }
    }
    
    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .participantInfo)
    }
}

extension UTType {
    static let participantInfo = UTType(exportedAs: "com.mlr.SportLink")
}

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
            
            return ParticipantInfo(
                id: uid,
                firstname: firstname,
                lastname: lastname,
                image: photo
            )
        } catch {
            print("Unable to retrieve this user info: \(uid)")
            return nil
        }
    }
    
    func fetchUserAsTeammate(for uid: String, nbOfGames: Int) async -> TeammateProfileData? {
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
            
            return TeammateProfileData(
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
    
    func fetchTeammates(teammateIds: [String: Int]) async -> [TeammateProfileData] {
        var teammates: [TeammateProfileData] = []
        
        for (uidString, nbOfGames) in teammateIds {
            print(uidString, nbOfGames)
            if let userInfo = await fetchUserAsTeammate(for: uidString, nbOfGames: nbOfGames) {
                teammates.append(userInfo)
            }
        }
        
        return Array(teammates.prefix(MAX_RECENT_TEAMMATES)).sorted(by: { $0.playedTogetherCount > $1.playedTogetherCount })
    }
}
