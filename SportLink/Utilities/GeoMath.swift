//
//  GeoMath.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-21.
//

import Foundation
import MapKit
import MapboxMaps

private let METERS_PER_DEGREE: Double = 111_320
private let EQUATORIAL_RADIUS = 6_378_137
private let POLAR_RADIUS = 6_356_752

func haversine(_ x1: CLLocationCoordinate2D, _ x2: CLLocationCoordinate2D) -> Double {
    let toRad = Double.pi / 180
    
    let phi1 = x1.latitude  * toRad
    let phi2 = x2.latitude  * toRad
    let deltaLambda = (x2.longitude - x1.longitude) * toRad
    let deltaPhi = phi2 - phi1
    
    let havTheta = (1 - cos(deltaPhi) + cos(phi1) * cos(phi2) * (1 - cos(deltaLambda))) / 2
    
    let theta = acos(1 - 2 * havTheta)
    
    // not the mathematically correct way of doing it
    let r = Double(EQUATORIAL_RADIUS + POLAR_RADIUS) / 2
    return r * theta
}

func localOffset(from point: CLLocationCoordinate2D, relativeTo ref: CLLocationCoordinate2D) -> (x: Double, y: Double) {
    let cosLatRef = cos(ref.latitude * Double.pi / 180)
    let x = (point.longitude - ref.longitude) * cosLatRef * METERS_PER_DEGREE
    let y = (point.latitude - ref.latitude) * METERS_PER_DEGREE
    return (x, y)
}

func withinLimits(for point: CLLocationCoordinate2D, in poly: [CLLocationCoordinate2D]) -> Bool { // source : https://stackoverflow.com/questions/29344791/check-whether-a-point-is-inside-of-a-simple-polygon
    if poly.count <= 1 {
        return false
    }
    
    let ref = poly[0]
    let cgPoints: [CGPoint] = poly.compactMap { coord in
        let (x, y) = localOffset(from: coord, relativeTo: ref)
        return CGPointMake(x, y)
    }
    
    let p = UIBezierPath()
    let premPoint = cgPoints[0] as CGPoint
    
    p.move(to: premPoint)
    
    for i in 1...(poly.count-1) {
        p.addLine(to: cgPoints[i] as CGPoint)
    }
    
    p.close()
    
    let pointXY = localOffset(from: point, relativeTo: ref)
    
    return p.contains(CGPointMake(pointXY.x, pointXY.y))
}

func polygonCenter(for arr: [CLLocationCoordinate2D]) -> CLLocationCoordinate2D {
    guard let _ = arr.first, arr.count > 2 else {
        return arr.first ?? CLLocationCoordinate2D()
    }
    
    let ref = arr[0]
    let cosLatRef = cos(ref.latitude * Double.pi / 180)

    let pointsXY = arr.map { coord -> (x: Double, y: Double) in
        return localOffset(from: coord, relativeTo: ref)
    }

    var area = 0.0
    for i in 0..<pointsXY.count {
        let j = (i + 1) % pointsXY.count
        area += pointsXY[i].x * pointsXY[j].y - pointsXY[j].x * pointsXY[i].y
    }
    area *= 0.5

    var cx = 0.0
    var cy = 0.0
    for i in 0..<pointsXY.count {
        let j = (i + 1) % pointsXY.count
        let cross = pointsXY[i].x * pointsXY[j].y - pointsXY[j].x * pointsXY[i].y
        cx += (pointsXY[i].x + pointsXY[j].x) * cross
        cy += (pointsXY[i].y + pointsXY[j].y) * cross
    }
    cx /= (6 * area)
    cy /= (6 * area)

    let centroidLat = cy / METERS_PER_DEGREE + ref.latitude
    let centroidLon = cx / (cosLatRef * METERS_PER_DEGREE) + ref.longitude

    return CLLocationCoordinate2D(latitude: centroidLat, longitude: centroidLon)
}

func computedBoundingRegion(_ coords: [CLLocationCoordinate2D], facteur: Double = 1.2) -> MKCoordinateRegion? {
    guard !coords.isEmpty else {
        return MKCoordinateRegion()
    }
    
    var minLat = coords[0].latitude
    var maxLat = coords[0].latitude
    var minLon = coords[0].longitude
    var maxLon = coords[0].longitude
    
    // bounding box
    for coord in coords {
        minLat = min(coord.latitude, minLat)
        maxLat = max(coord.latitude, maxLat)
        minLon = min(coord.longitude, minLon)
        maxLon = max(coord.longitude, maxLon)
    }
    
    let center = CLLocationCoordinate2D(
        latitude: (minLat + maxLat) / 2,
        longitude: (minLon + maxLon) / 2
    )
    
    let span = MKCoordinateSpan(
        latitudeDelta: (maxLat - minLat) * facteur,
        longitudeDelta: (maxLon - minLon) * facteur
    )
    
    return MKCoordinateRegion(center: center, span: span)
}

func computedCoordinateBounds(_ coords: [CLLocationCoordinate2D]) -> CoordinateBounds? {
    guard !coords.isEmpty else { return nil }
    
    var minLat = coords[0].latitude
    var maxLat = coords[0].latitude
    var minLon = coords[0].longitude
    var maxLon = coords[0].longitude
    
    // bounding box
    for coord in coords {
        minLat = min(coord.latitude, minLat)
        maxLat = max(coord.latitude, maxLat)
        minLon = min(coord.longitude, minLon)
        maxLon = max(coord.longitude, maxLon)
    }
  
    return CoordinateBounds(
        southwest: CLLocationCoordinate2D(latitude: minLat, longitude: minLon),
        northeast: CLLocationCoordinate2D(latitude: maxLat, longitude: maxLon)
    )
}



/**
    Computes a map region that bounds the nearest parks to a given park.
 
    - Parameter park: The reference park.
    - Parameter filteredParks: The candidate parks to search within.
    - Parameter size: The number of nearest parks to include (default is 5).
 
    - Returns: A coordinate region enclosing the nearest parks, or `nil` if no region can be computed.
 */
func findNearestParks(for park: Park, filteredParks: [Park], size: Int = 5) -> MKCoordinateRegion? {
    let selectedParkCenter = polygonCenter(for: park.polygon)
    let parkCenters = filteredParks.map { polygonCenter(for: $0.polygon) }
    
    let nearestParks = nearestPOIs(for: selectedParkCenter, pointOfInterests: parkCenters, size: size)
    
    return computedBoundingRegion(nearestParks, facteur: 1.5)
}

private func nearestPOIs(for origin: CLLocationCoordinate2D, pointOfInterests: [CLLocationCoordinate2D], size: Int) -> [CLLocationCoordinate2D] {
    pointOfInterests
        .map { point in
            let offset = localOffset(from: point, relativeTo: origin)
            let distanceSquared = offset.x * offset.x + offset.y * offset.y
            return (point, distanceSquared)
        }
        .sorted { $0.1 < $1.1 }
        .prefix(size)
        .map { $0.0 }
}
