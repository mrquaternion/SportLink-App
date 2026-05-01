//
//  ExploreListVM.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-10.
//

import Foundation
import CoreLocation
import SwiftUI
import Combine
import FirebaseFirestore


enum SortOption { case dateAscending, dateDescending, distanceAscending, distanceDescending }

@MainActor
class DiscoverListVM: ObservableObject {
    private let activitiesService: ActivityService
    private let locationManager = LocalizationManager.shared
    private let midnightTimestamp: Timestamp
    private var listener: ListenerRegistration?
    private var hasStarted = false
    
    @Published var isLoading = false
    @Published private(set) var hasLoaded = false
    @Published var sortOption: SortOption = .dateAscending
    @Published var searchText: String = ""
    @Published var filteredStartDate: Date = .now {
        didSet {
            if filteredStartDate > filteredEndDate {
                filteredEndDate = filteredStartDate
            }
        }
    }
    @Published var filteredEndDate: Date = .now {
        didSet {
            if filteredEndDate < filteredStartDate {
                filteredStartDate = filteredEndDate
            }
        }
    }
    @Published var selectedSports: Set<String> = ["All"]
    
    @Published private(set) var activities: [Activity] = []
    @Published private(set) var sortedActivities: [Activity] = []
    
    let dateMin: Date
    let dateMax: Date
    
    init(serviceActivites: ActivityService) {
        self.activitiesService = serviceActivites
        self.midnightTimestamp = DiscoverListVM.createMidnightTimestamp()
        
        let (min, max, start) = Self.configureInitialDates()
        self.dateMin = min
        self.dateMax = max
        self.filteredStartDate = start
        self.filteredEndDate = max
        
        addSubscribers()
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
        
        listener?.remove()
        listener = Firestore.firestore()
            .collection("activities")
            .whereField("date.start", isGreaterThanOrEqualTo: midnightTimestamp)
            .whereField("finishedStatus", isEqualTo: ActivityFinishedState.ongoing.rawValue)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self else { return }
                
                if let error {
                    print("Error (discover listener): \(error)")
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
                    print("Error (discover map): \(error)")
                    self.activities = []
                }
                
                self.isLoading = false
                self.hasLoaded = true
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
    
    func addSubscribers() {
        $sortOption
            .combineLatest($searchText, $filteredStartDate, $filteredEndDate)
            .combineLatest($selectedSports)
            .combineLatest($activities)
            .map { combined in
                let (((option, text, startDate, endDate), sports), activities) = combined
                
                return self.searchFilterAndSort(
                    option: option,
                    text: text,
                    startDate: startDate,
                    endDate: endDate,
                    sports: sports,
                    activities: activities
                )
            }
            .assign(to: &$sortedActivities)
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
    
    func updateSelectedSports(_ name: String) {
        if name == "All" {
            if selectedSports == ["All"] {
                return
            } else {
                selectedSports = ["All"]
            }
        } else {
            if selectedSports.contains(name) {
                var tempSelectedSports = selectedSports
                tempSelectedSports.remove(name)
                
                if tempSelectedSports.isEmpty {
                    selectedSports = ["All"]
                } else {
                    selectedSports = tempSelectedSports
                }
            } else {
                if selectedSports.contains("All") {
                    // atomic event
                    selectedSports = [name]
                } else {
                    selectedSports.insert(name)
                }
            }
        }
    }
    
    func verifyExistenceOfActivityIdComingFromDeepLink(for aid: String, user: User?) async throws -> (Activity, ActivityRole) {
        let document = try await Firestore.firestore()
            .collection("activities")
            .document(aid)
            .getDocument()
        
        guard document.exists else { throw URLError(.fileDoesNotExist) }
        
        let activityDTO = try document.data(as: ActivityDTO.self)
        let activity = activityDTO.toActivity()
        
        guard activity.finishedStatus == .ongoing && activity.date.end > Date.now else {
            throw URLError(.resourceUnavailable)
        }
        
        guard let user, let uid = user.id else {
            throw URLError(.badURL)
        }
        
        let currentUserID = uid.toUserID
        var role: ActivityRole
        if activity.organizerID == currentUserID {
            role = .hosting
        } else if activity.players.contains(currentUserID) {
            role = .going
        } else {
            role = .discover
        }
        
        return (activity, role)
    }
    
    private func searchFilterAndSort(
        option: SortOption,
        text: String,
        startDate: Date,
        endDate: Date,
        sports: Set<String>,
        activities: [Activity]
    ) -> [Activity] {
        let searchedActivities = search(for: text, activites: activities)
        // print("Number of activities left after search bar algorithm: \(searchedActivities.count)")
        let filteredActivities = filter(for: sports, from: startDate, to: endDate, activites: searchedActivities)
        // print("Number of activities left after filtering by sports and dates: \(filteredActivities.count)")
        return sort(par: option, activites: filteredActivities)
    }
    
    private func search(for texte: String, activites: [Activity]) -> [Activity] {
        guard !texte.isEmpty else { return activites }

        let normalized = texte.folding(options: .diacriticInsensitive, locale: .current).lowercased()

        return activites.filter { activite in
            let name = activite.location.parkName
            
            let normalizedName = name.folding(options: .diacriticInsensitive, locale: .current) .lowercased()
            
            let title = activite.title
            let normalizedTitle = title.folding(options: .diacriticInsensitive, locale: .current) .lowercased()

            return normalizedName.contains(normalized) || normalizedTitle.contains(normalized)
        }
    }
    
    private func filter(for sports: Set<String>, from startDate: Date, to endDate: Date, activites: [Activity]) -> [Activity] {
        var resultat = activites
        
        print("Filtered sports: \(sports)")
        if !sports.contains("All") {
            let selectedSports = Set(sports.compactMap(Sport.resolved(from:)))
            resultat = resultat.filter { activity in
                guard let sport = Sport.resolved(from: activity.sport) else { return false }
                return selectedSports.contains(sport)
            }
        }

        let calendar = Calendar.current
        let lowerRaw = min(startDate, endDate)
        let upperRaw = max(startDate, endDate)
        let lowerBound = calendar.startOfDay(for: lowerRaw)
        let upperBound = calendar.date(
            byAdding: DateComponents(day: 1, second: -1),
            to: calendar.startOfDay(for: upperRaw)
        ) ?? upperRaw
        
        resultat = resultat.filter { (lowerBound...upperBound).contains($0.date.start) }
        // print("Number of activities left after filtering by sports and dates: \(resultat.count)")

        return resultat
    }
    
    private func sort(par option: SortOption, activites: [Activity]) -> [Activity] {
        switch option {
        case .dateAscending: return activites.sorted { $0.date.start < $1.date.end }
        case .dateDescending: return activites.sorted { $0.date.start > $1.date.end }
        case .distanceAscending: return activites.sorted { calculateDistance(activite: $0) < calculateDistance(activite: $1) }
        case .distanceDescending: return activites.sorted { calculateDistance(activite: $0) > calculateDistance(activite: $1) }
        }
    }
    
    private func calculateDistance(activite: Activity) -> Double {
        guard let userLoc = locationManager.location?.coordinate else { return 0.0 }
        
        let infraCoords = CLLocationCoordinate2D(latitude: activite.location.latitude, longitude: activite.location.longitude)
        
        let dist = distanceBetweenCoordinates(
            position1: userLoc,
            position2: infraCoords
        )
        return dist
    }
    
    private static func configureInitialDates() -> (min: Date, max: Date, start: Date) {
        let now = Date.now
        let calendar = Calendar.current
        let currentHour = calendar.component(.hour, from: now)
        let baseDate: Date

        // push to tomorrow if it’s late night, not after midnight
        if currentHour >= 22 {
            let startOfToday = calendar.startOfDay(for: now)
            let startOfTomorrow = calendar.date(byAdding: .day, value: 1, to: startOfToday)!
            baseDate = calendar.date(bySettingHour: 6, minute: 0, second: 0, of: startOfTomorrow)!
        } else {
            baseDate = now
        }
        
        let dateMin = baseDate
        let dateMax = calendar.date(byAdding: .weekOfYear, value: 4, to: baseDate)!
        return (dateMin, dateMax, baseDate)
    }
}
