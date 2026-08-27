//
//  RadiusChoice.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-08-18.
//

import Foundation

enum RadiusChoice: Int, CaseIterable, Codable {
    case one = 1
    case two = 2
    case three = 5
    case four = 10
    case five = 15
    case six = 25

    var displayName: String {
        "\(rawValue) km"
    }

    var zoomLevel: CGFloat {
        switch self {
        case .one: 13
        case .two: 12
        case .three: 11
        case .four: 10
        case .five: 9.5
        case .six: 8.5
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()

        if let rawValue = try? container.decode(Int.self),
           let choice = Self(rawValue: rawValue) {
            self = choice
            return
        }

        // Keeps documents created before RadiusChoice was introduced readable.
        if let legacyTag = try? container.decode(String.self),
           let rawValue = Int(legacyTag.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()),
           let choice = Self(rawValue: rawValue) {
            self = choice
            return
        }

        throw DecodingError.dataCorruptedError(
            in: container,
            debugDescription: "Invalid activity-interest radius choice."
        )
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}
