//
//  LocalizationManager.swift
//  SportLink
//
//  Créé par Mathias La Rochelle le 21 juin 2025.
//

import Foundation
import CoreLocation

class LocalizationManager: NSObject, CLLocationManagerDelegate, ObservableObject {
    static let shared = LocalizationManager()
    private let manager = CLLocationManager()
    private var authorizationContinuation: CheckedContinuation<Void, Error>?
    private var locationContinuation: CheckedContinuation<CLLocation, Error>?
    
    @Published var location: CLLocation? = {
        if let coord = UserDefaults.standard.lastPosition {
            return CLLocation(latitude: coord.latitude, longitude: coord.longitude)
        }
        return nil
    }() {
        didSet {
            guard let coord = location?.coordinate else { return }
            UserDefaults.standard.lastPosition = coord
        }
    }
    
    var currentLocation: CLLocation {
        get async throws {
            if self.locationContinuation != nil {
                self.locationContinuation?.resume(throwing: LocalizationError.replacedContinuation)
                self.locationContinuation = nil
            }
            
            return try await withCheckedThrowingContinuation { continuation in
                self.locationContinuation = continuation
                manager.requestLocation()
            }
        }
    }
    
    override init() {
        super.init()
        manager.delegate = self
    }
    
    func verifyAuthorization() async throws {
        switch manager.authorizationStatus {
        case .notDetermined:
            try await withCheckedThrowingContinuation { continuation in
                self.authorizationContinuation = continuation
                manager.requestWhenInUseAuthorization()
            }
        case .denied, .restricted:
            throw LocalizationError.permissionDenied
        default:
            return
        }
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            authorizationContinuation?.resume()
            authorizationContinuation = nil
        case .denied, .restricted:
            authorizationContinuation?.resume(throwing: LocalizationError.permissionDenied)
            authorizationContinuation = nil
        default:
            break
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let derniere = locations.last {
            Task { @MainActor in
                self.location = derniere
            }
            locationContinuation?.resume(returning: derniere)
            locationContinuation = nil
        } else {
            locationContinuation?.resume(throwing: LocalizationError.noLocationFound)
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        locationContinuation?.resume(throwing: error)
        locationContinuation = nil
    }
    
    enum LocalizationError: String, Error {
        case replacedContinuation = "Continuation has been replaced."
        case noLocationFound = "No user location found."
        case permissionDenied = "Localization permission has been diened."
    }
}
