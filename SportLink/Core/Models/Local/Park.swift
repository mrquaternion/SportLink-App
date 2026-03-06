//
//  Park.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-15.
//

import Foundation
import MapKit

struct Park: Identifiable {
    var id = UUID().uuidString
    
    let index: String
    let name: String?
    let polygon: [CLLocationCoordinate2D]
    let infrastructuresIDs : [String]
    var totalEventsCount: Int = 0
}
