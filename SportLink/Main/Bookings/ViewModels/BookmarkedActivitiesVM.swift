//
//  BookmarkedActivitiesVM.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-08-10.
//

import SwiftUI
import FirebaseFirestore
import Combine

@MainActor
class BookmarkedActivitiesVM: BaseActivitiesVM {
    private let session: UserSession
    private var currentUserId: String?
    private var hasSyncedExistingBookmarks = false
    private var cancellables: Set<AnyCancellable> = []
    
    init(activityService: ActivityService, session: UserSession) {
        self.session = session
        super.init(activityService: activityService, logTag: "bookmarked")
        
        session.$user
            .compactMap { $0?.bookmarkedActivities.map(\.value) }
            .removeDuplicates()
            .sink { [weak self] ids in
                self?.syncExistingBookmarksIfNeeded(ids: ids)
            }
            .store(in: &cancellables)
    }
    
    override func buildQuery(for userId: String) -> Query {
        currentUserId = userId
        if let ids = session.user?.bookmarkedActivities.map(\.value) {
            syncExistingBookmarksIfNeeded(ids: ids)
        }
        
        return Firestore.firestore()
            .collection("activities")
            .whereField("bookmarkedBy", arrayContains: userId)
            .whereField("date.start", isGreaterThanOrEqualTo: midnightTimestamp)
            .whereField("finishedStatus", isEqualTo: ActivityFinishedState.ongoing.rawValue)
    }
    
    private func syncExistingBookmarksIfNeeded(ids: [String]) {
        guard !hasSyncedExistingBookmarks else { return }
        guard let uid = currentUserId else { return }
        
        if ids.isEmpty {
            hasSyncedExistingBookmarks = true
            return
        }
        
        hasSyncedExistingBookmarks = true
        Task {
            for id in ids {
                do {
                    try await activityService.updateBookmarkedBy(
                        activityId: id,
                        userId: uid,
                        isBookmarked: true
                    )
                } catch {
                    print("Error syncing bookmark \(id): \(error)")
                }
            }
        }
    }
}
