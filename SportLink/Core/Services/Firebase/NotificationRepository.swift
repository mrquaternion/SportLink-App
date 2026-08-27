//
//  NotificationRepository.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-04-24.
//

import FirebaseFirestore

@MainActor
final class NotificationRepository {
    static let shared = NotificationRepository()
    
    let notificationReference = Firestore.firestore().collection("notifications")

    func sendActivityInvitation(to userId: String, activityId: String) async throws {
        let existingInviteSnapshot = try await notificationReference
            .whereField("userId", isEqualTo: userId)
            .whereField("activityId", isEqualTo: activityId)
            .whereField("type", isEqualTo: NotificationType.activityInvitation.rawValue)
            .whereField("status", isEqualTo: NotificationStatus.unread.rawValue)
            .limit(to: 1)
            .getDocuments()

        if existingInviteSnapshot.documents.first != nil {
            throw NotificationError.invitationAlreadySent
        }

        let dto = AppNotificationDTO(
            userId: userId,
            type: NotificationType.activityInvitation.rawValue,
            activityId: activityId,
            status: NotificationStatus.unread.rawValue,
            createdAt: nil
        )

        _ = try notificationReference.addDocument(from: dto)
    }
    
    func sendParticipantRemovalFromActivity(to userId: String, activityId: String) async throws {
        let dto = AppNotificationDTO(
            userId: userId,
            type: NotificationType.activityParticipantRemoval.rawValue,
            activityId: activityId,
            status: NotificationStatus.unread.rawValue,
            createdAt: nil
        )

        _ = try notificationReference.addDocument(from: dto)
    }
    
    func markNotificationStatus(
        for notification: AppNotification,
        newStatus: NotificationStatus,
        winners: [ParticipantInfo],
        participants: [ParticipantInfo],
        gameOutcome: GameOutcome?
    ) async throws {
        guard let nid = notification.id else { throw URLError(.badServerResponse) /* for now, not a good habit */ }
       
        let notificationRef = notificationReference.document(nid)
        
        guard let activityID = notification.activityId else { throw NotificationError.missingActivityID }
        
        let activityRef = Firestore.firestore()
            .collection("activities")
            .document(activityID)
        
        // verify that the activity exists before updating
        let activitySnapshot = try await activityRef.getDocument()
        guard activitySnapshot.exists else { throw NotificationError.activityNotFound(activityID) }
        
        switch notification.type {
        case .activityFinishedConfirmOrganizer where newStatus == .confirmed:
            guard let gameOutcome else { throw NotificationError.missingGameOutcome }
            let submittedWinners = gameOutcome == .winner ? winners.map(\.id) : []
            try await activityRef.updateData([
                "winners": submittedWinners,
                "confirmedParticipantIds": participants.map(\.id),
                "gameOutcome": gameOutcome.rawValue
            ])
        case .activityFinishedConfirmOrganizer:
            break
        case .activityInvitation:
            break
        case .activityParticipantRemoval:
            break
        case .activityCreationFromInterest:
            break
        }
        
        try await notificationRef.updateData(["status": newStatus.rawValue])
    }
}
