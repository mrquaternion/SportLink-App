//
//  FirestoreActivityRepository.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-20.
//

import Foundation
import FirebaseFirestore

private enum ActivityJoinGuardError: LocalizedError {
    case notFound
    case alreadyEnded
    case full
    
    var errorDescription: String? {
        switch self {
        case .notFound:
            return "Activity not found."
        case .alreadyEnded:
            return "Activity has already ended."
        case .full:
            return "Activity is full."
        }
    }
}

protocol ActivityRepository {
    
    /**
        Encodes the `Activity` object into a format that `Firestore` will understand
        and saves it to the right collection.
     
        - Parameter activity: The activity object containing all its content at creation.
     
        - Throws: Network error.
     
        - Returns: The activity document ID on success
     */
    func saveActivity(for activity: Activity) throws -> String
    
    /**
        Fetches an activity document by its document ID and encodes it. The ID has
        previously been obtained through another object, signaling that the activity
        content is needed for further process.
        
        - Parameter id: The document ID of the activity.
     
        - Throws: `NSError` indicating a fetching error of the document.
     
        - Returns: An activity object encoded from the document reference.
     */
    func fetchActivityByID(for id: String) async throws -> Activity
    
    /**
        Fetches the document for each of the activities by an infrastructure ID and encodes
        them. This is useful to group all the ongoing activities at a certain infrastructure.
     
        - Parameter id: The ID of an infrastructure, coming from the dedicated JSONs.
        - Parameter startAt: The date at which the filtering is starting.
     
        - Returns: A list of activity objects encoded from the documents references
     */
    func fetchActivitiesByInfrastructureID(for id: String, startAt: Timestamp) async -> [Activity]
    
    /**
        Updates the participants field of an activity with its document ID.
     
        - Parameter id: The document ID of the activity.
        - Parameter pid: The document ID of the user.
        - Parameter remove: Boolean signaling whether the user ID is being added to the list or remove.
     
        - Throws: `NSError` indicating the fail of content update, catched within his callers (views).
     */
    func updateActivityParticipants(for id: String, with pid: String, remove: Bool) async throws

    /**
        Updates the activity status based on remaining spots.

        - Parameter id: The document ID of the activity.

        - Throws: `NSError` indicating the fail of status update.
     */
    func updateStatusAndSpots(for id: String) async throws

    /**
        Deletes the activity document.

        - Parameter activity: The activity to delete.

        - Throws: `NSError` indicating the fail of deletion.
     */
    func deleteActivity(_ activity: Activity) async throws
}

struct FirestoreActivityRepository: ActivityRepository {
    
    static let shared = FirestoreActivityRepository()
    
    func saveActivity(for activity: Activity) throws -> String {
        let dto = activity.toDTO()
        
        let ref = try Firestore.firestore()
            .collection("activities")
            .addDocument(from: dto)
        
        print("Activity saved with ID:", ref.documentID)
        return ref.documentID
    }
    
    func fetchActivityByID(for id: String) async throws -> Activity {
        let snapshot = try await Firestore.firestore()
            .collection("activities")
            .document(id)
            .getDocument()

        guard snapshot.exists, let _ = snapshot.data() else {
            throw NSError(
                domain: "FirestoreActivityRepository",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "Activity document not found for id: \(id)"]
            )
        }

        let dto = try snapshot.data(as: ActivityDTO.self)
        var activity = dto.toActivity()
        activity.id = snapshot.documentID
        
        return activity
    }
    
    func fetchActivitiesByInfrastructureID(for id: String, startAt: Timestamp) async -> [Activity] {
        do {
            let snapshot = try await Firestore.firestore()
                .collection("activities")
                .whereField("infrastructureId", isEqualTo: id)
                .whereField("date.start", isGreaterThanOrEqualTo: startAt)
                .whereField("finishedStatus", isEqualTo: ActivityFinishedState.ongoing.rawValue)
                .getDocuments()

            let convertedActivities = try snapshot.documents.map { doc in
                let dto = try doc.data(as: ActivityDTO.self)
                var activity = dto.toActivity()
                activity.id = doc.documentID
                
                return activity
            }
            
            return convertedActivities
        } catch {
            print("Error fetching activities: \(error)")
            return []
        }
    }
    
    func updateActivityParticipants(for id: String, with pid: String, remove: Bool) async throws {
        let requeteSnapshot = Firestore.firestore()
            .collection("activities")
            .document(id)
        
        if remove {
            try await requeteSnapshot.updateData([
                "playerIds": FieldValue.arrayRemove([pid])
            ])
        } else {
            let now = Date()
            
            // transaction to avoid two users joing at same time
            // or joining right when activity ends
            _ = try await Firestore.firestore().runTransaction { transaction, errorPointer in
                let snapshot: DocumentSnapshot
                do {
                    snapshot = try transaction.getDocument(requeteSnapshot)
                } catch {
                    errorPointer?.pointee = error as NSError
                    return nil
                }
                
                guard snapshot.exists else {
                    errorPointer?.pointee = ActivityJoinGuardError.notFound as NSError
                    return nil
                }
                
                let dto: ActivityDTO
                do {
                    dto = try snapshot.data(as: ActivityDTO.self)
                } catch {
                    errorPointer?.pointee = error as NSError
                    return nil
                }
                
                let activity = dto.toActivity()
                let isEnded = activity.finishedStatus != .ongoing || activity.date.end <= now
                if isEnded {
                    errorPointer?.pointee = ActivityJoinGuardError.alreadyEnded as NSError
                    return nil
                }
                
                let joinedUser = pid.toUserID
                let hasRemainingSpots = activity.numberOfPlayers - activity.players.count > 0
                if activity.status == .full || !hasRemainingSpots {
                    errorPointer?.pointee = ActivityJoinGuardError.full as NSError
                    return nil
                }
                
                if activity.players.contains(joinedUser) {
                    return nil
                }
                
                transaction.updateData([
                    "playerIds": FieldValue.arrayUnion([pid]),
                ], forDocument: requeteSnapshot)
                
                return nil
            }
        }
    }

    func updateStatusAndSpots(for id: String) async throws {
        let ref = Firestore.firestore()
            .collection("activities")
            .document(id)

        let snap = try await ref.getDocument()
        guard
            let nb = snap.data()?["numberOfPlayers"] as? Int,
            let participants = snap.data()?["playerIds"] as? [String]
        else { return }

        let placesLeft = max(nb - participants.count, 0)
        let status: ActivityState = (placesLeft == 0) ? .full : .open

        try await ref.updateData([
            "status": status.rawValue,
            "updatedTimestamp": FieldValue.serverTimestamp()
        ])
    }

    func deleteActivity(_ activity: Activity) async throws {
        guard let activityID = activity.id else { return }

        try await Firestore.firestore()
            .collection("activities")
            .document(activityID)
            .delete()
        
        try await deleteNotificationsRelatedToActivity(activityID)
    }
    
    private func deleteNotificationsRelatedToActivity(_ activityID: String) async throws {
        let snapshot = try await Firestore.firestore()
            .collection("notifications")
            .whereField("activityId", isEqualTo: activityID)
            .getDocuments()
        
        for doc in snapshot.documents {
            try await doc.reference.delete()
        }
    }
}
