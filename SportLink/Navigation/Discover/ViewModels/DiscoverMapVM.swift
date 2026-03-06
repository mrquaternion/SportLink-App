//
//  DiscoverMapVM.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-14.
//

import Foundation
import Combine
import FirebaseFirestore
import SwiftUI

@MainActor
class DiscoverMapVM: ObservableObject {
    private let activityService: ActivityService
    private let locationService: LocationService
    private var cancellables = Set<AnyCancellable>()
    
    @Published var selectedStartDate: Date
    @Published var selectedEndDate: Date?
    @Published var selectedFilters: Set<String> = ["all"]
    
    @Published private(set) var activities: [Activity] = []
    @Published private(set) var infrastructureActivitiesByID: [String: [Activity]] = [:]
    @Published private(set) var parks: [Park]
    @Published private(set) var infrastructures: [Infrastructure]
    
    init(locationService: LocationService, activityService: ActivityService, selectedStartDate: Date = .now, selectedEndDate: Date? = nil) {
        self.locationService = locationService
        self.activityService = activityService
        self.selectedStartDate = selectedStartDate
        self.selectedEndDate = selectedEndDate
        
        self.parks = locationService.parks
        self.infrastructures = locationService.infrastructures
        
        locationService.$parks
            .receive(on: DispatchQueue.main)
            .assign(to: &$parks)
        
        locationService.$infrastructures
            .receive(on: DispatchQueue.main)
            .assign(to: &$infrastructures)
    }
    
    private static func createMidnightTimestamp() -> Timestamp {
        return Timestamp(date: Calendar.current.startOfDay(for: Date()))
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
    
    func fetchEventsForRangeAndSelectedSports() async {
        do {
            let activities = try await self.fetchAndDecodeData()
            self.activities = activities
            
            let countsByInfra = Dictionary(grouping: activities, by: \.infrastructureID).mapValues(\.count)
            
            var updatedInfras = locationService.infrastructures
            for i in updatedInfras.indices {
                updatedInfras[i].eventsCount = countsByInfra[updatedInfras[i].id] ?? 0
            }
            
            var updatedParks = locationService.parks
            let infraByID = Dictionary(uniqueKeysWithValues: updatedInfras.map { ($0.id, $0) })
            for i in updatedParks.indices {
                let total = updatedParks[i].infrastructuresIDs.reduce(0) { sum, infraID in
                    sum + (infraByID[infraID]?.eventsCount ?? 0)
                }
                updatedParks[i].totalEventsCount = total
            }
            
            locationService.infrastructures = updatedInfras
            locationService.parks = updatedParks
        } catch {
            print("Was not able to fetch/parse the incoming data: \(error)")
        }
    }
    
    private func fetchAndDecodeData() async throws -> [Activity] {
        var query: Query = Firestore.firestore()
            .collection("activities")
            .whereField("finishedStatus", isEqualTo: ActivityFinishedState.ongoing.rawValue)
        
        if let endDate = selectedEndDate {
            let startTS = Timestamp(date: selectedStartDate)
            let endExclusive = Calendar.current.date(
                byAdding: .day,
                value: 1,
                to: Calendar.current.startOfDay(for: endDate)
            )!
            query = query
                .whereField("date.start", isGreaterThanOrEqualTo: startTS)
                .whereField("date.end", isLessThan: endExclusive)
        } else {
            let bounds = dayBounds(for: selectedStartDate)
            query = query
                .whereField("date.start", isGreaterThanOrEqualTo: bounds.start)
                .whereField("date.start", isLessThan: bounds.endExclusive)
        }
        
        print("Fetched again with \(selectedStartDate.formatted()), \(selectedEndDate?.formatted() ?? "no end date")")
        
        let snapshot = try await query.getDocuments()
        let convertedActivities = try snapshot.documents.map { doc in
            let dto = try doc.data(as: ActivityDTO.self)
            var activity = dto.toActivity()
            activity.id = doc.documentID
            return activity
        }
        
        if selectedFilters.contains("all") {
            return convertedActivities
        } else {
            return convertedActivities.filter { selectedFilters.contains($0.sport) }
        }
    }
    
    private func dayBounds(for date: Date) -> (start: Timestamp, endExclusive: Timestamp) {
        let cal = Calendar.current
        let start = cal.startOfDay(for: date)
        let next = cal.date(byAdding: .day, value: 1, to: start)!
        return (Timestamp(date: start), Timestamp(date: next))
    }

    func fetchActivitiesByInfrastructureAndDate(id: String, startDate: Date, endDate: Date?) async {
        let convertedActivities = await activityService.fetchActivitiesByInfrastructure(infraId: id)
        
        let cal = Calendar.current
        let filteredActivities = convertedActivities
            .filter { activity in
                let d = activity.date.start
                
                guard let endDate else {
                    return cal.isDate(d, inSameDayAs: startDate)
                }
                
                let startDay = cal.startOfDay(for: startDate)
                let endDay = cal.startOfDay(for: endDate)
                
                let endExclusive = cal.date(byAdding: .day, value: 1, to: endDay)!
                
                return d >= startDay && d < endExclusive
            }
            .sorted { $0.date.start < $1.date.start }
       
        infrastructureActivitiesByID[id] = filteredActivities
    }

    func activitiesForInfrastructure(id: String) -> [Activity] {
        infrastructureActivitiesByID[id] ?? []
    }
}
