//
//  ChargeurJSON.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-15.
//

import Foundation

class JSONCustomEncoder {
    static func loadCollection(from nomFichier: String) throws -> Collection {
        guard let url = Bundle.main.url(forResource: nomFichier, withExtension: "json") else {
            throw NSError(domain: "Collection", code: 1)
        }
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(Collection.self, from: data)
    }
    
    static func loadLevelsRules() throws -> LevelsRules {
        guard let url = Bundle.main.url(forResource: "levels_rules", withExtension: "json") else {
            throw NSError(domain: "LevelsRules", code: 1)
        }
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(LevelsRules.self, from: data)
    }
}
