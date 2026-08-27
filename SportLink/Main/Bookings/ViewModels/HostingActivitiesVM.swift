//
//  HostingActivitiesVM.swift
//  SportLink
//
//  Created by Michel Lamothe on 2025-07-10.
//

import SwiftUI
import FirebaseFirestore

class HostingActivitiesVM: BaseActivitiesVM {

    init(activityService: ActivityService) {
        super.init(activityService: activityService, logTag: "hosted")
    }
    
    override func buildQuery(for userId: String) -> Query {
        Firestore.firestore()
            .collection("activities")
            .whereField("organizerId", isEqualTo: userId)
            .whereField("date.start", isGreaterThanOrEqualTo: midnightTimestamp)
            .whereField("finishedStatus", isEqualTo: ActivityFinishedState.ongoing.rawValue)
    }
    
    func updateTitleLocally(id: String, title: String) { mutateActiviy(id: id) { $0.title = title } }
    func updateDateLocally(id: String, date: TimeWindow) { mutateActiviy(id: id) { $0.date = date } }
    func updateNumberOfPlayersLocally(id: String, number: Int) { mutateActiviy(id: id) { $0.numberOfPlayers = number } }
    func updateInvitationsStatusLocally(id: String, isAllowed: Bool) { mutateActiviy(id: id) { $0.areInvitationsOpen = isAllowed } }
    func updateDescriptionLocally(id: String, description: String) { mutateActiviy(id: id) { $0.description = description } }
}
