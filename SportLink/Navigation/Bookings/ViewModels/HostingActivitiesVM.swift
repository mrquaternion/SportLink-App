//
//  HostingActivitiesVM.swift
//  SportLink
//
//  Created by Michel Lamothe on 2025-07-10.
//

import SwiftUI
import Foundation
import FirebaseFirestore

@MainActor
class HostingActivitiesVM: ObservableObject {
    let activitiesService: ActivityService
    
    @Published var isLoading = false
    @Published var selectedActivity: Activity?
    @Published private(set) var activities: [Activity] = []
    @Published private(set) var hasLoaded = false
    
    private let midnightTimestamp: Timestamp
    private var listener: ListenerRegistration?
    private var hasStarted = false
    
    init(serviceActivites: ActivityService) {
        self.activitiesService = serviceActivites
        self.midnightTimestamp = HostingActivitiesVM.createMidnightTimestamp()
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
                .whereField("organizerId", isEqualTo: user.uid)
                .whereField("date.start", isGreaterThanOrEqualTo: midnightTimestamp)
                .whereField("finishedStatus", isEqualTo: ActivityFinishedState.ongoing.rawValue)
                .addSnapshotListener { [weak self] snapshot, error in
                    guard let self else { return }
                    
                    if let error {
                        print("Error (hosted listener): \(error)")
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
                        print("Error (hosted map): \(error)")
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
    
    func updateTitleLocally(id: String, title: String) {
        if let index = activities.firstIndex(where: { $0.id == id }) {
            activities[index].title = title
        } else {
            print("Activité avec ID \(id) non trouvée localement.")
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
    
    func updateDateLocally(id: String, date: TimeWindow) {
        if let index = activities.firstIndex(where: { $0.id == id }) {
            activities[index].date = date
        } else {
            print("Activité avec ID \(id) non trouvée localement.")
        }
    }
    
    func updateNumberOfPlayersLocally(id: String, number: Int) {
        if let index = activities.firstIndex(where: { $0.id == id }) {
            activities[index].numberOfPlayers = number
        } else {
            print("Activité avec ID \(id) non trouvée localement pour maj joueurs.")
        }
    }
    
    func updateInvitationsStatusLocally(id: String, isAllowed: Bool) {
        if let index = activities.firstIndex(where: { $0.id == id }) {
            activities[index].areInvitationsOpen = isAllowed
        } else {
            print("Activité avec ID \(id) non trouvée localement.")
        }
    }
    
    func updateDescriptionLocally(id: String, description: String) {
        guard let index = activities.firstIndex(where: { $0.id == id }) else { return }
        activities[index].description = description
    }
}
