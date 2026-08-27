//
//  SupabaseMap.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-03-25.
//

import SwiftUI
@_spi(Experimental) import MapboxMaps
import CoreLocation
import Turf

struct SupabaseMap: View {
    @EnvironmentObject var activitiesVM: ActivityDetailsVM
    @EnvironmentObject var activityService: ActivityService
    @EnvironmentObject var createActivityVM: CreateActivityVM
    @EnvironmentObject var appVM: AppData
    @EnvironmentObject var viewModel: SupabaseMapVM
    
    let bottomMargin: CGFloat
    let switchButtonHeight: CGFloat
    private let annotationSize: CGFloat = 32
    private let triangleYOffset: CGFloat = 14
    
    @State var locationModel = LocationDataModel.createCore()
    @State private var pendingActivityToOpenID: String?
    @State private var selectedActivityIDForDetails: String?
    @State private var selectedActivityFallback: Activity?
    @State private var infrastructureToRestore: SupabaseInfrastructure?
    @State private var showActivityDetails = false
    @State private var toggleSportFilterButton = false
    @State private var toggleMapStyleSheet = false
    
    @ObservedObject private var locationManager = LocalizationManager.shared
    
    var body: some View {
        SupabaseMapCanvas(
            activitiesVM: activitiesVM,
            activityService: activityService,
            createActivityVM: createActivityVM,
            appVM: appVM,
            viewModel: viewModel,
            bottomMargin: bottomMargin,
            switchButtonHeight: switchButtonHeight,
            annotationSize: annotationSize,
            triangleYOffset: triangleYOffset,
            locationModel: $locationModel,
            selectedInfrastructure: Binding(
                get: { viewModel.selectedInfrastructure },
                set: { viewModel.selectedInfrastructure = $0 }
            ),
            toggleSportFilterButton: $toggleSportFilterButton,
            toggleMapStyleSheet: $toggleMapStyleSheet,
            pendingActivityToOpenID: $pendingActivityToOpenID,
            selectedActivityIDForDetails: $selectedActivityIDForDetails,
            showActivityDetails: $showActivityDetails,
            onInfrastructureActivitySelected: handleInfrastructureActivitySelection
        )
        .navigationDestination(isPresented: $showActivityDetails) {
            if let activityID = selectedActivityIDForDetails,
               let binding = viewModel.bindingActivite(id: activityID) {
                ActivityDetails(activity: binding)
                    .environmentObject(activitiesVM)
                    .environmentObject(activityService)
                    .environmentObject(appVM)
                    .hideEditableButton(!isOrganizer(binding.wrappedValue))
                    .hideJoinButton(!isAbleToJoin(binding.wrappedValue))
                    .isComingFromNotifications(true)
            } else if let binding = selectedActivityFallbackBinding {
                ActivityDetails(activity: binding)
                    .environmentObject(activitiesVM)
                    .environmentObject(activityService)
                    .environmentObject(appVM)
                    .hideEditableButton(!isOrganizer(binding.wrappedValue))
                    .hideJoinButton(!isAbleToJoin(binding.wrappedValue))
                    .isComingFromNotifications(true)
            } else {
                EmptyView()
            }
        }
        .onChange(of: showActivityDetails) { _, isPresented in
            guard !isPresented else { return }
            
            if let infrastructureToRestore {
                viewModel.selectedInfrastructure = infrastructureToRestore
                self.infrastructureToRestore = nil
            }
            
            selectedActivityIDForDetails = nil
            selectedActivityFallback = nil
        }
    }
    
    private func handleInfrastructureActivitySelection(_ activity: Activity) {
        selectedActivityFallback = activity
        pendingActivityToOpenID = activity.id
        infrastructureToRestore = viewModel.selectedInfrastructure
        viewModel.selectedInfrastructure = nil
    }

    private var selectedActivityFallbackBinding: Binding<Activity>? {
        guard let fallback = selectedActivityFallback else { return nil }

        return Binding(
            get: { selectedActivityFallback ?? fallback },
            set: { selectedActivityFallback = $0 }
        )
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

private struct SupabaseMapCanvas: View {
    @Environment(\.colorScheme) private var colorScheme

    let activitiesVM: ActivityDetailsVM
    let activityService: ActivityService
    let createActivityVM: CreateActivityVM
    let appVM: AppData
    @ObservedObject var viewModel: SupabaseMapVM

    let bottomMargin: CGFloat
    let switchButtonHeight: CGFloat
    let annotationSize: CGFloat
    let triangleYOffset: CGFloat

    @Binding var locationModel: LocationDataModel
    @Binding var selectedInfrastructure: SupabaseInfrastructure?
    @Binding var toggleSportFilterButton: Bool
    @Binding var toggleMapStyleSheet: Bool
    @Binding var pendingActivityToOpenID: String?
    @Binding var selectedActivityIDForDetails: String?
    @Binding var showActivityDetails: Bool

    let onInfrastructureActivitySelected: (Activity) -> Void
    
    private struct DateRange: Equatable {
        var start: Date
        var end: Date?
    }

    var body: some View {
        ParkInfrastructureMapCanvas(
            viewport: Binding(
                get: { viewModel.viewport },
                set: { viewModel.viewport = $0 }
            ),
            locationModel: $locationModel,
            selectedParkId: Binding(
                get: { viewModel.selectedParkId },
                set: { viewModel.selectedParkId = $0 }
            ),
            selectedInfrastructure: $selectedInfrastructure,
            parks: viewModel.parks,
            infrastructures: viewModel.infrastructures,
            parkCameraRequestId: viewModel.parkCameraRequestId,
            cameraBoundsOnLoading: viewModel.cameraBoundsOnLoading,
            annotationSize: annotationSize,
            triangleYOffset: triangleYOffset,
            mapStyle: viewModel.settings.mapStyle.configuration(for: colorScheme),
            lightPreset: viewModel.settings.mapStyle.lightPreset(for: colorScheme),
            ornamentOptions: viewModel.settings.ornamentOptions,
            suspendParkDeselectionWhileInfrastructureSelected: false,
            interestSnapshot: nil,
            parkEventCount: { park in viewModel.parkEventCounts[park.id] ?? 0 },
            infrastructureEventCount: { infrastructure in viewModel.infrastructureEventCounts[infrastructure.id] ?? 0 },
            parkMatchesSelectedSports: viewModel.parkMatchesSelectedSports,
            infrastructureMatchesSelectedSports: viewModel.infrastructureMatchesSelectedSports,
            onInitialMapLoad: performInitialMapLoad,
            onSearchArea: viewModel.fetchParksOnSearch,
            onSelectedParkChange: handleSelectedParkChange,
            onCameraChanged: viewModel.cacheIdleCameraState,
            onMapIdleShouldDeselectPark: viewModel.checkIfSelectedParkCanBeDeselected,
            onParkCameraRequestHandled: viewModel.markParkCameraRequestHandled,
            onDisappearCameraState: viewModel.freezeIdleViewport
        ) { searchThisArea in
            SupabaseMapCanvasOverlay(
                viewModel: viewModel,
                toggleSportFilterButton: $toggleSportFilterButton,
                toggleMapStyleSheet: $toggleMapStyleSheet,
                bottomMargin: bottomMargin,
                switchButtonHeight: switchButtonHeight,
                onSearchThisArea: searchThisArea
            )
        }
        /*
        .sheet(isPresented: $toggleMapStyleSheet) {
            MapStyleSheetContent(isMapStyleButtonPressed: $toggleMapStyleSheet, settings: $viewModel.settings)
                .presentationDetents([.fraction(0.20)])
                .presentationDragIndicator(.visible)
        }
         */
        .sheet(item: $selectedInfrastructure, onDismiss: {
            viewModel.restoreSelectedParkCameraIfNeeded()
            handleActivityDetailsRedirection()
        }) { infrastructure in
            infrastructureSheetContent(for: infrastructure)
        }
        .onAppear {
            Task { await viewModel.fetchEventsForRangeAndSelectedSports() }
        }
        .onChange(of: DateRange(start: viewModel.selectedStartDate, end: viewModel.selectedEndDate)) { _, _ in
            Task { await viewModel.fetchEventsForRangeAndSelectedSports() }
        }
        .onChange(of: viewModel.selectedSports) { _, _ in
            handleSelectedSportsChange()
        }
    }

    @ViewBuilder
    private func infrastructureSheetContent(for infrastructure: SupabaseInfrastructure) -> some View {
        if let park = viewModel.parks.first(where: { $0.id == infrastructure.park_id }) {
            InfrastructureSheetDetails(
                infra: infrastructure,
                parc: park,
                selectedStartDate: $viewModel.selectedStartDate,
                selectedEndDate: $viewModel.selectedEndDate,
                didActivateActivityDetailsView: $showActivityDetails,
                onOpenActivity: onInfrastructureActivitySelected
            )
            .environmentObject(activitiesVM)
            .environmentObject(activityService)
            .environmentObject(appVM)
            .environmentObject(createActivityVM)
            .environmentObject(viewModel)
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        } else {
            EmptyView()
        }
    }
    
    
    private func handleActivityDetailsRedirection() {
        if let activityID = pendingActivityToOpenID {
            pendingActivityToOpenID = nil
            selectedActivityIDForDetails = activityID
            showActivityDetails = true
        }
    }

    private func handleSelectedParkChange(_ selectedParkId: Int32?) async {
        guard let selectedParkId else {
            selectedInfrastructure = nil
            viewModel.clearSelectedParkDetails()
            return
        }

        await viewModel.fetchInfrastructures(for: selectedParkId)
    }

    private func handleSelectedSportsChange() {
        Task {
            await viewModel.fetchEventsForRangeAndSelectedSports()
        }

        let filteredInfrastructures = viewModel.infrastructures.filter(viewModel.infrastructureMatchesSelectedSports)

        if let selectedInfrastructure,
           !viewModel.infrastructureMatchesSelectedSports(selectedInfrastructure) {
            self.selectedInfrastructure = nil
        }

        guard let selectedParkId = viewModel.selectedParkId else { return }
        guard let selectedPark = viewModel.parks.first(where: { $0.id == selectedParkId }) else {
            self.selectedInfrastructure = nil
            viewModel.clearSelectedPark()
            return
        }

        let parkHasMatchingSports = viewModel.parkMatchesSelectedSports(selectedPark)
        let hasLoadedSelectedParkInfrastructures = !viewModel.infrastructures.isEmpty &&
            viewModel.infrastructures.allSatisfy { $0.park_id == selectedParkId }
        let parkHasVisibleInfrastructures = hasLoadedSelectedParkInfrastructures ? !filteredInfrastructures.isEmpty : parkHasMatchingSports

        guard parkHasVisibleInfrastructures else {
            self.selectedInfrastructure = nil
            viewModel.clearSelectedPark()
            return
        }
    }

    private func performInitialMapLoad() async {
        do {
            try await LocalizationManager.shared.verifyAuthorization()
            let location = try await LocalizationManager.shared.currentLocation
            await viewModel.fetchParksOnFirstMapLoadIfNeeded(currentLocation: location)
        } catch {
            print(error)
        }
    }
}

#Preview {
    SupabaseMap(bottomMargin: 24, switchButtonHeight: 45)
        .withPreviewDependencies([.activityService])
        .environmentObject(SupabaseMapVM(activityService: PreviewDependencies.activityService))
}
