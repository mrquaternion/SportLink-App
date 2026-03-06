//
//  Infrastructure.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-14.
//

import Foundation
import MapKit

struct Infrastructure: Identifiable {
    let id: String
    
    let parkIndex: String
    let coordinates: CLLocationCoordinate2D
    let sports: [Sport]
    var eventsCount: Int = 0
}

enum InfrastructureImageAsset: Identifiable, Equatable {
    case remote(id: String, image: UIImage)
    case placeholder(sport: Sport?)
    
    var id: String {
        switch self {
        case .remote(let id, _):
            return id
        case .placeholder(_):
            return "placeholder"
        }
    }
    
    var image: UIImage {
        switch self {
        case .remote(_, let image):
            return image
        case .placeholder(let sport):
            if let sport {
                return UIImage(imageLiteralResourceName: sport.placeholderAsset)
            } else {
                return UIImage(named: "genericPlaceholder") ?? UIImage()
            }
        }
    }

    static func == (lhs: InfrastructureImageAsset, rhs: InfrastructureImageAsset) -> Bool {
        switch (lhs, rhs) {
        case let (.remote(id1, _), .remote(id2, _)):
            return id1 == id2
        case let (.placeholder(s1), .placeholder(s2)):
            return s1 == s2
        default:
            return false
        }
    }
}
