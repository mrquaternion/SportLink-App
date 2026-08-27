//
//  ActivityInterestDTO.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-08-17.
//

import FirebaseFirestore

struct ActivityInterestDTO: Identifiable, Codable {
    @DocumentID var id: String?
    
    let sportOfInterest: Sport
    let participants: [String]
    let creator: String
    let area: ActivityInterest.Area
}
