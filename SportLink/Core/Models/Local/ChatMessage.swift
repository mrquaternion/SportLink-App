//
//  Message.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-14.
//

import Foundation
import FirebaseFirestore

struct ReplyInfo: Codable {
    let messageId: String
    let senderId: UserID
    let content: String?
    let imageURL: String?
}

struct ChatMessage: Identifiable, Codable {
    @DocumentID var id: String?
    
    let senderId: UserID
    let content: String
    let timestamp: Date
    let imageURL: String?
    
    let replyingTo: ReplyInfo?
}

struct MessageID: Hashable, Codable {
    let value: String
}

extension String {
    var toMessageID: MessageID {
        MessageID(value: self)
    }
}
