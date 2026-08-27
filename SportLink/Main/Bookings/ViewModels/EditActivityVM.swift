//
//  EditActivityVM.swift
//  SportLink
//
//  Created by Michel Lamothe on 2025-07-17.
//

import FirebaseFirestore

enum EditActivitySaveError: Error {
    case missingActivityID
}

@MainActor
func saveActivityChanges(_ activity: Activity) async throws -> Activity {
    guard let id = activity.id else {
        throw EditActivitySaveError.missingActivityID
    }

    try await Firestore.firestore()
        .collection("activities")
        .document(id)
        .updateData([
            "title": activity.title,
            "date.start": Timestamp(date: activity.date.start),
            "date.end": Timestamp(date: activity.date.end),
            "numberOfPlayers": activity.numberOfPlayers,
            "description": activity.description,
            "areInvitationsOpen": activity.areInvitationsOpen
        ])

    return try await FirestoreActivityRepository.shared.fetchActivityByID(for: id)
}
