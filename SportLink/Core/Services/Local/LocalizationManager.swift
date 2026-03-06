//
//  GestionnaireLocalisation.swift
//  SportLink
//
//  Créé par Mathias La Rochelle le 21 juin 2025.
//

import Foundation
import CoreLocation

class LocalizationManager: NSObject, CLLocationManagerDelegate, ObservableObject {
    // MARK: Singleton
    static let shared = LocalizationManager()

    // MARK: Objet qui donne accès aux services de localisation
    private let gestionnaire = CLLocationManager()
    
    // MARK: Objet de continuation pour la récupération asynchrone
    private var continuation: CheckedContinuation<CLLocation, Error>?
    
    // MARK: Position utilisateur disponible en tout temps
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
    
    // MARK: Récupération asynchrone de la position actuelle
    var currentLocation: CLLocation {
        get async throws {
            if self.continuation != nil {
                self.continuation?.resume(throwing: ErreurLocalisation.continuationRemplacee)
                self.continuation = nil
            }
            
            return try await withCheckedThrowingContinuation { continuation in
                self.continuation = continuation
                gestionnaire.requestLocation()
            }
        }
    }
    
    // MARK: Initialisation avec délégation
    override init() {
        super.init()
        gestionnaire.delegate = self
    }
    
    enum ErreurLocalisation: String, Error {
        case continuationRemplacee = "La continuation a été remplacée."
        case localisationIntrouvable = "Aucune localisation utilisateur trouvée."
    }
    
    func verifyAuthorization() {
        switch gestionnaire.authorizationStatus {
        case .notDetermined:
            gestionnaire.requestWhenInUseAuthorization()
        default:
            return
        }
    }
    
    // MARK: Méthodes déléguées
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let derniere = locations.last {
            Task { @MainActor in
                self.location = derniere
            }
            continuation?.resume(returning: derniere)
            continuation = nil
        } else {
            continuation?.resume(throwing: ErreurLocalisation.localisationIntrouvable)
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        continuation?.resume(throwing: error)
        continuation = nil
    }
}
