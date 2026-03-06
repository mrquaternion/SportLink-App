//
//  DiscoverMapView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-20.
//

import SwiftUI
import MapKit

private let delta = 0.02

struct DiscoverMapView: View {
    @EnvironmentObject var locationService: LocationService
    @EnvironmentObject var activitiesVM: ActivityDetailsVM
    @EnvironmentObject var activityService: ActivityService
    @EnvironmentObject var createActivityVM: CreateActivityVM
    @EnvironmentObject var appVM: AppVM
    @EnvironmentObject var vm: DiscoverMapVM
    
    @StateObject var locationManager = LocalizationManager.shared
    
    @State private var position: MapCameraPosition = .automatic
    @State private var hasCenteredOnUser = false
    @State private var selectedPark: Park?
    @State private var selectedInfrastructure: Infrastructure?
    @State private var initialCentering = true
    @State private var requestRecentering = false
    @State private var selectedMapType: MapType = .standard
    
    @State var showMapTypePicker = false
    @State var showSourceOfData = false
    @State private var pendingActivityToOpenID: String?
    @State private var selectedActivityIDForDetails: String?
    @State private var selectedActivityFallback: Activity?
    @State private var infrastructureToRestore: Infrastructure?
    @State private var showActivityDetails = false
    
    let bottomMargin: CGFloat
    
    private struct DateRange: Equatable {
        var start: Date
        var end: Date?
    }
    
    var body: some View {
        ZStack {
            MapViewRepresentable(
                parks: vm.parks,
                infrastructures: vm.infrastructures,
                userLocation: locationManager.location,
                initialCentering: $initialCentering,
                requestRecentering: $requestRecentering,
                selectedPark: $selectedPark,
                selectedInfrastructure: $selectedInfrastructure,
                selectedMapType: $selectedMapType,
                selectedFilters: $vm.selectedFilters
            )
            .ignoresSafeArea(.all)
            .sheet(item: $selectedInfrastructure, onDismiss: {
                if let activityID = pendingActivityToOpenID {
                    pendingActivityToOpenID = nil
                    selectedActivityIDForDetails = activityID
                    showActivityDetails = true
                }
            }) { infra in
                let parentPark = vm.parks.first { $0.index == infra.parkIndex }
                
                InfrastructureDetails(
                    infra: infra,
                    parc: parentPark!,
                    selectedStartDate: $vm.selectedStartDate,
                    selectedEndDate: $vm.selectedEndDate
                ) { activity in
                    selectedActivityFallback = activity
                    pendingActivityToOpenID = activity.id
                    infrastructureToRestore = selectedInfrastructure
                    selectedInfrastructure = nil
                }
                .environmentObject(activitiesVM)
                .environmentObject(activityService)
                .environmentObject(appVM)
                .environmentObject(createActivityVM)
                .environmentObject(vm)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
            }
            .onAppear {
                Task { await vm.fetchEventsForRangeAndSelectedSports() }
            }
            .onChange(of: DateRange(start: vm.selectedStartDate, end: vm.selectedEndDate)) { _, _ in
                Task { await vm.fetchEventsForRangeAndSelectedSports() }
            }
            .onChange(of: vm.selectedFilters) { _, _ in
                Task { await vm.fetchEventsForRangeAndSelectedSports() }
            }
            
            VStack(spacing: 12) {
                TimeBar(selectedStartDate: $vm.selectedStartDate, selectedEndDate: $vm.selectedEndDate)
                SportsMapFilter(selectedFilters: $vm.selectedFilters)
                Spacer()
            }
            .padding(.horizontal)
            
            /// Buttons
            VStack {
                Spacer()
                /// Bouton pour changer les types de carte
                HStack {
                    Spacer()
                    mapTypesButton
                }
                
                /// Bouton de recentrage utilisateur
                HStack {
                    Image(systemName: "info.circle")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                        .foregroundStyle(.gray)
                        .onTapGesture { showSourceOfData = true }
                    
                    Spacer()
                    recenterUser
                }
                .padding([.top, .leading, .trailing])
                .padding(.bottom, bottomMargin)
            }
        }
        .navigationDestination(isPresented: $showActivityDetails) {
            if let activityID = selectedActivityIDForDetails,
               let binding = vm.bindingActivite(id: activityID) {
                ActivityDetails(activity: binding)
                    .environmentObject(activitiesVM)
                    .environmentObject(activityService)
                    .environmentObject(appVM)
                    .hideEditableButton(!isOrganizer(binding.wrappedValue))
                    .hideJoinButton(!isAbleToJoin(binding.wrappedValue))
                    .isComingFromNotifications(true)
                    .onDisappear {
                        selectedInfrastructure = infrastructureToRestore
                    }
            } else if let activity = selectedActivityFallback {
                ActivityDetails(activity: .constant(activity))
                    .environmentObject(activitiesVM)
                    .environmentObject(activityService)
                    .environmentObject(appVM)
                    .hideEditableButton(!isOrganizer(activity))
                    .hideJoinButton(!isAbleToJoin(activity))
                    .isComingFromNotifications(true)
                    .onDisappear {
                        selectedInfrastructure = infrastructureToRestore
                    }
            } else {
                EmptyView()
            }
        }
        .sheet(isPresented: $showMapTypePicker) {
            mapTypesOverlay
                .presentationDetents([.fraction(0.23)])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showSourceOfData) {
            mapDataSources
                .presentationDetents([.fraction(0.15)])
                .presentationDragIndicator(.visible)
        }
        .onChange(of: vm.selectedFilters) { _, _ in
            if let park = selectedPark, parkHasNoFilteredInfras(park) {
                selectedPark = nil
            }
        }
        .task {
            guard !hasCenteredOnUser else { return }
            hasCenteredOnUser = true
            
            // verify if the user has accepted the localization terms
            LocalizationManager.shared.verifyAuthorization()
            
            do {
                let nouvellePosition = try await LocalizationManager.shared.currentLocation
                self.locationManager.location = nouvellePosition
                requestRecentering = true
            } catch {
                print("Erreur de localisation: \(error)")
            }
        } // user location
    }
    
    @ViewBuilder
    private var mapTypesButton: some View {
        Button {
            showMapTypePicker = true
        } label: {
            Image(systemName: "square.2.layers.3d")
                .font(.title2)
                .padding(10)
                .background(.thinMaterial)
                .clipShape(Circle())
                .shadow(color: .black.opacity(0.4), radius: 1.5, x: 0, y: 1)
        }
        .buttonStyle(.plain)
        .padding([.top, .leading, .trailing])
        .padding(.bottom, -10)
    }
    
    @ViewBuilder
    private var mapTypesOverlay: some View {
        VStack {
            HStack {
                Spacer()
                Button(action: { showMapTypePicker = false }) {
                    Image(systemName: "xmark")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 17, height: 17)
                        .font(.title)
                        .foregroundColor(.gray)
                }
            }
            .padding([.trailing, .top], 24)
            
            Spacer()
            
            HStack(spacing: 0) {
                // Types de carte
                ForEach(MapType.allCases, id: \.self) { type in
                    Button {
                        selectedMapType = type
                    } label: {
                        VStack {
                            Image(type.readableName)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 60, height: 60)
                                .clipShape(RoundedRectangle(cornerRadius: 5))
                                .padding(4)
                                .overlay( // Ajouter la bordure conditionnelle
                                    RoundedRectangle(cornerRadius: 5)
                                        .stroke(type == selectedMapType ? .defaultColourSecondary : Color.clear, lineWidth: 2)
                                )
                            
                            Text(type.localizedTitle)
                                .fontWeight(type == selectedMapType ? .medium : .regular)
                                .foregroundStyle(type == selectedMapType ? .defaultColourSecondary : .primary)
                        }
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity)
                }
            }
            
            Spacer()
        }
    }
    
    @ViewBuilder
    private var recenterUser: some View {
        Button  {
            selectedPark = nil
            selectedInfrastructure = nil
            
            Task {
                do {
                    let currentLocation = try await LocalizationManager.shared.currentLocation
                    self.locationManager.location = currentLocation
                    requestRecentering = true
                } catch {
                    print("Erreur lors du recentrage: \(error)")
                }
            }
        } label: {
            Image(systemName: "location.fill")
                .font(.title2)
                .padding(10)
                .background(.thinMaterial)
                .clipShape(Circle())
                .shadow(color: .black.opacity(0.4), radius: 1.5, x: 0, y: 1)
        }
        .buttonStyle(.plain)
    }
    
    @ViewBuilder
    private var mapDataSources: some View {
        VStack(spacing: 0) {
            // header
            HStack {
                Text("map_data_sources".localizedFirstCapitalized)
                    .font(.headline)
                    .fontWeight(.bold)
                
                Spacer()
                
                Button(action: { showSourceOfData = false }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.gray)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom)
            .padding(.top, 24)
            
            // separator
            Rectangle()
                .fill(.secondary)
                .frame(height: 2)
            
            // list
            VStack(spacing: 0) {
                dataSourceRow("Ville de Montréal")
            }
            .padding(.top, 8)
        }
    }
    
    @ViewBuilder
    private func dataSourceRow(_ title: String) -> some View {
        Link(destination: URL(string: "https://donnees.montreal.ca")!) {
            HStack(spacing: 8) {
                Image("ville-de-montreal")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 24, height: 24)
                    .clipShape(Circle())
                
                Text(title)
                    .font(.callout)
                    .foregroundColor(.primary)
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.gray)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
        }
    }
    
    private func parkHasNoFilteredInfras(_ park: Park) -> Bool {
        // gather all infrastructures that belong to this park
        let parkInfras: [Infrastructure] = vm.infrastructures.compactMap { $0 }.filter { infra in
            park.infrastructuresIDs.contains(infra.id)
        }
        
        // If "all" is selected, then any infrastructure counts as a match
        if vm.selectedFilters.contains("all") {
            return parkInfras.isEmpty
        }
        
        // Determine if any infrastructure has at least one sport that matches selected filters
        let hasAnyMatchingInfra = parkInfras.contains { infra in
            infra.sports
                .map { $0.displayName }
                .contains { sportString in vm.selectedFilters.contains(sportString) }
        }
        
        // We want to know if the park has NO infrastructures that match filters
        return !hasAnyMatchingInfra
    }
    
    private func isAbleToJoin(_ activity: Activity) -> Bool {
        guard let uid = try? AuthenticationManager.shared.getAuthenticatedUserResult().uid else { return false }
        let userID = uid.toUserID
        return userID != activity.organizerID && !activity.players.contains(userID)
    }
    
    private func isOrganizer(_ activity: Activity) -> Bool {
        guard let uid = try? AuthenticationManager.shared.getAuthenticatedUserResult().uid else { return false }
        return uid.toUserID == activity.organizerID
    }
}

#Preview {
    DiscoverMapView(bottomMargin: 16)
        .withPreviewDependencies([.locationService, .activityService])
        .environmentObject(DiscoverMapVM(locationService: PreviewDependencies.locationService, activityService: PreviewDependencies.activityService))
}
