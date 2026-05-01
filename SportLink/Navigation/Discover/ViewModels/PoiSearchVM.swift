//
//  PoiSearchVM.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-29.
//

import Foundation
import MapKit

final class PoiSearchVM {
    func findPark(query: String, region: MKCoordinateRegion) -> MKLocalSearch {
        let searchRequest = MKLocalSearch.Request()
        
        searchRequest.naturalLanguageQuery = query
        searchRequest.region = region
        
        return MKLocalSearch(request: searchRequest)
    }
    
    func parkLocalAddress(for parkId: String) async -> String? {
        guard let parkId = Int(parkId) else { return nil }

        do {
            let park = try await SupabaseService.shared.getPark(parkId: parkId)

            guard let polygon = park.geom.value.asPolygonOrNull()?.coordinates[0] else { return nil }
            guard let region = computedBoundingRegion(polygon) else { return nil }

            let search = findPark(query: park.name, region: region)

            return await withCheckedContinuation { continuation in
                search.start { response, error in
                    guard let response = response, let item = response.mapItems.first else {
                        continuation.resume(returning: nil)
                        return
                    }

                    let address: String?
                    if #available(iOS 26.0, *) {
                        address = item.address?.fullAddress
                    } else {
                        address = item.placemark.title
                    }

                    let trimmed = address?.trimmingCharacters(in: .whitespacesAndNewlines)
                    continuation.resume(returning: trimmed?.isEmpty == false ? trimmed : nil)
                }
            }

        } catch {
            print("Was not able to fetch the park content.")
            return nil
        }
    }
    
    func openParkInMaps(for park: Park, completion: @escaping (MKMapItem?) -> Void)  {
        guard
            let query = park.name,
            let region = computedBoundingRegion(park.polygon)
        else {
            return
        }

        let search = findPark(query: query, region: region)
        
        search.start { response, error in
            guard let response = response, let item = response.mapItems.first else { return }
            completion(item)
        }
    }
    
    func openParkInMaps(for park: SupabasePark, completion: @escaping (MKMapItem?) -> Void)  {
        guard
            let polygon = park.geom.value.asPolygonOrNull(),
            let region = computedBoundingRegion(polygon.coordinates[0])
        else {
            return
        }

        let search = findPark(query: park.name, region: region)
        
        search.start { response, error in
            guard let response = response, let item = response.mapItems.first else { return }
            completion(item)
        }
    }
    
    func openRouteInMaps(destination: CLLocationCoordinate2D, sportName: String, completion: @escaping (MKMapItem?) -> Void) {
        let destinationPlacemark = MKPlacemark(coordinate: destination)
        let mapItem = MKMapItem(placemark: destinationPlacemark)
        mapItem.name = "\(sportName.capitalized) infrastructure"
        completion(mapItem)
    }
}
