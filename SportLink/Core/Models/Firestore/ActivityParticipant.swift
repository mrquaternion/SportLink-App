//
//  ActivityParticipant.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-19.
//

import FirebaseFirestore

struct ActivityParticipant: Identifiable, Codable {
    @DocumentID var id: String?
    
    let userId: UserID
    var unreadCount: Int
    var lastReadAt: Date
}
