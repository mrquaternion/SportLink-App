//
//  SupabaseService.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-03-26.
//

import Foundation
import Supabase
import MapboxMaps

class SupabaseService {
    static let shared = SupabaseService()
    
    private(set) var client: SupabaseClient
    
    private let supabaseUrlString = "https://tlupnxmivtchfhaecddf.supabase.co"
    private let supabaseKey = "sb_publishable_Gv9yLj-ix-U2lCfhgHXh5g_7AhXk3H1"
    
    private init() {
        self.client = SupabaseClient(
            supabaseURL: URL(string: supabaseUrlString)!,
            supabaseKey: supabaseKey
        )
    }
    
    func getParks(minX: Double, minY: Double, maxX: Double, maxY: Double) async throws -> [SupabasePark] {
        let result: [SupabasePark] = try await client
            .rpc("get_parks", params: ["minx": minX, "miny": minY, "maxx": maxX, "maxy": maxY])
            .execute()
            .value
        
        return result
    }
    
    func findNearestParks(selectedSports: Set<String>, centerX: Double, centerY: Double) async throws -> [SupabasePark] {
        // avoid problem like Swift direct inference on the value type as "Any"
        struct Params: Encodable {
            let sel_sports: [String]
            let camera_center_x: Double
            let camera_center_y: Double
        }
        
        let result: [SupabasePark] = try await client
            .rpc("find_nearest_parks", params: Params(
                sel_sports: Array(selectedSports),
                camera_center_x: centerX,
                camera_center_y: centerY
            ))
            .execute()
            .value
        
        return result
    }
    
    func getInfrastructures(parkId: Int32) async throws -> [SupabaseInfrastructure] {
        let result: [SupabaseInfrastructure] = try await client
            .rpc("get_infrastructures", params: ["park_id": parkId])
            .execute()
            .value
        
        return result
    }
    
    func getPark(parkId: Int) async throws -> SupabasePark {
        let result: SupabasePark = try await client
            .from("parks")
            .select()
            .eq("id", value: parkId)
            .single()
            .execute()
            .value

        return result
    }
}

struct SupabasePark: Decodable, Identifiable {
    let id: Int32
    let osm_id: Int64
    let name: String
    let sports: [String]
    
    let center: PointDecoder
    let geom: GeometryDecoder
}

struct SupabaseInfrastructure: Decodable, Identifiable, Equatable {
    let id: Int32
    let osm_id: Int64
    let park_id: Int32
    let sport: String
    
    let center: PointDecoder
    let geom: GeometryDecoder
    
    static func == (lhs: SupabaseInfrastructure, rhs: SupabaseInfrastructure) -> Bool {
        lhs.id == rhs.id &&
        lhs.osm_id == rhs.osm_id
    }
}

struct PointDecoder: Decodable {
    let value: Point
    
    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        
        let geoJSON = try container.decode(GeoJSONObject.self)
        
        guard
            case let .geometry(geometry) = geoJSON,
            case let .point(point) = geometry
        else {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Expected GeoJSON Point"
            )
        }
        
        self.value = point
    }
}

struct GeometryDecoder: Decodable {
    let value: Geometry
    
    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        
        let geoJSON = try container.decode(GeoJSONObject.self)
        
        guard case let .geometry(geometry) = geoJSON else {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Expected GeoJSON Point"
            )
        }
        
        self.value = geometry
    }
}

extension Geometry {
    func asPointOrNull() -> Point? {
        if case let .point(point) = self {
            return point
        }
        return nil
    }
    
    func asPolygonOrNull() -> Polygon? {
        if case let .polygon(polygon) = self {
            return polygon
        }
        return nil
    }
    
    func asMultiPolygonOrNull() -> MultiPolygon? {
        if case let .multiPolygon(multiPolygon) = self {
            return multiPolygon
        }
        return nil
    }
    
    func asPolygonCoordinates() -> [[[Point]]] {
        switch self {
        case .polygon(let polygon):
            return [polygon.coordinates.map { $0.map { Point($0) } }]
        case .multiPolygon(let multiPolygon):
            return multiPolygon.coordinates.map { $0.map { $0.map { Point($0) } } }
        default:
            return []
        }
    }
}
