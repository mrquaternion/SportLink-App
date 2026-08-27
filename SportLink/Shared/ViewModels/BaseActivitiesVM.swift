//
//  BaseActivitiesVM.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-08-22.
//

import SwiftUI
import FirebaseFirestore

@MainActor
class BaseActivitiesVM: ObservableObject {
    let activityService: ActivityService
    
    @Published var isLoading = false
    @Published var selectedActivity: Activity?
    @Published private(set) var activities: [Activity] = []
    @Published private(set) var hasLoaded = false
    
    let midnightTimestamp: Timestamp
    private var listener: ListenerRegistration?
    private var hasStarted = false
    private let logTag: String
    
    init(activityService: ActivityService, logTag: String) {
        self.activityService = activityService
        self.logTag = logTag
        self.midnightTimestamp = Self.createMidnightTimestamp()
    }
    
    deinit {
        listener?.remove()
    }
    
    private static func createMidnightTimestamp() -> Timestamp {
        Timestamp(date: Calendar.current.startOfDay(for: Date()))
    }
    
    func buildQuery(for userId: String) -> Query {
        fatalError("Subclasses must override buildQuery(for:)")
    }
    
    func startListening() {
        guard !hasStarted else { return }
        hasStarted = true
        isLoading = true
        
        do {
            let user = try AuthenticationManager.shared.getAuthenticatedUserResult()
            
            listener?.remove()
            listener = buildQuery(for: user.uid)
                .addSnapshotListener { [weak self] snapshot, error in
                    guard let self else { return }
                    
                    if let error {
                        print("Error (\(self.logTag) listener): \(error)")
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
                        self.activities = try docs.map { doc in
                            let dto = try doc.data(as: ActivityDTO.self)
                            var activity = dto.toActivity()
                            activity.id = doc.documentID
                            return activity
                        }
                    } catch {
                        print("Error (\(self.logTag) map): \(error)")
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
    
    func mutateActiviy(id: String, _ mutate: (inout Activity) -> Void) {
        guard let index = activities.firstIndex(where: { $0.id == id }) else {
            print("Activity with ID \(id) not found locally")
            return
        }
        mutate(&activities[index])
    }
}
