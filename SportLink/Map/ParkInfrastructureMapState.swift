//
//  ParkInfrastructureMapState.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-03-29.
//

import Foundation
import CoreLocation
import SwiftUI
import MapboxMaps

@MainActor
final class ParkInfrastructureMapState: ObservableObject {
    private static let defaultOffset: CGFloat = 0.05
    private static let maxParkVisible = 20

    private let selectedParkDeselectThreshold = 0.5
    private let minimumParkSpanThreshold = 0.00001

    private var hasCompletedInitialMapLoad = false
    private var isPerformingInitialMapLoad = false
    private var lastIdleCameraState: CameraState?

    @Published var viewport: Viewport = .followPuck(zoom: 13, bearing: .constant(0))
    @Published var parks: [SupabasePark] = []
    @Published var infrastructures: [SupabaseInfrastructure] = []
    @Published var selectedInfrastructure: SupabaseInfrastructure?
    @Published var isLoadingParks = false
    @Published var parkCameraRequestId: Int = 0
    @Published var cameraBoundsOnLoading: CoordinateBounds?
    @Published var selectedParkId: Int32?
    @Published var selectedParkPolygonPoints: [[[Point]]] = []

    func injectSelection(park: SupabasePark, infrastructure: SupabaseInfrastructure) {
        if let existingIndex = parks.firstIndex(where: { $0.id == park.id }) {
            parks[existingIndex] = park
        } else {
            parks.insert(park, at: 0)
        }

        selectedParkId = park.id
        selectedInfrastructure = infrastructure
        infrastructures = [infrastructure]
        selectedParkPolygonPoints = park.geom.value.asPolygonCoordinates()
        cameraBoundsOnLoading = park.geom.value.asPolygonOrNull().flatMap {
            computedCoordinateBounds($0.coordinates[0])
        }

        centerCameraOnInfrastructurePin(infrastructure.center.value.coordinates)
    }

    func clearSelectedParkDetails(clearSelectedInfrastructure: Bool = false) {
        if clearSelectedInfrastructure {
            selectedInfrastructure = nil
        }

        selectedParkPolygonPoints = []
        infrastructures = []
        cameraBoundsOnLoading = nil
        parkCameraRequestId = 0
    }

    func clearSelectedPark() {
        selectedParkId = nil
        selectedInfrastructure = nil
        clearSelectedParkDetails()
    }

    func markParkCameraRequestHandled(_ id: Int) {
        if parkCameraRequestId == id {
            parkCameraRequestId = 0
        }
    }

    func restoreSelectedParkCameraIfNeeded() {
        guard selectedParkId != nil, cameraBoundsOnLoading != nil else { return }
        parkCameraRequestId += 1
    }

    func centerCameraOnInfrastructurePin(_ coordinates: LocationCoordinate2D) {
        let yOffset = -0.00025
        let coordinates = LocationCoordinate2D(
            latitude: coordinates.latitude + yOffset,
            longitude: coordinates.longitude
        )

        viewport = .camera(
            center: coordinates,
            zoom: 17,
            bearing: 0,
            pitch: 0
        )
    }

    func fetchParksOnFirstMapLoadIfNeeded(
        currentLocation: CLLocation,
        parkMatches: (SupabasePark) -> Bool
    ) async {
        guard parks.isEmpty, !hasCompletedInitialMapLoad, !isPerformingInitialMapLoad else { return }

        isPerformingInitialMapLoad = true
        defer { isPerformingInitialMapLoad = false }

        viewport = .idle

        let bounds = CoordinateBounds(
            southwest: CLLocationCoordinate2D(
                latitude: currentLocation.coordinate.latitude - Self.defaultOffset,
                longitude: currentLocation.coordinate.longitude - Self.defaultOffset
            ),
            northeast: CLLocationCoordinate2D(
                latitude: currentLocation.coordinate.latitude + Self.defaultOffset,
                longitude: currentLocation.coordinate.longitude + Self.defaultOffset
            )
        )

        let result = await fetchParks(
            minX: bounds.west,
            minY: bounds.south,
            maxX: bounds.east,
            maxY: bounds.north,
            parkMatches: parkMatches
        )

        guard let fetchedParks = result else { return }

        hasCompletedInitialMapLoad = true
        parks = fetchedParks

        if !fetchedParks.isEmpty {
            cameraBoundsOnLoading = bounds
            parkCameraRequestId += 1
        }
    }

    func prepareSelectedParkIfNeeded(
        infrastructureMatches: (SupabaseInfrastructure) -> Bool
    ) async -> Bool {
        guard let selectedParkId,
              parks.contains(where: { $0.id == selectedParkId })
        else {
            return false
        }

        await fetchInfrastructures(
            for: selectedParkId,
            infrastructureMatches: infrastructureMatches
        )
        return true
    }

    func fetchParksOnSearch(
        bounds: CoordinateBounds?,
        parkMatches: (SupabasePark) -> Bool
    ) async {
        guard let bounds else { return }

        let result = await fetchParks(
            minX: bounds.west,
            minY: bounds.south,
            maxX: bounds.east,
            maxY: bounds.north,
            parkMatches: parkMatches
        )

        if let fetchedParks = result, !fetchedParks.isEmpty {
            parks = fetchedParks
        }
    }

    func fetchInfrastructures(
        for parkId: Int32,
        infrastructureMatches: (SupabaseInfrastructure) -> Bool
    ) async {
        // Clear before the network call so any onMapIdle that fires during the async
        // window doesn't see stale initial bounds (e.g. from first-load) and wrongly
        // deselect the park we're in the middle of loading.
        cameraBoundsOnLoading = nil
        parkCameraRequestId = 0
        
        do {
            let result = try await SupabaseService.shared.getInfrastructures(parkId: parkId)
            infrastructures = result.filter(infrastructureMatches)

            guard let parkObj = parks.first(where: { $0.id == parkId }) else {
                selectedParkPolygonPoints = []
                cameraBoundsOnLoading = nil
                return
            }

            selectedParkPolygonPoints = parkObj.geom.value.asPolygonCoordinates()
            cameraBoundsOnLoading = parkObj.geom.value.asPolygonOrNull().flatMap {
                computedCoordinateBounds($0.coordinates[0])
            }

            if cameraBoundsOnLoading != nil {
                parkCameraRequestId += 1
            }

            if selectedInfrastructure?.id != nil &&
                !infrastructures.contains(where: { $0.id == selectedInfrastructure?.id }) {
                selectedInfrastructure = nil
            }
        } catch {
            print("Unable to fetch infrastructures relative to selected park: \(error)")
        }
    }

    func cacheIdleCameraState(_ cameraState: CameraState) {
        guard viewport.isIdle else { return }
        lastIdleCameraState = cameraState
    }

    func freezeIdleViewport(cameraState: CameraState? = nil) {
        guard viewport.isIdle else { return }

        let cameraState = cameraState ?? lastIdleCameraState
        guard let cameraState else { return }

        viewport = .camera(
            center: cameraState.center,
            zoom: cameraState.zoom,
            bearing: cameraState.bearing,
            pitch: cameraState.pitch
        )
    }

    func checkIfSelectedParkCanBeDeselected(currentBounds: CoordinateBounds?) -> Bool {
        guard selectedParkId != nil,
              let initialBounds = cameraBoundsOnLoading,
              hasCameraMovedAway(current: currentBounds, initial: initialBounds)
        else {
            return false
        }

        clearSelectedPark()
        return true
    }

    private func fetchParks(
        minX: Double,
        minY: Double,
        maxX: Double,
        maxY: Double,
        parkMatches: (SupabasePark) -> Bool
    ) async -> [SupabasePark]? {
        isLoadingParks = true
        defer { isLoadingParks = false }

        do {
            let boxCenter = CLLocationCoordinate2D(
                latitude: (minY + maxY) / 2,
                longitude: (minX + maxX) / 2
            )

            let result = try await SupabaseService
                .shared
                .getParks(
                    minX: minX,
                    minY: minY,
                    maxX: maxX,
                    maxY: maxY
                )
                .filter(parkMatches)
                .sorted {
                    haversine($0.center.value.coordinates, boxCenter) <
                    haversine($1.center.value.coordinates, boxCenter)
                }
                .prefix(Self.maxParkVisible)

            return Array(result)
        } catch {
            print("Unable to fetch parks relative to current camera's bounds: \(error)")
            return nil
        }
    }

    private func hasCameraMovedAway(current: CoordinateBounds?, initial: CoordinateBounds) -> Bool {
        guard let current else { return false }

        let latDiff = abs(current.center.latitude - initial.center.latitude)
        let lonDiff = abs(current.center.longitude - initial.center.longitude)
        let latSpanThreshold = max(initial.latitudeSpan, minimumParkSpanThreshold)
        let lonSpanThreshold = max(initial.longitudeSpan, minimumParkSpanThreshold)

        let movedAway = latDiff > latSpanThreshold * selectedParkDeselectThreshold ||
            lonDiff > lonSpanThreshold * selectedParkDeselectThreshold

        print("-------")
        print("Diffs: \(latDiff.description);\(lonDiff.description)")
        print("Span threshs: \(latSpanThreshold);\(lonSpanThreshold)")
        print("Moved away: \(movedAway)")

        return movedAway
    }
}
