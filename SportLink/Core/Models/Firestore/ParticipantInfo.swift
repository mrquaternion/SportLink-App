//
//  ParticipantInfo.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-08-17.
//

import SwiftUI
import UniformTypeIdentifiers

struct ParticipantInfo: Identifiable, Hashable, Codable, Transferable {
    let id: String // uid Firestore
    let firstname: String
    let lastname: String
    let image: UIImage?
    let imageURL: URL?
    
    static func == (lhs: ParticipantInfo, rhs: ParticipantInfo) -> Bool {
        lhs.id == rhs.id
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    private enum CodingKeys: String, CodingKey {
        case id, firstname, lastname, imageData, imageURL
    }
    
    init(id: String, firstname: String, lastname: String, image: UIImage?, imageURL: URL? = nil) {
        self.id = id
        self.firstname = firstname
        self.lastname = lastname
        self.image = image
        self.imageURL = imageURL
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.firstname = try container.decode(String.self, forKey: .firstname)
        self.lastname = try container.decode(String.self, forKey: .lastname)
        if let data = try container.decodeIfPresent(Data.self, forKey: .imageData) {
            self.image = UIImage(data: data)
        } else {
            self.image = nil
        }
        self.imageURL = try container.decodeIfPresent(URL.self, forKey: .imageURL)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(firstname, forKey: .firstname)
        try container.encode(lastname, forKey: .lastname)
        if let image, let data = image.pngData() {
            try container.encode(data, forKey: .imageData)
        }
        try container.encodeIfPresent(imageURL, forKey: .imageURL)
    }
    
    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .participantInfo)
    }
}

extension UTType {
    static let participantInfo = UTType(exportedAs: "com.mlr.SportLink")
}
