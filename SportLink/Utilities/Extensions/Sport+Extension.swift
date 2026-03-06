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
        case .football: return "football"
        case .volleyball: return "volleyball"
        case .rugby: return "rugby"
        case .baseball: return "balle"
        case .pingpong: return "ping-pong"
        case .petanque: return "pétanque"
        }
    }
    
    var displayName: String {
        switch self {
        case .soccer: return "soccer"
        case .basketball: return "basketball"
        case .tennis: return "tennis"
        case .football: return "football"
        case .volleyball: return "volleyball"
        case .rugby: return "rugby"
        case .baseball: return "baseball"
        case .pingpong: return "ping-pong"
        case .petanque: return "pétanque"
        }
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
    static func fromJSONName(_ name: String) -> Sport {
        guard let sport = (Sport.allCases.first { $0.jsonDecodingName == name.lowercased() }) else {
            print("Couldn't find the associated sport (got \(name)). Returning soccer.")
            return .soccer
        }
        return sport
    }
}
