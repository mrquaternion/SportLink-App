//
//  SwiftUIView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-15.
//

import SwiftUI
import MapKit

class LocationService: ObservableObject {
    @Published var infrastructures: [Infrastructure] = []
    @Published var parks: [Park] = []
    
    func loadData() {
        do {
            // Parsing des deux fichiers JSON
            let collectionInfra = try JSONCustomEncoder.loadCollection(from: "terrain_sport_ext")
            let collectionParc = try JSONCustomEncoder.loadCollection(from: "espace_vert")
            
            let objetsInfra = collectionInfra.objects.filter {
                let type = $0.properties.infrastructureType
                return type == "Sportif" ||
                       type == "Récréatif" ||
                       type == "Loisirs et détente"
            }
            
            let parcIds = Set(objetsInfra.compactMap { $0.properties.infrastructureParkIndex })
            let objetsParc = collectionParc.objects.filter {
                guard let id = $0.properties.parkIndex else { return false }
                return parcIds.contains(id)
            }
            
            // Construction des objets Infrastructure
            let infrastructures: [Infrastructure] = objetsInfra.compactMap { objet in
                guard
                    let id = objet.properties.infrastructureID,
                    let indexParc = objet.properties.infrastructureParkIndex,
                    let sport = sports(matching: objet.properties.infrastructureName!),
                    !sport.isEmpty // Retirer tous les infrastructres dont la liste de Sport est vide (en d'autres mots, c'est le nomInfra ne contient pas un sport parmi `enum` Sport)
                else { return nil }
                
                guard let point = objet.geometry.point,
                      point.count >= 2 else { return nil }
                let coordonnees = CLLocationCoordinate2D(
                    latitude: point[1],
                    longitude: point[0]
                )
         
                return Infrastructure(id: id, parkIndex: indexParc, coordinates: coordonnees, sports: sport)
            }
            
            // Construction des objets Parc
            let parcs: [Park] = objetsParc.compactMap { parc -> Park? in
                let index = parc.properties.parkIndex!
                let nom = [
                    parc.properties.parkType,
                    parc.properties.link,
                    parc.properties.parkName
                ]
                .compactMap { $0 }
                .joined(separator: " ")
                
                let limites: [CLLocationCoordinate2D] = {
                    if let firstRing = parc.geometry.polygon?.first as? [[Double]] {
                        return firstRing.compactMap { point in
                            guard point.count >= 2 else { return nil }
                            return CLLocationCoordinate2D(latitude: point[1], longitude: point[0])
                        }
                    }
                    return []
                }()
                
                let idsInfra = infrastructures // On veut l'ID des infrastructures qui font parti du parc traite
                    .filter { $0.parkIndex == parc.properties.parkIndex }
                    .filter { withinLimits(for: $0.coordinates, in: limites) }
                    .compactMap { $0.id }
                guard !idsInfra.isEmpty else { return nil }

                return Park(index: index, name: nom, polygon: limites, infrastructuresIDs: idsInfra)
            }
            
            self.infrastructures = infrastructures
            self.parks = parcs
        } catch {
            print("Erreur : \(error.localizedDescription)", error)
        }
    }
    
    private func sports(matching: String) -> [Sport]? {
        return Sport.allCases.filter { sport in
            matching.localizedCaseInsensitiveContains(sport.jsonDecodingName)
        }
    }
}

extension LocationService {
    func sports(for parc: Park) -> Set<Sport> {
        return Set(
            infrastructures
                .filter { $0.parkIndex == parc.index }
                .flatMap { $0.sports }
        )
    }
    
    func infrastructure(for infraId: String) -> Infrastructure? {
        guard let infra = infrastructures.first(where: { $0.id == infraId })
        else { return nil }
        return infra
    }
    
    func park(for infraId: String) -> Park? {
        guard let infra = infrastructure(for: infraId) else { return nil }
        return parks.first { $0.index == infra.parkIndex }
    }
}
