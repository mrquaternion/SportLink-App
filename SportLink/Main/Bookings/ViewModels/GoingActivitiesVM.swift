//
//  GoingActivitiesVM.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-30.
//

import SwiftUI
import FirebaseFirestore

class GoingActivitiesVM: BaseActivitiesVM {
    init(activityService: ActivityService) {
        super.init(activityService: activityService, logTag: "going")
    }
    
    override func buildQuery(for userId: String) -> Query {
        Firestore.firestore()
            .collection("activities")
            .whereField("playerIds", arrayContains: userId)
            .whereField("date.start", isGreaterThanOrEqualTo: midnightTimestamp)
            .whereField("finishedStatus", isEqualTo: ActivityFinishedState.ongoing.rawValue)
    }
}
