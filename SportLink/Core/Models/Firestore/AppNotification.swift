//
//  AppNotification.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-12-28.
//

import Foundation
import FirebaseFirestore
import SwiftUI
import SwiftData

struct AppNotification: Identifiable, Codable {
    @DocumentID var id: String?
    
    let userId: String
    let type: NotificationType
    let activityId: String?
    var status: NotificationStatus
    let createdAt: Date
}

struct AppNotificationDTO: Identifiable, Codable {
    @DocumentID var id: String?
    
    let userId: String
    let type: String
    let activityId: String?
    var status: String
    
    @ServerTimestamp var createdAt: Timestamp?
}

extension AppNotificationDTO {
    func toAppNotification() -> AppNotification {
        var notification = AppNotification(
            userId: self.userId,
            type: NotificationType(rawValue: self.type) ?? .activityFinishedConfirmOrganizer,
            activityId: self.activityId,
            status: NotificationStatus(rawValue: self.status) ?? .unread,
            createdAt: (self.createdAt ?? Timestamp()).dateValue()
        )
        
        notification.id = self.id
        return notification
    }
}

extension AppNotification {
    var title: String {
        switch type {
        case .activityFinishedConfirmOrganizer:
            return "review this activity"
        case .activityInvitation:
            return "someone invited you"
        case .activityParticipantRemoval:
            return "you got removed from an activity"
        case .activityCreationFromInterest:
            return "new activity from one of your interests"
        }
    }
    
    static var mockSample: AppNotification {
        var noti = AppNotification(
            userId: "",
            type: .activityFinishedConfirmOrganizer,
            activityId: nil,
            status: .unread,
            createdAt: .now
        )
        
        noti.id = ""
        
        return noti
    }
}

enum NotificationStatus: String, Codable {
    case unread
    case read
    case confirmed
}

enum NotificationType: String, Codable {
    case activityFinishedConfirmOrganizer = "ACTIVITY_FINISHED_CONFIRM_ORGANIZER"
    case activityInvitation = "ACTIVITY_INVITATION"
    case activityParticipantRemoval = "ACTIVITY_PARTICIPANT_REMOVAL"
    case activityCreationFromInterest = "ACTIVITY_CREATION_FROM_INTEREST"

    var rowAction: NotificationRowAction {
        switch self {
        case .activityFinishedConfirmOrganizer:
            return .sheet
        case .activityInvitation:
            return .activityDetails
        case .activityParticipantRemoval:
            return .activityDetails
        case .activityCreationFromInterest:
            return .activityDetails
        }
    }
    
    var totalPages: Int {
        switch self {
        case .activityFinishedConfirmOrganizer:
            return 3
        case .activityInvitation:
            return 0
        case .activityParticipantRemoval:
            return 0
        case .activityCreationFromInterest:
            return 0
        }
    }
    
    @ViewBuilder
    func view(notification: AppNotification, activity: Activity?) -> some View {
        if let activity {
            ActivityRelatedNotificationRow(notification: notification, activity: activity)
        } else {
            NotificationLoadingRow(notification: notification)
        }
    }
    
    @ViewBuilder
    func sheetContent(
        notification: AppNotification,
        activity: Activity?,
        participantInfos: Binding<[ParticipantInfo]>,
        selectedIDs: Binding<Set<ParticipantInfo>>,
        pageIndex: Int,
        winners: Binding<[ParticipantInfo]>,
        losers: Binding<[ParticipantInfo]>,
        gameOutcome: Binding<GameOutcome?>
    ) -> some View {
        switch self {
        case .activityFinishedConfirmOrganizer:
            if let activity, !participantInfos.isEmpty {
                OrganizerConfirmationSheetContent(
                    participantInfos: participantInfos,
                    selectedIDs: selectedIDs,
                    activity: activity,
                    pageIndex: pageIndex,
                    winners: winners,
                    losers: losers,
                    gameOutcome: gameOutcome
                )
            } else {
                EmptyView()
            }
        case .activityInvitation:
            EmptyView()
        case .activityParticipantRemoval:
            EmptyView()
        case .activityCreationFromInterest:
            EmptyView()
        }
    }
}

enum NotificationRowAction {
    case sheet
    case activityDetails
}
