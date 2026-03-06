//
//  SwiftUIView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-04.
//

import SwiftUI
import MapKit

struct InfrastructureSelectionMapView: View {
    @EnvironmentObject var emplacementsVM: LocationService
    
    @State var location: CLLocation? = {
        if let coord = UserDefaults.standard.lastPosition {
            return CLLocation(latitude: coord.latitude, longitude: coord.longitude)
        }
        return nil
    }()
    
    @State private var initialCentering = true
    @State private var requestRecentering = false
    @State private var selectedPark: Park?
    @State private var currentSelectedInfrastructure: Infrastructure?
    @State private var selectedMapType: MapType = .standard
    @Binding var selectedSports: Set<String>
    @Binding var selectedInfrastructure: Infrastructure?
    
    var body: some View {
        MapViewRepresentable(
            parks: emplacementsVM.parks,
            infrastructures: emplacementsVM.infrastructures,
            userLocation: location,
            initialCentering: $initialCentering,
            requestRecentering: $requestRecentering,
            selectedPark: $selectedPark,
            selectedInfrastructure: $currentSelectedInfrastructure,
            selectedMapType: $selectedMapType,
            selectedFilters: $selectedSports
        )
        .ignoresSafeArea(.all)
        .onChange(of: currentSelectedInfrastructure?.id) {
            selectedInfrastructure = currentSelectedInfrastructure
        }
    }
}

#Preview {
    InfrastructureSelectionMapView(
        selectedSports: .constant(["soccer"]),
        selectedInfrastructure: .constant(nil)
    )
    .withPreviewDependencies([.locationService])
}
