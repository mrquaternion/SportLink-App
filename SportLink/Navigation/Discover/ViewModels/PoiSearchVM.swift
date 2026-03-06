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
    
    func parkLocalAddress(for park: Park) async -> String? {
        guard
            let query = park.name,
            let region = computedBoundingRegion(park.polygon)
        else {
            return nil
        }
        
        let search = findPark(query: query, region: region)
        
        return await withCheckedContinuation { continuation in
            search.start { response, error in
                guard let response = response, let item = response.mapItems.first else { return }
                
                let address: String?
                if #available(iOS 26.0, *) {
                    address = item.address?.fullAddress
                } else {
                    address = item.placemark.title
                }
                
                continuation.resume(returning: address)
            }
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
    
    func openRouteInMaps(destination: CLLocationCoordinate2D, sportName: String, completion: @escaping (MKMapItem?) -> Void) {
        let destinationPlacemark = MKPlacemark(coordinate: destination)
        let mapItem = MKMapItem(placemark: destinationPlacemark)
        mapItem.name = "\(sportName.capitalized) infrastructure"
        completion(mapItem)
    }
}
