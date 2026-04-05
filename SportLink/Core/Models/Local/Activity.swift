//
//  Activity.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-14.
//

import Foundation
import FirebaseFirestore
import UIKit

enum ActivityState: Int, Codable {
    case open = 0
    case full = 1
    case cancelled = 2
    
    var strVal: String {
        switch self {
        case .open: return "open"
        case .full: return "full"
        case .cancelled: return "cancelled"
        }
    }
    
    var color: UIColor {
        switch self {
        case .open: return .systemGreen
        case .full: return .systemRed
        case .cancelled: return .black // doesn't matter
        }
    }
}

enum ActivityFinishedState: String, Codable {
    case ongoing = "ONGOING"
    case pendingConfirmation = "PENDING_CONFIRMATION"
    case confirmed = "HAS_BEEN_CONFIRMED"
    case processed = "IS_PROCESSED"
}

enum ActivityError: Error {
    case titleTooLong
}

struct ActivityID: Hashable, Codable {
    let value: String
}

struct LocationSnapshot: Codable {
    let infrastructureId: String
    let parkId: String
    let parkName: String
    let latitude: Double
    let longitude: Double
    let sport: String
    
    init(infrastructureId: String, parkId: String, parkName: String, latitude: Double, longitude: Double, sport: String) {
        self.infrastructureId = infrastructureId
        self.parkId = parkId
        self.parkName = parkName
        self.latitude = latitude
        self.longitude = longitude
        self.sport = sport
    }
}

struct Activity: Identifiable, Codable {
    @DocumentID var id: String?
    
    var title: String
    let organizerID: UserID
    let location: LocationSnapshot
    let sport: String
    var date: TimeWindow
    var numberOfPlayers: Int
    var players: [UserID]
    var description: String
    var areInvitationsOpen: Bool
    var lastMessageText: String? = nil
    var lastMessageAt: Date? = nil
    var status: ActivityState
    var finishedStatus: ActivityFinishedState
    
    init(
        title: String,
        organizerId: UserID,
        location: LocationSnapshot,
        sport: Sport,
        date: DateInterval,
        numberOfPlayers: Int,
        players: [UserID],
        description: String,
        status: ActivityState,
        areInvitationsOpen: Bool,
        lastMessageText: String? = nil,
        lastMessageAt: Date? = nil,
        finishedStatus: ActivityFinishedState = .ongoing,
    ) {
        self.title = title
        self.organizerID = organizerId
        self.location = location
        self.sport = sport.jsonDecodingName
        self.date = TimeWindow(start: date.start, end: date.end)
        self.numberOfPlayers = numberOfPlayers
        self.players = players
        self.description = description
        self.status = status
        self.areInvitationsOpen = areInvitationsOpen
        self.lastMessageText = lastMessageText
        self.lastMessageAt = lastMessageAt
        self.finishedStatus = finishedStatus
    }

}

struct TimeWindow: Codable {
    let start: Date
    let end: Date
    
    enum CodingKeys: String, CodingKey {
        case start, end
    }

    var interval: DateInterval {
        let start = min(start, end)
        let end   = max(start, end)
        return DateInterval(start: start, end: end)
    }
    
    var displayFormat: (String, String, String) {
        struct Format {
            static let date: DateFormatter = {
                let f = DateFormatter()
                f.locale = Locale(identifier: "en_US_POSIX")
                f.dateFormat = "MMM d"
                f.timeZone = TimeZone(identifier: "America/Toronto")
                return f
            }()
            
            static let time: DateFormatter = {
                let f = DateFormatter()
                f.locale = Locale(identifier: "en_US_POSIX")
                f.dateFormat = "h:mm a"   // ex. "9:05 PM"
                f.timeZone = TimeZone(identifier: "America/Toronto")
                return f
            }()
        }

        let dateStr = Format.date.string(from: start)
        let startStr = Format.time.string(from: start)
        let endStr = Format.time.string(from: end)
        return (dateStr, startStr, endStr)
    }
}

extension Activity: Hashable {
    func toDTO() -> ActivityDTO {
        ActivityDTO(
            id: id,
            title: title,
            organizerId: organizerID.value,
            location: location,
            infrastructureId: location.infrastructureId,
            parkId: location.parkId,
            parkName: location.parkName,
            latitude: location.latitude,
            longitude: location.longitude,
            sport: sport,
            date: date,
            numberOfPlayers: numberOfPlayers,
            playerIds: players.map { $0.value },
            description: description,
            status: status.rawValue,
            areInvitationsOpen: areInvitationsOpen,
            lastMessageText: lastMessageText,
            lastMessageAt: lastMessageAt,
            finishedStatus: finishedStatus.rawValue
        )
    }
    
    func formattedTimeWindow() -> (String, String) {
        let format = DateFormatter()
        format.timeStyle = .short
        format.dateStyle = .none

        let startHour = format.string(from: date.start)
        let endHour = format.string(from: date.end)
        
        return (startHour, endHour)
    }
    
    static func ==(lhs: Activity, rhs: Activity) -> Bool {
        lhs.id == rhs.id
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

extension String {
    var toActivityID: ActivityID {
        ActivityID(value: self)
    }
}
