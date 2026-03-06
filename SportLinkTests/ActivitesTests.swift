//
//  ActiviteTests.swift
//  SportLinkTests
//
//  Created by Mathias La Rochelle on 2025-07-31.
//

import Testing
import Foundation
@testable import SportLink

struct ActivitesTests {
    @Test("Conversion d'objet Activite vers objet DTO fonctionne")
    func activiteVersDTO() {
        let activite = creerMockActivite()
        let dto = activite.toDTO()
        
        #expect(dto.title == activite.title)
        #expect(dto.organizerId == activite.organizerID.value)
        #expect(dto.infrastructureId == activite.infrastructureID)
        #expect(dto.sport == activite.sport)
        #expect(dto.numberOfPlayers == activite.numberOfPlayers)
        #expect(dto.description == activite.description)
        #expect(dto.status == activite.status.rawValue)
        #expect(dto.areInvitationsOpen == activite.areInvitationsOpen)
    }

    private func creerMockActivite(
        title: String = "Test Activity",
        nbPlayers: Int = 4,
        players: [UserID] = [],
        status: ActivityState = .open,
        date: DateInterval? = nil
    ) -> Activity {
        let intervalleDate = date ?? DateInterval(start: Date(), duration: 3600)
        
        return Activity(
            title: title,
            organizerId: UserID(value: "organizer123"),
            infrastructureId: "infra123",
            sport: .soccer,
            date: intervalleDate,
            numberOfPlayers: nbPlayers,
            players: players,
            description: "Test activity description",
            status: status,
            areInvitationsOpen: true,
            messages: []
        )
    }
}
