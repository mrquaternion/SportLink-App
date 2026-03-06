//
//  User.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-14.
//

import Foundation
import FirebaseFirestore

struct User: Identifiable, Decodable {
    @DocumentID var id: String?
    
    let firstname: String
    let lastname: String
    let email: String
    var photoURL: String // URL
    var city: String?
    var bio: String?
    var availabilities: [Int : [String]] // où 1 = Lundi, 2 = Mardi, ..., 7 = Dimanche
    var favouriteSports: [Sport]
    var bookmarkedActivities: [ActivityID]
    var recentTeammates: [String: Int]
    var statistics: [UserStatistics]
    var lastSportPlayed: Sport?
    var isOnboardingCompleted: Bool
    var hasSignedUpWithEmail: Bool
}

struct UserStatistics: Decodable {
    let sport: Sport
    let totalScore: Int
    let totalGames: Int
    let won: Int
    let lost: Int
    let trend: [String] // Array of last 4 games: "WIN", "LOST", "DRAW"
}

struct UserID: Hashable, Codable {
    let value: String
}

extension String {
    var toUserID: UserID {
        UserID(value: self)
    }
}

extension User {
    func isFavourite(for activiteId: ActivityID) -> Bool {
        return bookmarkedActivities.contains(where: { $0.value == activiteId.value })
    }
}

extension UserStatistics {
    init?(from data: [String: Any]) {
        guard
            let sportRaw = data["sport"] as? String,
            let sport = Sport(rawValue: sportRaw)
        else { return nil }

        self.sport = sport
        self.totalScore = data["totalScore"] as? Int ?? 0
        self.totalGames = data["totalGames"] as? Int ?? 0
        self.won = data["won"] as? Int ?? 0
        self.lost = data["lost"] as? Int ?? 0
        self.trend = data["trend"] as? [String] ?? []
    }
}
