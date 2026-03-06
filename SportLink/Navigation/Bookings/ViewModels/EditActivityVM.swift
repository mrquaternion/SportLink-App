//
//  EditActivityVM.swift
//  SportLink
//
//  Created by Michel Lamothe on 2025-07-17.
//

import SwiftUI
import FirebaseFirestore

@MainActor
func saveTitle(
    title: String,
    activity: Activity,
    activityService: ActivityService,
    onSuccess: @escaping () -> Void
) {
    guard let id = activity.id else { return }

    activityService.updateActivityTitle(activityId: id, newTitle: title) { error in
        guard error == nil else { return }
        onSuccess()
    }
}

@MainActor
func saveDate(
    activity: Activity,
    onSuccess: @escaping () -> Void
) {
    guard let id = activity.id else { return }

    let db = Firestore.firestore()
    db.collection("activities")
      .document(id)
      .updateData([
            "date.start": Timestamp(date: activity.date.start),
            "date.end": Timestamp(date: activity.date.end)
    ]) { error in
        guard error == nil else {
            print("Erreur lors de la mise à jour : \(error!)")
            return
        }
        onSuccess()
    }
}

@MainActor
func saveParticipants(
    activity: Activity,
    onSuccess: @escaping () -> Void
) {
    guard let id = activity.id else { return }

    let db = Firestore.firestore()
    db.collection("activities")
        .document(id)
        .updateData([
            "numberOfPlayers": activity.numberOfPlayers
        ]) { error in
            guard error == nil else {
                print("Erreur lors de la mise à jour du nombre de participants : \(error!)")
                return
            }

            onSuccess()
        }
}

@MainActor
func saveInvitationsStatus(
    activity: Activity,
    onSuccess: @escaping () -> Void
) {
    guard let id = activity.id else { return }

    let db = Firestore.firestore()
    db.collection("activities")
      .document(id)
      .updateData([
        "areInvitationsOpen": activity.areInvitationsOpen
    ]) { error in
        guard error == nil else {
            print("Erreur lors de la mise à jour des invitations ouvertes : \(error!)")
            return
        }
        onSuccess()
    }
}

@MainActor
func saveDescription(
    activity: Activity,
    onSuccess: @escaping () -> Void
) {
    guard let id = activity.id else { return }

    let db = Firestore.firestore()
    db.collection("activities")
      .document(id)
      .updateData([
        "description": activity.description
    ]) { error in
        guard error == nil else {
            print("Erreur lors de la mise à jour de la description : \(error!)")
            return
        }

        onSuccess()
    }
}
