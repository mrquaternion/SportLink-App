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
    var infrastructureId: String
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
        var activity = Activity(
            title: self.title,
            organizerId: self.organizerId.toUserID,
            infrastructureId: self.infrastructureId,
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
