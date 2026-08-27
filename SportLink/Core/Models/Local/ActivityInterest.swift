//
//  ActivityInterest.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-08-17.
//

import FirebaseFirestore

struct ActivityInterest: Identifiable, Decodable {
    @DocumentID var id: String?
    
    let sportOfInterest: Sport
    let participants: [ParticipantInfo]
    /// The ID of the creator of the interest
    let creator: String
    /// The area where the activity could take place
    let area: Area
    
    struct Area: Codable {
        let center: SIMD2<Double>
        let destination: SIMD2<Double>
        /// The tag associated to the possible distance set
        let radiusTag: RadiusChoice
    }
}

extension ActivityInterest {
    func toDTO() -> ActivityInterestDTO {
        ActivityInterestDTO(
            sportOfInterest: sportOfInterest,
            participants: participants.map(\.id),
            creator: creator,
            area: area
        )
    }
}

extension [ActivityInterest] {
    static var mock: Self {
        [
            ActivityInterest(
                id: UUID().uuidString,
                sportOfInterest: .soccer,
                participants: .mock,
                creator: UUID().uuidString,
                area: .init(
                    center: SIMD2(x: -73.628318, y: 45.490351),
                    destination: SIMD2(x: -73.609975, y: 45.502861),
                    radiusTag: .three
                )
            )
        ]
    }
}
