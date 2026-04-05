//
//  MapViewRepresentable.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-22.
//

import SwiftUI
import MapKit

struct MapViewRepresentable: UIViewRepresentable {
    let parks: [Park]
    let infrastructures: [Infrastructure]
    var userLocation: CLLocation?
    @Binding var cameraMapRegion: MKCoordinateRegion?
    
    @Binding var initialCentering: Bool
    @Binding var requestRecentering: Bool
    @Binding var selectedPark: Park?
    @Binding var selectedInfrastructure: Infrastructure?
    @Binding var selectedMapType: MapType
    @Binding var selectedFilters: Set<String>

    func makeCoordinator() -> MapViewCoordinator {
        MapViewCoordinator(self)
    }

    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView()
        mapView.delegate = context.coordinator
        mapView.showsUserLocation = true
        mapView.showsCompass = false
        
        mapView.preferredConfiguration = selectedMapType.configuration
        mapView.pointOfInterestFilter = .excludingAll

        mapView.register(BadgeMarkerAnnotationView.self, forAnnotationViewWithReuseIdentifier: "infrastructure")
        mapView.register(BadgeMarkerAnnotationView.self, forAnnotationViewWithReuseIdentifier: "park")
        mapView.register(BadgeMarkerAnnotationView.self, forAnnotationViewWithReuseIdentifier: "cluster")

        return mapView
    }

    func updateUIView(_ uiView: MKMapView, context: Context) {
        // really important step, else the coordinator will see an old version of the bindings
        context.coordinator.parent = self
        
        // debug
        print("\nupdateUIView called")
        print(" - selected park:", selectedPark?.name ?? "nil")
        print(" - selected infrastructure:", selectedInfrastructure?.id ?? "nil")
        
        context.coordinator.handleCenteringIfNeeded(uiView)
        
        // filter infrastructures according to the selected filters
        let filteredInfrastructures = context.coordinator.filterInfrastructures()
        // filter parks to keep only the one with at least one filtered infrastructure
        let filteredParks = context.coordinator.filterParks(for: filteredInfrastructures)

        // management of the selected park's polygon
        context.coordinator.updateViewBasedOnParkSelectionState(
            uiView,
            fParks: filteredParks,
            fInfras: filteredInfrastructures
        )
        
        // remove manually the infrastructure annotation after sheet dismissal
        context.coordinator.removeInfrastructureAndRecenterOnPark(uiView)
        
        // change map type
        uiView.preferredConfiguration = selectedMapType.configuration
        uiView.pointOfInterestFilter = .excludingAll
    }
}

// MARK: Part 1
extension MapViewCoordinator {
    func handleCenteringIfNeeded(_ mapView: MKMapView) {
        if parent.initialCentering, let savedRegion = parent.cameraMapRegion {
            mapView.setRegion(savedRegion, animated: false)

            Task { @MainActor in
                parent.initialCentering = false
                parent.requestRecentering = false
            }
            return
        }

        guard (parent.initialCentering || parent.requestRecentering),
              let loc = parent.userLocation else { return }
        
        let region = MKCoordinateRegion(
            center: loc.coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
        )
        
        mapView.setRegion(region, animated: true)

        // necessary to defer the bindings update after view update
        Task { @MainActor in
            parent.initialCentering = false
            parent.requestRecentering = false
        }
    }
    
    func filterInfrastructures() -> [Infrastructure] {
        if parent.selectedFilters.contains("all") {
            return parent.infrastructures
        }
        
        let selected = Set(parent.selectedFilters)
        
        return parent.infrastructures.filter { infra in
            infra.sports.contains {
                selected.contains($0.displayName)
            }
        }
    }
    
    func filterParks(for fInfras: [Infrastructure]) -> [Park] {
        return parent.parks.filter { park in
            let infraIDs = Set(park.infrastructuresIDs)
            let filteredInfraIDs = Set(fInfras.map { $0.id })
            return !infraIDs.intersection(filteredInfraIDs).isEmpty
        }
    }
    
    func resolveParkSelection(afterFiltering fInfras: [Infrastructure]) -> Park? {
        guard let park = parent.selectedPark else { return nil }
        
        let parkInfraIDs = Set(park.infrastructuresIDs)
        let filteredInfraIDs = Set(fInfras.map { $0.id })
        
        return parkInfraIDs.intersection(filteredInfraIDs).isEmpty ? nil : park
    }
}

// MARK: Part 2
extension MapViewCoordinator {
    func updateViewBasedOnParkSelectionState(_ mapView: MKMapView, fParks: [Park], fInfras: [Infrastructure]) {
        guard let park = parent.selectedPark else {
            cleanViewWithNoSelectedPark(mapView, for: fParks)
            return
        }
        updateViewWithSelectedPark(mapView, for: park, fParks: fParks, fInfras: fInfras)
    }
    
    private func updateViewWithSelectedPark(_ mapView: MKMapView, for park: Park, fParks: [Park], fInfras: [Infrastructure]) {
        mapView.removeOverlays(mapView.overlays)
        // when an infrastructure is selected, then a park is also, but we don't want to redraw
        // all the annotations if we selected an infrastructure
        if parent.selectedInfrastructure == nil {
            let allInfraIDsMap = Dictionary(uniqueKeysWithValues: parent.infrastructures.map { ($0.id, $0) })
            let infraObjsOfPark = park.infrastructuresIDs.compactMap { allInfraIDsMap[$0] }
            let sportsOfPark = Set(infraObjsOfPark.flatMap { $0.sports.map { $0.displayName } })
            let filters = parent.selectedFilters.contains("all") ? Set(Sport.allCases.map { $0.displayName }) : parent.selectedFilters
            
            if sportsOfPark.intersection(filters).isEmpty {
                if let region = findNearestParks(for: park, filteredParks: fParks) {
                    mapView.setRegion(region, animated: true)
                    print("De-zoom after no infrastructure found within the park (after filtering)")
                }
            } else {
                // remove any infrastructure annotations currently on the map from previous selections
                let existingInfras = mapView.annotations.filter { $0 is InfrastructureAnnotation }
                mapView.removeAnnotations(existingInfras)

                // remove the Park pin for THIS specific park so it doesn't sit underneath the infrastructure pins.
                if let thisParkPin = mapView.annotations.first(where: { ($0 as? ParkAnnotation)?.park.id == park.id }) {
                    mapView.removeAnnotation(thisParkPin)
                }
            }
            
            // infrastructures
            let infrasParkSelected = fInfras.filter { park.infrastructuresIDs.contains($0.id) }
            let infrasAnnotations = infrasParkSelected.map { InfrastructureAnnotation(infrastructure: $0) }
            mapView.addAnnotations(infrasAnnotations)
        }
        
        // adding annotations except the selected one
        let parkAnnotations = fParks
            .filter { $0.id != parent.selectedPark?.id }
            .map { ParkAnnotation(park: $0) }
        
        // polygon
        let polygon = MKPolygon(coordinates: park.polygon, count: park.polygon.count)
        
        mapView.addAnnotations(parkAnnotations)
        mapView.addOverlay(polygon)
    }
    
    private func cleanViewWithNoSelectedPark(_ mapView: MKMapView, for fParks: [Park]) {
        mapView.removeAnnotations(mapView.annotations)
        mapView.removeOverlays(mapView.overlays)

        // parks
        let parkAnnotations = fParks.map { ParkAnnotation(park: $0) }
        mapView.addAnnotations(parkAnnotations)
    }
    
    func removeInfrastructureAndRecenterOnPark(_ mapView: MKMapView) {
        if parent.selectedInfrastructure == nil {
            if let infraAnnotation = mapView.selectedAnnotations
                .compactMap({ $0 as? InfrastructureAnnotation })
                .first { mapView.deselectAnnotation(infraAnnotation, animated: true) }
        }
    }
}
