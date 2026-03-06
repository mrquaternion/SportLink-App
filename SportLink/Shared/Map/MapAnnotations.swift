//
//  MapAnnotations.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-25.
//

import MapKit
import Foundation

class ParkAnnotation: NSObject, MKAnnotation {
    let park: Park
    var title: String?
    var coordinate: CLLocationCoordinate2D

    init(park: Park) {
        self.park = park
        self.title = park.name
        self.coordinate = polygonCenter(for: park.polygon)
    }
}

class InfrastructureAnnotation: NSObject, MKAnnotation {
    let infrastructure: Infrastructure
    let sports: [Sport]
    var coordinate: CLLocationCoordinate2D
    
    init(infrastructure: Infrastructure) {
        self.infrastructure = infrastructure
        self.sports = infrastructure.sports
        self.coordinate = infrastructure.coordinates
    }
}

enum MapType: CaseIterable, Hashable {
    case standard
    case hybrid
    case satellite
    
    var configuration: MKMapConfiguration {
        switch self {
        case .standard:
            return MKStandardMapConfiguration(elevationStyle: .realistic)
        case .hybrid:
            return MKHybridMapConfiguration()
        case .satellite:
            return MKImageryMapConfiguration()
        }
    }
    
    var readableName: String {
        switch self {
        case .standard: return "standard"
        case .hybrid: return "hybrid"
        case .satellite: return "satellite"
        }
    }

    var localizedTitle: String {
        switch self {
        case .standard: return "map_type_standard".localizedFirstCapitalized
        case .hybrid: return "map_type_hybrid".localizedFirstCapitalized
        case .satellite: return "map_type_satellite".localizedFirstCapitalized
        }
    }
}
