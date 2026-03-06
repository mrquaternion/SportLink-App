//
//  ActivitesVMTests.swift
//  SportLinkTests
//
//  Created by Mathias La Rochelle on 2025-07-31.
//

import Testing
import Foundation
import MapKit
@testable import SportLink

@MainActor
struct ActivitesVMTests {
    private func creerMockEmplacementService() -> LocationService {
        let service = LocationService()
        service.loadData()
        return service
    }
    
    private func creerMockActivite(infraId: String = "test-infra-123") -> Activity {
        return Activity(
            title: "Test Soccer Match",
            organizerId: UserID(value: "organizer123"),
            infrastructureId: infraId,
            sport: .soccer,
            date: DateInterval(start: Date(), duration: 3600),
            numberOfPlayers: 10,
            players: [],
            description: "Test activity description",
            status: .open,
            areInvitationsOpen: true,
            messages: [],
            finishedStatus: .ongoing
        )
    }
    
    @Test("ActivitesVM initialisé correctement")
    func activitesVMInitialisation() {
        let mockService = creerMockEmplacementService()
        let session = UserSession(locationsService: mockService)
        let vm = ActivityDetailsVM(locationsService: mockService, session: session)
        
        #expect(vm.snapshotImage == nil)
    }
    
    @Test("Calcul de la distance quand aucun utilisateur est authentifié")
    func distanceCalculNoGeolocalisationUtilisateur() {
        let mockService = creerMockEmplacementService()
        let session = UserSession(locationsService: mockService)
        let vm = ActivityDetailsVM(locationsService: mockService, session: session)
        let activite = creerMockActivite()
        
        let distance = vm.distanceFromUser(for: activite)
        #expect(distance.isEmpty)
    }
    
    @Test("Calcul de la distance quand une infrastructure est trouvée")
    func distanceCalculNoInfrastructure() {
        let mockService = creerMockEmplacementService()
        let session = UserSession(locationsService: mockService)
        let vm = ActivityDetailsVM(locationsService: mockService, session: session)
        let activite = creerMockActivite(infraId: "018-0029")
  
        let distance = vm.distanceFromUser(for: activite)
        #expect(!distance.isEmpty)
    }
    
    @Test("Obtention infrastructure et parc n'est pas nul")
    func obtentionObjetInfrastructureParcAPartirInfrastructureID() {
        let mockService = creerMockEmplacementService()
        let session = UserSession(locationsService: mockService)
        let vm = ActivityDetailsVM(locationsService: mockService, session: session)
        let infraId = "018-0029" // vraie donnee
        
        let (infra, parc) = vm.infrastructureAndPark(for: infraId)
        
        #expect(infra != nil)
        #expect(parc != nil)
    }
}
