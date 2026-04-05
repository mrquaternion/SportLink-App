//
//  InfrastructureSelectionMapView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-04.
//

import SwiftUI
@_spi(Experimental) import MapboxMaps

struct InfrastructureSelectionMapView: View {
    @EnvironmentObject var viewModel: CreateActivityVM
    
    @State var locationModel = LocationDataModel.createCore()
    
    private let controlButtonHeight: CGFloat = 45
    private let annotationSize: CGFloat = 32
    private let triangleYOffset: CGFloat = 14
    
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
            selectedInfrastructure: Binding(
                get: { viewModel.selectedInfrastructure },
                set: { viewModel.selectedInfrastructure = $0 }
            ),
            parks: viewModel.parks,
            infrastructures: viewModel.infrastructures,
            parkCameraRequestId: viewModel.parkCameraRequestId,
            cameraBoundsOnLoading: viewModel.cameraBoundsOnLoading,
            annotationSize: annotationSize,
            triangleYOffset: triangleYOffset,
            mapStyle: .outdoors,
            ornamentOptions: OrnamentOptions(
                scaleBar: ScaleBarViewOptions(visibility: .hidden),
                compass: CompassViewOptions(visibility: .hidden),
                logo: LogoViewOptions(position: .bottomLeading, margins: CGPoint(x: 5, y: 5)),
                attributionButton: AttributionButtonOptions(position: .bottomLeading, margins: CGPoint(x: 90, y: 5), tintColor: UIColor(white: 0.4, alpha: 1))
            ),
            suspendParkDeselectionWhileInfrastructureSelected: true,
            parkEventCount: { _ in 0 },
            infrastructureEventCount: { _ in 0 },
            parkMatchesSelectedSports: viewModel.parkMatchesSelectedSports,
            infrastructureMatchesSelectedSports: viewModel.infrastructureMatchesSelectedSports,
            onInitialMapLoad: performInitialMapLoad,
            onSearchArea: viewModel.fetchParksOnSearch,
            onSelectedParkChange: handleSelectedParkChange,
            onCameraChanged: viewModel.cacheIdleCameraState,
            onMapIdleShouldDeselectPark: viewModel.checkIfSelectedParkCanBeDeselected,
            onParkCameraRequestHandled: viewModel.markParkCameraRequestHandled,
            onDisappearCameraState: nil
        ) { searchThisArea in
            VStack {
                SearchThisAreaButton(
                    isLoading: $viewModel.isLoadingParks,
                    height: controlButtonHeight,
                    action: searchThisArea
                )
                Spacer()
                HStack {
                    Spacer()
                    LocateMeButton(
                        viewport: Binding(
                            get: { viewModel.viewport },
                            set: { viewModel.viewport = $0 }
                        ),
                        height: controlButtonHeight
                    )
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 12)
        }
    }
    
    private func performInitialMapLoad() async {
        if await viewModel.prepareInjectedSelectionIfNeeded() {
            return
        }

        do {
            try await LocalizationManager.shared.verifyAuthorization()
            let location = try await LocalizationManager.shared.currentLocation
            await viewModel.fetchParksOnFirstMapLoadIfNeeded(currentLocation: location)
        } catch {
            print(error)
        }
    }
    
    private func handleSelectedParkChange(_ selectedParkId: Int32?) async {
        guard let selectedParkId else {
            viewModel.selectedInfrastructure = nil
            viewModel.clearSelectedParkDetails()
            return
        }

        if viewModel.selectedInfrastructure?.park_id != selectedParkId {
            viewModel.selectedInfrastructure = nil
        }

        await viewModel.fetchInfrastructures(for: selectedParkId)
    }
}

#Preview {
    InfrastructureSelectionMapView()
        .environmentObject(CreateActivityVM(activityService: PreviewDependencies.activityService))
}
