//
//  ServiceActivite.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-02.
//

import Foundation
import FirebaseCore
import FirebaseFirestore

@MainActor
class ActivityService: ObservableObject {
    private let activityRepository = FirestoreActivityRepository.shared
    private let midnightTimestamp: Timestamp
    
    @Published var activities: [Activity] = []
    
    init() {
        self.midnightTimestamp = ActivityService.createMidnightTimestamp()
    }
    
    private static func createMidnightTimestamp() -> Timestamp {
        return Timestamp(date: Calendar.current.startOfDay(for: Date()))
    }
    
    func saveActivityAsync(activity: Activity) -> String? {
        do {
            let docID = try activityRepository.saveActivity(for: activity)
            return docID
        } catch {
            print("Failed to save activity:", error)
            return nil
        }
    }
    
    func updateParticipants(for aid: String, with uid: String, remove: Bool) async throws {
        try await activityRepository.updateActivityParticipants(for: aid, with: uid, remove: remove)
    }
    
    func updateBookmarkedBy(activityId: String, userId: String, isBookmarked: Bool) async throws {
        let ref = Firestore.firestore()
            .collection("activities")
            .document(activityId)
        
        if isBookmarked {
            try await ref.updateData([
                "bookmarkedBy": FieldValue.arrayUnion([userId])
            ])
        } else {
            try await ref.updateData([
                "bookmarkedBy": FieldValue.arrayRemove([userId])
            ])
        }
    }

    func updateStatusAndSpots(activityId: String) async {
        do {
            try await activityRepository.updateStatusAndSpots(for: activityId)
        } catch {
            print("Maj statut/places: \(error)")
        }
    }

    func deleteActivity(_ activity: Activity) async {
        do {
            try await activityRepository.deleteActivity(activity)
        } catch {
            print(error.localizedDescription)
        }
    }
    
    func fetchActivitiesByInfrastructure(infraId: String) async -> [Activity] {
        await activityRepository.fetchActivitiesByInfrastructureID(for: infraId, startAt: midnightTimestamp)
    }
    
    // MARK: the following functions update a publisher for view models that assign their own variable to it
    func fetchAllActivities() async {
        do {
            let snapshot = try await Firestore.firestore()
                .collection("activities")
                .whereField("date.start", isGreaterThanOrEqualTo: midnightTimestamp) // don't fetch past activities
                .whereField("finishedStatus", isEqualTo: ActivityFinishedState.ongoing.rawValue)
                .getDocuments()
            
            let convertedActivities = try snapshot.documents.map { doc in
                let dto = try doc.data(as: ActivityDTO.self)
                var activity = dto.toActivity()
                activity.id = doc.documentID
                
                return activity
            }
            
            // update the publisher
            self.activities = convertedActivities
            
        } catch {
            print("Error fetching activities: \(error)")
        }
    }
    
    func fetchActivitiesByIds(ids: [String]) async {
        guard !ids.isEmpty else {
            self.activities = []
            return
        }

        do {
            let snapshot = try await Firestore.firestore()
                .collection("activities")
                .whereField(FieldPath.documentID(), in: ids)
                .getDocuments()

            let convertedActivities = try snapshot.documents.map { doc in
                let dto = try doc.data(as: ActivityDTO.self)
                var activity = dto.toActivity()
                activity.id = doc.documentID
                return activity
            }

            // update the publisher
            self.activities = convertedActivities
            
        } catch {
            print("Error fetching favorite activities: \(error)")
            self.activities = []
        }
    }
    
    func fetchActivitiesByInfrastructureAndDateAsync(id: String, startDate: Date, endDate: Date?) async {
        let convertedActivities = await fetchActivitiesByInfrastructure(infraId: id)
        
        // filter by same day
        let filteredActivities = convertedActivities
            .filter {
                if let endDate = endDate {
                    return (startDate...endDate).contains($0.date.start)
                }
                return Calendar.current.isDate($0.date.start, inSameDayAs: startDate)
            }
            .sorted { $0.date.start < $1.date.start }

        // update the publisher
        self.activities = filteredActivities
    }
    
    // Not touching this until refactoring of the ActivityDetails
    // MARK: A UPDATE AVEC LE NOUVEAU ID FETCHED
    func updateActivityTitle(activityId: String, newTitle: String, completion: @escaping (Error?) -> Void) {
        let reference = Firestore.firestore()
            .collection("activities")
            .document(activityId)
        
        reference.updateData([
            "title": newTitle
        ]) { error in
            completion(error)
        }
    }
    
    func fetchActivityIdByInfraId(_ infraId: String, completion: @escaping (String?, Error?) -> Void) {
        Firestore.firestore()
            .collection("activities")
            .whereField("infrastructureId", isEqualTo: infraId)
            .limit(to: 1)
            .getDocuments { snapshot, error in
                if let error = error {
                    completion(nil, error)
                    return
                }

                guard let doc = snapshot?.documents.first else {
                    completion(nil, nil) // No document found
                    return
                }

                completion(doc.documentID, nil)
            }
    }
}
