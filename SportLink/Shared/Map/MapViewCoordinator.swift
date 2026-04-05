//
//  MapViewCoordinator.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-25.
//

import MapKit

class MapViewCoordinator: NSObject, MKMapViewDelegate {
    var parent: MapViewRepresentable
    let threshold: CLLocationDegrees = 0.025

    init(_ parent: MapViewRepresentable) {
        self.parent = parent
    }
    
    /// Check if we have to hide the polygon a selected park because the region span is too large
    func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
        DispatchQueue.main.async {
            self.parent.cameraMapRegion = mapView.region
        }

        // if a park has been selected
        guard let park = parent.selectedPark else { return }

        let liveSpan = mapView.region.span.longitudeDelta
        if let parkRegion = computedBoundingRegion(park.polygon) {
            let parkSpan = parkRegion.span.longitudeDelta
            if liveSpan > parkSpan * 3 {
                DispatchQueue.main.async {
                    self.parent.selectedPark = nil
                    self.parent.selectedInfrastructure = nil
                }
            }
        }
    }

    /// Personalized view for each annotation type
    func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
        if annotation is MKUserLocation { return nil }
        
        let id: String
        switch annotation {
        case is InfrastructureAnnotation: id = "infrastructure"
        case is ParkAnnotation: id = "park"
        case is MKClusterAnnotation: id = "cluster"
        default: return nil
        }
        
        //return nil
        return mapView.dequeueReusableAnnotationView(withIdentifier: id, for: annotation)
    }

    /// Region and annotation update on annotation tap
    func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView) {
        print("\ndidSelect called with:", type(of: view.annotation)) // debug
        
        if let cluster = view.annotation as? MKClusterAnnotation {
            // extract coords of all the annotations within the cluster
            let coordinates = cluster.memberAnnotations.map { $0.coordinate }
            // calculate global region of all the cluster's members
            if var region = computedBoundingRegion(coordinates) {
                let verticalFactor = 1.5 // random factor to make sur parks are not blocked by the above UI (TimeBar or DiscoverModeSwitch)
                region.span.latitudeDelta = region.span.latitudeDelta * verticalFactor
                mapView.setRegion(region, animated: true)
            }
        }

        if let parkAnnotation = view.annotation as? ParkAnnotation {
            DispatchQueue.main.async {
                self.parent.selectedPark = parkAnnotation.park
                self.parent.selectedInfrastructure = nil
            }
            
            if let region = computedBoundingRegion(parkAnnotation.park.polygon) {
                mapView.setRegion(region, animated: true)
            }
            
            // remove annotation to see the infrastructure annotations
            mapView.removeAnnotation(parkAnnotation)
        }
        
        if let infrastructureAnnotation = view.annotation as? InfrastructureAnnotation {
            DispatchQueue.main.async {
                self.parent.selectedInfrastructure = infrastructureAnnotation.infrastructure
            }
            
            let lat = infrastructureAnnotation.coordinate.latitude - mapView.region.span.longitudeDelta * 0.1
            let lon = infrastructureAnnotation.coordinate.longitude
            let region = MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: lat, longitude: lon),
                span: mapView.region.span
            )
            
            mapView.setRegion(region, animated: true)
        }
    }
    
    // MARK: Debugging
    func mapView(_ mapView: MKMapView, didDeselect view: MKAnnotationView) {
        if
            let park = parent.selectedPark,
            view.annotation is InfrastructureAnnotation
        {
            print("The infrastructure annotation has been deselected")
            if let region = computedBoundingRegion(park.polygon) {
                mapView.setRegion(region, animated: true)
            }
        }
    }

    /// Polygon rendering (selected park)
    func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
        if let polygon = overlay as? MKPolygon {
            return configurePolygonRenderer(for: polygon)
        }
        return MKOverlayRenderer(overlay: overlay)
    }
}

extension MapViewCoordinator {
    private func configurePolygonRenderer(for polygon: MKPolygon) -> MKPolygonRenderer {
        let renderer = MKPolygonRenderer(polygon: polygon)
        renderer.fillColor = UIColor.red.withAlphaComponent(0.2)
        renderer.strokeColor = UIColor(named: "DefaultColourPrimary")
        renderer.lineWidth = 2
        return renderer
    }
}
