//
//  UserDefaults+LastPosition.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-06.
//

import Foundation
import CoreLocation

enum DistanceUnit: String {
    case kilometers
    case miles
}

extension UserDefaults {
    private enum Keys {
        static let latitude = "lastLatitude"
        static let longitude = "lastLongitude"
        static let distanceUnit = "distanceUnit"
    }
    
    var lastPosition: CLLocationCoordinate2D? {
        get {
            let lat = double(forKey: Keys.latitude)
            let lon = double(forKey: Keys.longitude)
            return (lat != 0 && lon != 0) ? CLLocationCoordinate2D(latitude: lat, longitude: lon) : nil
        }
        set {
            if let newValue = newValue {
                set(newValue.latitude, forKey: Keys.latitude)
                set(newValue.longitude, forKey: Keys.longitude)
            }
        }
    }
    
    var distanceUnit: DistanceUnit {
        get {
            guard let rawValue = string(forKey: Keys.distanceUnit),
                  let unit = DistanceUnit(rawValue: rawValue) else {
                return .kilometers
            }
            return unit
        }
        set {
            set(newValue.rawValue, forKey: Keys.distanceUnit)
        }
    }
}
