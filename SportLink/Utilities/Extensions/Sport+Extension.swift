//
//  Sport+Extension.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-03.
//

import Foundation
import SwiftUI

enum Sport: String, Decodable, CaseIterable, Identifiable {
    var id: String { rawValue }
    
    case soccer
    case basketball
    case tennis
    case football
    case volleyball
    case rugby
    case baseball
    case pingpong
    case petanque
    
    var jsonDecodingName: String {
        switch self {
        case .soccer: return "soccer"
        case .basketball: return "basketball"
        case .tennis: return "tennis"
        case .football: return "american_football"
        case .volleyball: return "volleyball"
        case .rugby: return "rugby"
        case .baseball: return "baseball"
        case .pingpong: return "table_tennis"
        case .petanque: return "boules"
        }
    }

    var backendQueryAliases: Set<String> {
        Set([rawValue, jsonDecodingName])
    }
    
    var displayName: String {
        NSLocalizedString("sport_\(rawValue)", comment: "")
    }
    
    var icon: String {
        switch self {
        case .soccer: return "soccerball"
        case .basketball: return "basketball.fill"
        case .tennis: return "tennisball.fill"
        case .volleyball: return "volleyball.fill"
        case .baseball: return "baseball.fill"
        case .rugby: return "rugbyball.fill"
        case .football: return "american.football.fill"
        case .pingpong: return "figure.table.tennis"
        case .petanque: return "target"
        }
    }
    
    var emoji: String {
        switch self {
        case .soccer: return "⚽️"
        case .basketball: return "🏀"
        case .tennis: return "🎾"
        case .football: return "🏈"
        case .rugby: return "🏉"
        case .pingpong: return "🏓"
        case .volleyball: return "🏐"
        case .baseball: return "⚾️"
        case .petanque: return "🎯"
        }
    }
    
    var placeholderAsset: String {
        let imageStr: String
        switch self {
        case .soccer: imageStr = "soccer"
        case .baseball: imageStr = "baseball"
        case .basketball: imageStr = "basketball"
        case .volleyball: imageStr = "volleyball"
        case .petanque: imageStr = "petanque"
        case .pingpong: imageStr = "pingpong"
        case .football: imageStr = "football"
        case .rugby: imageStr = "football"
        case .tennis: imageStr = "tennis"
        }
        return imageStr + "-min"
    }
}

extension Sport {
    private static func normalizedName(_ name: String) -> String {
        name
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            .replacingOccurrences(of: "_", with: " ")
            .replacingOccurrences(of: "-", with: " ")
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }

    private var filterAliases: Set<String> {
        let aliases: [String]

        switch self {
        case .pingpong:
            aliases = ["pingpong", "ping pong", "ping-pong", "table tennis", "table_tennis"]
        case .petanque:
            aliases = ["petanque", "pétanque", "boules"]
        default:
            aliases = []
        }

        return Set(([rawValue, jsonDecodingName, displayName] + aliases).map(Self.normalizedName))
    }

    static func resolved(from name: String) -> Sport? {
        let normalizedName = normalizedName(name)
        return allCases.first { $0.filterAliases.contains(normalizedName) }
    }

    static func fromJSONName(_ name: String) -> Sport {
        guard let sport = resolved(from: name) else {
            print("Couldn't find the associated sport (got \(name)). Returning soccer.")
            return .soccer
        }
        return sport
    }

    static func backendQueryNames(from selectedFilters: Set<String>) -> Set<String> {
        let selectedSports: [Sport]

        if selectedFilters.contains("all") || selectedFilters.contains("All") {
            selectedSports = allCases
        } else {
            selectedSports = selectedFilters.compactMap(resolved(from:))
        }

        return Set(selectedSports.flatMap(\.backendQueryAliases))
    }
}
