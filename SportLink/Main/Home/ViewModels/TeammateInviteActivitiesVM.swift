//
//  TeammateInviteActivitiesVM.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-10.
//

import Foundation
import FirebaseFirestore

@MainActor
final class TeammateInviteActivitiesVM: ObservableObject {
    @Published var activities: [Activity] = []
    @Published var isLoading = false
    @Published var invitedActivityIDs: Set<String> = []
    @Published var sendingActivityID: String?
    
    func loadHostedActivities(excluding teammateID: String) {
        Task { @MainActor in
            do {
                isLoading = true
                invitedActivityIDs = []
                sendingActivityID = nil
                let user = try AuthenticationManager.shared.getAuthenticatedUserResult()
                let midnight = Timestamp(date: Calendar.current.startOfDay(for: Date()))
                
                let snapshot = try await Firestore.firestore()
                    .collection("activities")
                    .whereFilter(
                        Filter.orFilter([
                            Filter.whereField("organizerId", isEqualTo: user.uid),
                            Filter.andFilter([
                                Filter.whereField("playerIds", arrayContains: user.uid),
                                Filter.whereField("areInvitationsOpen", isEqualTo: true)
                            ])
                        ])
                    )
                    .whereField("date.start", isGreaterThanOrEqualTo: midnight)
                    .whereField("finishedStatus", isEqualTo: ActivityFinishedState.ongoing.rawValue)
                    .getDocuments()
                
                let fetchedActivities = try snapshot.documents.compactMap { doc -> Activity? in
                    let dto = try doc.data(as: ActivityDTO.self)
                    var activity = dto.toActivity()
                    activity.id = doc.documentID
                    return activity
                }
                .filter { activity in
                    activity.organizerID.value != teammateID &&
                    !activity.players.contains(where: { $0.value == teammateID }) &&
                    activity.status != .cancelled
                }
                .sorted { $0.date.start < $1.date.start }
                
                activities = fetchedActivities
            } catch {
                activities = []
                print("Failed loading hosted activities for invites: \(error)")
            }
            isLoading = false
        }
    }
}
