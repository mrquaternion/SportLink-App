//
//  CreateActivityInterestVM.swift
//  SportLink
//
//  Created by Codex on 2026-08-18.
//

import CoreLocation
import Foundation

@MainActor
final class CreateActivityInterestVM: ObservableObject {
    @Published var selectedSport: Sport = .soccer
    @Published var radiusChoiceIndex: Double = 1
    @Published var selectedCenter: CLLocationCoordinate2D?
    @Published private(set) var isCreating = false
    @Published var creationError: String?
    
    private let repository: any ActivityInterestRepository
    
    init(repository: any ActivityInterestRepository = FirestoreActivityInterestRepository.shared) {
        self.repository = repository
    }
    
    var radiusInKilometers: RadiusChoice {
        let index = min(
            max(Int(radiusChoiceIndex.rounded()), 0),
            RadiusChoice.allCases.count - 1
        )
        return RadiusChoice.allCases[index]
    }
    
    var radiusTag: RadiusChoice {
        radiusInKilometers
    }
    
    @discardableResult
    func createInterest() async -> String? {
        guard !isCreating, let selectedCenter else { return nil }
        
        isCreating = true
        creationError = nil
        defer { isCreating = false }
        
        do {
            let authenticatedUser = try AuthenticationManager.shared.getAuthenticatedUserResult()
            let destination = Self.destination(
                from: selectedCenter,
                distanceInKilometers: Double(radiusInKilometers.rawValue)
            )
            let dto = ActivityInterestDTO(
                sportOfInterest: selectedSport,
                participants: [authenticatedUser.uid],
                creator: authenticatedUser.uid,
                area: ActivityInterest.Area(
                    center: SIMD2(x: selectedCenter.longitude, y: selectedCenter.latitude),
                    destination: SIMD2(x: destination.longitude, y: destination.latitude),
                    radiusTag: radiusTag
                )
            )
            
            return try repository.create(dto)
        } catch {
            creationError = error.localizedDescription
            return nil
        }
    }
    
    func reset() {
        selectedSport = .soccer
        radiusChoiceIndex = 1
        selectedCenter = nil
        creationError = nil
    }
    
    private static func destination(
        from center: CLLocationCoordinate2D,
        distanceInKilometers: Double
    ) -> CLLocationCoordinate2D {
        let earthRadiusInKilometers = 6_371.0
        let angularDistance = distanceInKilometers / earthRadiusInKilometers
        let latitude = center.latitude * .pi / 180
        let longitude = center.longitude * .pi / 180
        
        let bearing = Double.pi / 6
        let destinationLatitude = asin(
            sin(latitude) * cos(angularDistance) +
            cos(latitude) * sin(angularDistance) * cos(bearing)
        )
        let destinationLongitude = longitude + atan2(
            sin(bearing) * sin(angularDistance) * cos(latitude),
            cos(angularDistance) - sin(latitude) * sin(destinationLatitude)
        )
        
        return CLLocationCoordinate2D(
            latitude: destinationLatitude * 180 / .pi,
            longitude: destinationLongitude * 180 / .pi
        )
    }
}
