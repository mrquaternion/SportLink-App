//
//  GoingActivitiesVM.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-30.
//

import SwiftUI
import FirebaseFirestore

@MainActor
class GoingActivitiesVM: ObservableObject {
    
    private let activitiesService: ActivityService
    
    @Published var isLoading = false
    @Published var selectedActivity: Activity?
    @Published private(set) var activities: [Activity] = []
    @Published private(set) var hasLoaded = false
    
    private let midnightTimestamp: Timestamp
    private var listener: ListenerRegistration?
    private var hasStarted = false
    
    init(serviceActivites: ActivityService) {
        self.activitiesService = serviceActivites
        self.midnightTimestamp = GoingActivitiesVM.createMidnightTimestamp()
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
            
            listener?.remove()
            listener = Firestore.firestore()
                .collection("activities")
                .whereField("playerIds", arrayContains: user.uid)
                .whereField("date.start", isGreaterThanOrEqualTo: midnightTimestamp)
                .whereField("finishedStatus", isEqualTo: ActivityFinishedState.ongoing.rawValue)
                .addSnapshotListener { [weak self] snapshot, error in
                    guard let self else { return }
                    
                    if let error {
                        print("Error (going listener): \(error)")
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
                        print("Error (going map): \(error)")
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
