//
//  PastBookingsVM.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-08-22.
//

import FirebaseFirestore

class PastBookingsVM: BaseActivitiesVM {
    
    init(activityService: ActivityService) {
        super.init(activityService: activityService, logTag: "past")
    }
    
    override func buildQuery(for userId: String) -> Query {
        Firestore.firestore()
            .collection("activities")
            .whereFilter(
                Filter.orFilter([
                    Filter.whereField("organizerId", isEqualTo: userId),
                    Filter.whereField("playerIds", arrayContains: userId)
                ])
            )
            .whereField("finishedStatus", in: [
                ActivityFinishedState.pendingConfirmation.rawValue,
                ActivityFinishedState.confirmed.rawValue,
                ActivityFinishedState.processed.rawValue
            ])
            .order(by: "date.end", descending: true)
    }
}
