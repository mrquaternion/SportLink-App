//
//  SupabaseMapVM.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-03-28.
//

import MapboxMaps
import UIKit
import SwiftUI
import Combine
import FirebaseCore
import FirebaseFirestore

struct MapSettings {
    var mapStyle: MapboxMapStyle = .standard
    var ornamentOptions: OrnamentOptions = .init(
        scaleBar: ScaleBarViewOptions(visibility: .hidden),
        compass: CompassViewOptions(visibility: .hidden),
        logo: LogoViewOptions(position: .bottomLeading, margins: CGPoint(x: 5, y: 9)),
        attributionButton: AttributionButtonOptions(position: .bottomTrailing, margins: CGPoint(x: 5, y: 9), tintColor: UIColor(white: 0.6, alpha: 1))
    )
}

@MainActor
class SupabaseMapVM: ObservableObject {
    private let activityService: ActivityService
    private let mapState: ParkInfrastructureMapState
    private var cancellables = Set<AnyCancellable>()
    
    @Published var settings = MapSettings()
    
    @Published var selectedStartDate: Date
    @Published var selectedEndDate: Date?
    @Published var selectedSports: Set<String> = ["all"]
    
    @Published var infrastructureEventCounts: [Int32: Int] = [:]
    @Published var parkEventCounts: [Int32: Int] = [:]
    
    @Published private(set) var activities: [Activity] = []
    @Published private(set) var infrastructureActivitiesByID: [String: [Activity]] = [:]
    
    init(activityService: ActivityService, selectedStartDate: Date = .now, selectedEndDate: Date? = nil) {
        self.activityService = activityService
        self.mapState = ParkInfrastructureMapState()
        self.selectedStartDate = selectedStartDate
        self.selectedEndDate = selectedEndDate
        bindMapState()
    }

    var viewport: Viewport {
        get { mapState.viewport }
        set { mapState.viewport = newValue }
    }

    var parks: [SupabasePark] {
        get { mapState.parks }
        set { mapState.parks = newValue }
    }

    var infrastructures: [SupabaseInfrastructure] {
        get { mapState.infrastructures }
        set { mapState.infrastructures = newValue }
    }

    var selectedInfrastructure: SupabaseInfrastructure? {
        get { mapState.selectedInfrastructure }
        set { mapState.selectedInfrastructure = newValue }
    }

    var isLoadingParks: Bool {
        get { mapState.isLoadingParks }
        set { mapState.isLoadingParks = newValue }
    }

    var parkCameraRequestId: Int {
        get { mapState.parkCameraRequestId }
        set { mapState.parkCameraRequestId = newValue }
    }

    var cameraBoundsOnLoading: CoordinateBounds? {
        get { mapState.cameraBoundsOnLoading }
        set { mapState.cameraBoundsOnLoading = newValue }
    }

    var selectedParkId: Int32? {
        get { mapState.selectedParkId }
        set { mapState.selectedParkId = newValue }
    }

    var selectedParkPolygonPoints: [[[Point]]] {
        get { mapState.selectedParkPolygonPoints }
        set { mapState.selectedParkPolygonPoints = newValue }
    }

    private func bindMapState() {
        mapState.objectWillChange
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)
    }
}

extension SupabaseMapVM {
    private var resolvedSelectedSports: Set<Sport> {
        Set(selectedSports.compactMap(Sport.resolved(from:)))
    }

    private var selectedSportQueryNames: Set<String> {
        Sport.backendQueryNames(from: selectedSports)
    }

    func fetchParksOnSearch(bounds: CoordinateBounds?) async {
        await mapState.fetchParksOnSearch(bounds: bounds, selectedSports: selectedSportQueryNames, parkMatches: parkMatchesSelectedSports)
    }

    func fetchParksOnFirstMapLoadIfNeeded(currentLocation: CLLocation) async {
        await mapState.fetchParksOnFirstMapLoadIfNeeded(
            currentLocation: currentLocation,
            selectedSports: selectedSportQueryNames,
            parkMatches: parkMatchesSelectedSports
        )
    }

    func fetchInfrastructures(for parkId: Int32) async {
        await mapState.fetchInfrastructures(
            for: parkId,
            infrastructureMatches: infrastructureMatchesSelectedSports
        )
    }

    func parkMatchesSelectedSports(_ park: SupabasePark) -> Bool {
        guard !selectedSports.contains("all") else { return true }
        let selectedSports = resolvedSelectedSports
        guard !selectedSports.isEmpty else { return false }

        return park.sports.contains { sportName in
            guard let sport = Sport.resolved(from: sportName) else { return false }
            return selectedSports.contains(sport)
        }
    }

    func infrastructureMatchesSelectedSports(_ infrastructure: SupabaseInfrastructure) -> Bool {
        guard !selectedSports.contains("all") else { return true }
        guard let infrastructureSport = Sport.resolved(from: infrastructure.sport) else { return false }

        return resolvedSelectedSports.contains(infrastructureSport)
    }

    func clearSelectedParkDetails() {
        mapState.clearSelectedParkDetails()
    }

    func clearSelectedPark() {
        mapState.clearSelectedPark()
    }

    func checkIfSelectedParkCanBeDeselected(currentBounds: CoordinateBounds?) -> Bool {
        mapState.checkIfSelectedParkCanBeDeselected(currentBounds: currentBounds)
    }

    func markParkCameraRequestHandled(_ id: Int) {
        mapState.markParkCameraRequestHandled(id)
    }

    func restoreSelectedParkCameraIfNeeded() {
        mapState.restoreSelectedParkCameraIfNeeded()
    }
    
    func cacheIdleCameraState(_ cameraState: CameraState) {
        mapState.cacheIdleCameraState(cameraState)
    }

    func freezeIdleViewport(cameraState: CameraState? = nil) {
        mapState.freezeIdleViewport(cameraState: cameraState)
    }
    
    func centerCameraOnInfrastructurePin(_ coordinates: LocationCoordinate2D) {
        mapState.centerCameraOnInfrastructurePin(coordinates)
    }
    
    func fetchEventsForRangeAndSelectedSports() async {
        do {
            let activities = try await self.fetchAndDecodeData()
            self.activities = activities
            
            // organize counts by infrastructure id
            let countsByInfra = Dictionary(grouping: activities, by: \.location.infrastructureId).mapValues(\.count)
            
            // get all the infrastructures where their parent park has been fetched locally
            var allShowingParkInfrastructures = [SupabaseInfrastructure]()
            for park in parks {
                let infras = try await SupabaseService.shared.getInfrastructures(parkId: park.id)
                allShowingParkInfrastructures.append(contentsOf: infras)
            }
            
            for infra in allShowingParkInfrastructures {
                infrastructureEventCounts[infra.id] = countsByInfra[String(infra.id)] ?? 0
            }
            
            // for each park retrieve all the counts from his children (infrastructures)
            for park in parks {
                let parkCorrespondingChildIds = allShowingParkInfrastructures
                    .filter { $0.park_id == park.id }
                    .map { $0.id }
                
                let total = parkCorrespondingChildIds.reduce(0) { sum, infraID in
                    sum + (infrastructureEventCounts[infraID] ?? 0)
                }
                
                parkEventCounts[park.id] = total
            }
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
        
        if selectedSports.contains("all") {
            return convertedActivities
        } else {
            let selectedSports = resolvedSelectedSports
            return convertedActivities.filter { activity in
                guard let sport = Sport.resolved(from: activity.sport) else { return false }
                return selectedSports.contains(sport)
            }
        }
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

    func activitiesForInfrastructure(id: String) -> [Activity] {
        infrastructureActivitiesByID[id] ?? []
    }
    
    private func dayBounds(for date: Date) -> (start: Timestamp, endExclusive: Timestamp) {
        let cal = Calendar.current
        let start = cal.startOfDay(for: date)
        let next = cal.date(byAdding: .day, value: 1, to: start)!
        return (Timestamp(date: start), Timestamp(date: next))
    }
}
