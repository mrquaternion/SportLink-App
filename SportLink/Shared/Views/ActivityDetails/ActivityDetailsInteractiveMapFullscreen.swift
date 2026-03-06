//
//  ActivityDetailsInteractiveMapFullscreen.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-06.
//

import SwiftUI
import MapKit

struct ActivityDetailsInteractiveMapFullscreen: View {
    @Binding var showInteractiveMapFullscreen: Bool
    private let infraCoordinates: CLLocationCoordinate2D
    private let sport: Sport
    private let parkName: String
    private let infrastructureID: String
    private let activitiesVM: ActivityDetailsVM
    
    @State private var position: MapCameraPosition
    
    init(showInteractiveMapFullscreen: Binding<Bool>, activity: Activity, activitiesVM: ActivityDetailsVM) {
        let infraID = activity.infrastructureID
        let coordinates = activitiesVM.infrastructureCoordinates(for: infraID)
        let sport = Sport(rawValue: activity.sport) ?? .soccer
        
        _showInteractiveMapFullscreen = showInteractiveMapFullscreen
        self.infrastructureID = infraID
        self.activitiesVM = activitiesVM
        self.infraCoordinates = coordinates
        self.sport = sport
        
        let (_, parkOptional) = activitiesVM.infrastructureAndPark(for: infraID)
        self.parkName = parkOptional?.name ?? ""
        
        let initialRegion = MKCoordinateRegion(
            center: coordinates,
            span: MKCoordinateSpan(latitudeDelta: 0.025, longitudeDelta: 0.025)
        )
        _position = State(initialValue: .region(initialRegion))
    }
    
    var body: some View {
        Map(position: $position) {
            Marker(parkName, systemImage: sport.icon, coordinate: infraCoordinates)
            UserAnnotation()
        }
        .onAppear { LocalizationManager.shared.verifyAuthorization() }
        .task(id: infrastructureID) {
            let region = await activitiesVM.infrastructureRegion(for: infrastructureID)
            position = .region(region)
        }
        .overlay(alignment: .topTrailing) {
            // Bouton ouvrir fullscreen
            Image(systemName: "xmark")
                .font(.system(size: 18))
                .padding(10)
                .background(.ultraThinMaterial)
                .clipShape(Circle())
                .shadow(color: .black.opacity(0.3), radius: 4, y: 2)
                .padding([.trailing, .top], 10)
                .onTapGesture {
                    withAnimation(.snappy) {
                        showInteractiveMapFullscreen = false
                    }
                }
        }
    }
}

#Preview {
    ActivityDetailsInteractiveMapFullscreen(
        showInteractiveMapFullscreen: .constant(true),
        activity: Activity.mockSamples[0],
        activitiesVM: ActivityDetailsVM(
            locationsService: PreviewDependencies.locationService,
            session: PreviewDependencies.userSession,
            activityService: PreviewDependencies.activityService
        )
    )
}
