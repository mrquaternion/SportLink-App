//
//  NotificationsService.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-12-28.
//

import FirebaseAuth
import FirebaseFirestore
import Combine

@MainActor
class NotificationService: ObservableObject {
    private let activityRepository = FirestoreActivityRepository.shared
    
    @Published var notificationItems: [(AppNotification, Activity?)] = []
    
    private var listener: ListenerRegistration?
    private var authListener: AuthStateDidChangeListenerHandle?
    
    init() {
        listenToAuth()
    }
    
    // Let us not depend on Session in the root (ApplicationSportLink)
    private func listenToAuth() {
        authListener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            guard let self else { return }
            
            if let user {
                self.startListening(for: user.uid)
            } else {
                self.stopListening()
            }
        }
    }
    
    private func startListening(for uid: String) {
        listener?.remove()
        
        listener = Firestore.firestore()
            .collection("notifications")
            .whereField("userId", isEqualTo: uid)
            .whereField("status", in: [NotificationStatus.unread.rawValue,
              NotificationStatus.read.rawValue])
            .order(by: "createdAt", descending: true)
            .addSnapshotListener { snapshot, error in
                guard let docs = snapshot?.documents else { return }

                let notifications: [AppNotification] = docs.compactMap { doc in
                    try? doc.data(as: AppNotification.self)
                }
                
                Task { @MainActor in
                    self.notificationItems = await self.buildNotificationItems(from: notifications)
                    print(notifications)
                }
            }
    }
    
    private func buildNotificationItems(from notifications: [AppNotification]) async -> [(AppNotification, Activity?)] {
        await withTaskGroup(of: (AppNotification, Activity?).self) { group in
            for notif in notifications {
                group.addTask {
                    var activity: Activity? = nil
                    if let activityId = notif.activityId {
                        activity = try? await self.activityRepository.fetchActivityByID(for: activityId)
                    }
                    return (notif, activity)
                }
            }
            
            var results: [(AppNotification, Activity?)] = []
            for await item in group {
                results.append(item)
            }
            return results
        }
    }
    
    func markNotificationStatus(for notification: AppNotification, newStatus: NotificationStatus, winners: [ParticipantInfo]) async throws {
        guard let nid = notification.id else { throw URLError(.badServerResponse) /* for now, not a good habit */ }
       
        let notificationRef = Firestore.firestore()
            .collection("notifications")
            .document(nid)
        
        guard let activityID = notification.activityId else { throw NotificationError.missingActivityID }
        
        let activityRef = Firestore.firestore()
            .collection("activities")
            .document(activityID)
        
        // verify that the activity exists before updating
        let activitySnapshot = try await activityRef.getDocument()
        guard activitySnapshot.exists else { throw NotificationError.activityNotFound(activityID) }
        
        switch notification.type {
        case .activityFinishedConfirm_Organizer:
            try await activityRef.updateData(["winners": winners.map { $0.id }])
        case .activityInvitation:
            // MARK: To fill
            break
        }
        
        try await notificationRef.updateData(["status": newStatus.rawValue])
    }

    func sendActivityInvitation(to userId: String, activityId: String) async throws {
        let ref = Firestore.firestore().collection("notifications")

        let existingInviteSnapshot = try await ref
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

        _ = try ref.addDocument(from: dto)
    }
    
    func stopListening() {
        listener?.remove()
        listener = nil
        notificationItems = []
    }
}

enum NotificationError: LocalizedError {
    case missingNotificationID
    case missingActivityID
    case activityNotFound(String)
    case invitationAlreadySent
    
    var errorDescription: String? {
        switch self {
        case .missingNotificationID:
            return "Notification ID is missing"
        case .missingActivityID:
            return "Activity ID is missing for this notification type"
        case .activityNotFound(let id):
            return "Activity with ID \(id) does not exist"
        case .invitationAlreadySent:
            return "Invitation already sent for this activity"
        }
    }
}
