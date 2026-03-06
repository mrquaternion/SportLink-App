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
class BookmarkedActivitiesVM: ObservableObject {
    private let activityService: ActivityService
    private let session: UserSession
    
    private var listener: ListenerRegistration?
    private var hasStarted = false
    private var currentUserId: String?
    private var hasSyncedExistingBookmarks = false
    private var cancellables: Set<AnyCancellable> = []
    private let midnightTimestamp: Timestamp
    
    @Published var isLoading = false
    @Published var selectedActivity: Activity?
    @Published private(set) var activities: [Activity] = []
    @Published private(set) var hasLoaded = false
    
    init(activityService: ActivityService, session: UserSession) {
        self.activityService = activityService
        self.session = session
        self.midnightTimestamp = BookmarkedActivitiesVM.createMidnightTimestamp()
        
        session.$user
            .compactMap { $0?.bookmarkedActivities.map(\.value) }
            .removeDuplicates()
            .sink { [weak self] ids in
                self?.syncExistingBookmarksIfNeeded(ids: ids)
            }
            .store(in: &cancellables)
    }
    
    deinit {
        listener?.remove()
    }
    
    private static func createMidnightTimestamp() -> Timestamp {
        Timestamp(date: Calendar.current.startOfDay(for: Date()))
    }
    
    func startListening() {
        guard !hasStarted else { return }
        hasStarted = true
        isLoading = true
        
        do {
            let user = try AuthenticationManager.shared.getAuthenticatedUserResult()
            currentUserId = user.uid
            if let ids = session.user?.bookmarkedActivities.map(\.value) {
                syncExistingBookmarksIfNeeded(ids: ids)
            }
            
            listener?.remove()
            listener = Firestore.firestore()
                .collection("activities")
                .whereField("bookmarkedBy", arrayContains: user.uid)
                .whereField("date.start", isGreaterThanOrEqualTo: midnightTimestamp)
                .whereField("finishedStatus", isEqualTo: ActivityFinishedState.ongoing.rawValue)
                .addSnapshotListener { [weak self] snapshot, error in
                    guard let self else { return }
                    
                    if let error {
                        print("Error (bookmarked listener): \(error)")
                        self.activities = []
                        self.isLoading = false
                        self.hasLoaded = true
                        return
                    }
                    
                    guard let docs = snapshot?.documents else {
                        self.activities = []
                        self.isLoading = false
                        self.hasLoaded = true
                        return
                    }
                    
                    do {
                        let convertedActivities = try docs.map { doc in
                            let dto = try doc.data(as: ActivityDTO.self)
                            var activity = dto.toActivity()
                            activity.id = doc.documentID
                            return activity
                        }
                        
                        self.activities = convertedActivities
                    } catch {
                        print("Error (bookmarked map): \(error)")
                        self.activities = []
                    }
                    
                    self.isLoading = false
                    self.hasLoaded = true
                }
            
        } catch {
            print("Erreur lors de l'obtention de l'utilisateur : \(error)")
            isLoading = false
            hasStarted = false
            hasLoaded = true
        }
    }
    
    func stopListening() {
        listener?.remove()
        listener = nil
        hasStarted = false
    }
    
    func refresh() async {
        stopListening()
        startListening()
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
    
    func bindingActivite(id: String) -> Binding<Activity>? {
        guard let initial = activities.first(where: { $0.id == id }) else { return nil }
        return Binding(
            get: { [weak self] in
                guard let self = self else { return initial }
                return self.activities.first(where: { $0.id == id }) ?? initial
            },
            set: { [weak self] newValue in
                guard let self = self,
                      let index = self.activities.firstIndex(where: { $0.id == id }) else { return }
                self.activities[index] = newValue
            }
        )
    }
}
