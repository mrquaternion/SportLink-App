//
//  ActiviteDTO.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-04.
//

import Foundation
import FirebaseFirestore

struct ActivityDTO: Identifiable, Codable {
    @DocumentID var id: String?
    
    var title: String
    var organizerId: String
    var location: LocationSnapshot?
    var infrastructureId: String?
    var parkId: String?
    var parkName: String?
    var latitude: Double?
    var longitude: Double?
    var sport: String
    var date: TimeWindow
    var numberOfPlayers: Int
    var playerIds: [String]
    var description: String
    var status: Int
    var areInvitationsOpen: Bool
    var lastMessageText: String?
    var lastMessageAt: Date?
    var finishedStatus: String
}

extension ActivityDTO {
    func toActivity() -> Activity {
        let decodedLocation = location ?? LocationSnapshot(
            infrastructureId: infrastructureId ?? "",
            parkId: parkId ?? "",
            parkName: parkName ?? "",
            latitude: latitude ?? 0,
            longitude: longitude ?? 0,
            sport: sport
        )

        var activity = Activity(
            title: self.title,
            organizerId: self.organizerId.toUserID,
            location: decodedLocation,
            sport: Sport.fromJSONName(self.sport),
            date: date.interval,
            numberOfPlayers: numberOfPlayers,
            players: playerIds.map { $0.toUserID },
            description: description,
            status: ActivityState(rawValue: status) ?? .open,
            areInvitationsOpen: areInvitationsOpen,
            lastMessageText: lastMessageText,
            lastMessageAt: lastMessageAt,
            finishedStatus: ActivityFinishedState(rawValue: finishedStatus) ?? .ongoing
        )
        
        activity.id = self.id
        return activity
    }
}
