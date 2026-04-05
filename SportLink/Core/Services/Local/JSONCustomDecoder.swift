//
//  DecoderCustomJSON.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-14.
//

import Foundation

struct LevelsRules: Codable {
    let version: Int
    let categories: [Category]
}

struct Category: Codable {
    let sport: String
    let rules: [Rule]
}

struct Rule: Codable {
    let level: Int
    let minPoints: Int
}

struct Collection: Codable {
    let objects: [Object]
    
    enum CodingKeys: String, CodingKey {
        case objects = "features"
    }
}

struct Object: Codable {
    let geometry: CustomGeometry
    let properties: Properties
    
    enum CodingKeys: String, CodingKey {
        case geometry = "geometry"
        case properties = "properties"
    }
}

struct CustomGeometry: Codable {
    let type: String
    let point : [Double]?
    let polygon: [[[Double]]]?
    
    enum CodingKeys: String, CodingKey {
        case type
        case coordinates = "coordinates"
    }
    
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        type = try c.decode(String.self, forKey: .type)
        switch type {
        case "Point":
            point = try c.decode([Double].self, forKey: .coordinates)
            polygon = nil
        case "Polygon":
            polygon = try c.decode([[[Double]]].self, forKey: .coordinates)
            point = nil
        case "MultiPolygon":
            point = nil
            polygon = nil
        default:
            throw DecodingError.dataCorruptedError(
                forKey: .type,
                in: c,
                debugDescription: "Type de géométrie inattendu : \(type)"
            )
        }
    }
}

struct Properties: Codable {
    let parkIndex: String?
    let infrastructureParkIndex: String?
    let infrastructureID: String?
    let parkName: String?
    let infrastructureName: String?
    let parkType: String?
    let infrastructureType: String?
    let link: String?
    let management: String?
    
    enum CodingKeys: String, CodingKey {
        case parkIndex = "NUM_INDEX"
        case infrastructureParkIndex = "INDEX_PARC"
        case infrastructureID = "ID"
        case parkName = "Nom"
        case infrastructureName = "NOM"
        case parkType = "Type"
        case infrastructureType = "TYPE"
        case link = "Lien"
        case management = "GESTION"
    }
}


extension CustomGeometry {
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(type, forKey: .type)
        switch type {
        case "Point":
            try encodeCoordinates(point, forKey: .coordinates, in: &container)
        case "Polygon":
            try encodeCoordinates(polygon, forKey: .coordinates, in: &container)
        default:
            break
        }
    }
    
    func encodeCoordinates<T: Codable>(_ value: T?, forKey key: CodingKeys, in container: inout KeyedEncodingContainer<CodingKeys>) throws {
        guard let geometry = value else {
            throw EncodingError.invalidValue(
                type,
                .init(
                    codingPath: [CodingKeys.coordinates],
                    debugDescription: "Coordonnées manquantes pour le type \(type)"
                )
            )
        }
        try container.encode(geometry, forKey: .coordinates)
    }
}
