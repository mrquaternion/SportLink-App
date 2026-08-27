//
//  FirestoreActivityInterestRepository.swift
//  SportLink
//
//  Created by Codex on 2026-08-18.
//

import FirebaseFirestore

protocol ActivityInterestRepository {
    func create(_ interest: ActivityInterestDTO) throws -> String
    func delete(_ interestId: String)
    func createNotification(for participantIds: [String], activityId: String) async throws
}

struct FirestoreActivityInterestRepository: ActivityInterestRepository {
    static let shared = FirestoreActivityInterestRepository()

    func create(_ interest: ActivityInterestDTO) throws -> String {
        let reference = try Firestore.firestore()
            .collection("activity_interests")
            .addDocument(from: interest)

        return reference.documentID
    }
    
    func delete(_ interestId: String) {
        Firestore.firestore()
            .collection("activity_interests")
            .document(interestId)
            .delete()
    }
    
    func createNotification(for participantIds: [String], activityId: String) async throws {
        let db = Firestore.firestore()
        let batch = db.batch()
        
        for participantId in participantIds {
            let notification = AppNotification(
                userId: participantId,
                type: .activityCreationFromInterest,
                activityId: activityId,
                status: .unread,
                createdAt: .now
            )
            
            let doc = db.collection("notifications").document()
            
            try batch.setData(from: notification, forDocument: doc)
        }
        
        try await batch.commit()
    }
}
