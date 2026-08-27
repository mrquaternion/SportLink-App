//
//  ParkInfrastructureMapCanvas.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-03-29.
//

import SwiftUI
import CoreLocation
@_spi(Experimental) import MapboxMaps

struct ParkInfrastructureMapCanvas<Overlay: View>: View {
    @Binding var viewport: Viewport
    @Binding var locationModel: LocationDataModel
    @Binding var selectedParkId: Int32?
    @Binding var selectedInfrastructure: SupabaseInfrastructure?

    let parks: [SupabasePark]
    let infrastructures: [SupabaseInfrastructure]
    let parkCameraRequestId: Int
    let cameraBoundsOnLoading: CoordinateBounds?

    let annotationSize: CGFloat
    let triangleYOffset: CGFloat
    let mapStyle: MapStyle
    let lightPreset: StandardLightPreset?
    let ornamentOptions: OrnamentOptions
    let suspendParkDeselectionWhileInfrastructureSelected: Bool
    let interestSnapshot: ActivityInterestSnapshot?

    let parkEventCount: (SupabasePark) -> Int
    let infrastructureEventCount: (SupabaseInfrastructure) -> Int
    let parkMatchesSelectedSports: (SupabasePark) -> Bool
    let infrastructureMatchesSelectedSports: (SupabaseInfrastructure) -> Bool

    let onInitialMapLoad: () async -> Void
    let onSearchArea: (CoordinateBounds?) async -> Void
    let onSelectedParkChange: (Int32?) async -> Void
    let onCameraChanged: (CameraState) -> Void
    let onMapIdleShouldDeselectPark: (CoordinateBounds?) -> Bool
    let onParkCameraRequestHandled: (Int) -> Void
    let onDisappearCameraState: ((CameraState?) -> Void)?

    @ViewBuilder let overlayContent: (_ searchThisArea: @escaping () -> Void) -> Overlay

    private var parksToDisplay: [SupabasePark] {
        let filtered = parks.filter(parkMatchesSelectedSports)
        return filtered.filter { $0.id != selectedParkId }
    }

    private var filteredInfrastructures: [SupabaseInfrastructure] {
        infrastructures.filter(infrastructureMatchesSelectedSports)
    }

    private var selectedParkPolygon: Polygon? {
        parks.first { $0.id == selectedParkId }?.geom.value.asPolygonOrNull()
    }

    var body: some View {
        MapReader { reader in
            GeometryReader { geometry in
                let searchThisArea: () -> Void = {
                    Task {
                        let bounds = reader.map?.coordinateBounds(
                            for: CGRect(origin: .zero, size: geometry.size)
                        )
                        await onSearchArea(bounds)
                    }
                }

                Map(viewport: $viewport) {
                    StyleProjection(name: .mercator)
                    Puck2D(bearing: .heading)
                        .showsAccuracyRing(true)

                    ForEvery(parksToDisplay, id: \.id) { park in
                        MapViewAnnotation(coordinate: park.center.value.coordinates) {
                            ParkViewAnnotation(
                                text: park.name,
                                eventsCount: parkEventCount(park),
                                shapeScale: annotationSize,
                                triangleYOffset: triangleYOffset,
                                isSelected: selectedParkId == park.id
                            ) {
                                selectedParkId = park.id
                            }
                        }
                        .allowOverlapWithPuck(true)
                        .variableAnchors([
                            ViewAnnotationAnchorConfig(
                                anchor: .bottomLeft,
                                offsetX: -(annotationSize / 2),
                                offsetY: triangleYOffset / 2
                            )
                        ])
                    }

                    if let selectedParkPolygon {
                        PolygonAnnotation(polygon: selectedParkPolygon)
                            .fillColor(.defaultColourPrimary)
                            .fillOpacity(0.2)
                            .fillOutlineColor(.defaultColourPrimary)

                        if selectedParkPolygon.coordinates.count == 1 {
                            PolylineAnnotation(lineCoordinates: selectedParkPolygon.coordinates[0])
                                .lineColor(.defaultColourPrimary)
                        }
                    }

                    ForEvery(filteredInfrastructures, id: \.id) { infrastructure in
                        MapViewAnnotation(coordinate: infrastructure.center.value.coordinates) {
                            InfrastructureViewAnnotation(
                                sportName: infrastructure.sport,
                                eventsCount: infrastructureEventCount(infrastructure),
                                shapeScale: annotationSize,
                                triangleYOffset: triangleYOffset,
                                isSelected: selectedInfrastructure?.id == infrastructure.id
                            ) {
                                selectedInfrastructure = infrastructure
                            }
                        }
                        .allowOverlapWithPuck(true)
                        .priority(selectedInfrastructure?.id == infrastructure.id ? 999 : 0)
                        .variableAnchors([
                            ViewAnnotationAnchorConfig(anchor: .bottom, offsetY: triangleYOffset / 2)
                        ])
                    }
                    
                    if let interestSnapshot {
                        PointAnnotation(coordinate: interestSnapshot.center)
                            .image(.init(image: UIImage(named: "center-pin")!, name: "center-pin"))
                            .iconAnchor(.bottom)
                        
                        PolygonAnnotation(
                            polygon: Polygon(
                                center: interestSnapshot.center,
                                radius: LocationDistance(interestSnapshot.radius * 1000),
                                vertices: 100
                            )
                        )
                        .fillColor(UIColor.gray.withAlphaComponent(0.2))
                    }
                }
                .mapStyle(mapStyle)
                .locationDataModel(locationModel)
                .ornamentOptions(ornamentOptions)
                .onCameraChanged { event in
                    onCameraChanged(event.cameraState)
                }
                .onStyleLoaded { _ in
                    guard let mapboxMap = reader.map else { return }
                    applyVirginBasemap(mapboxMap: mapboxMap, lightPreset: lightPreset)
                    removeUnwantedLayers(mapboxMap: mapboxMap)
                }
                .onMapIdle { _ in
                    guard !(suspendParkDeselectionWhileInfrastructureSelected && selectedInfrastructure != nil) else {
                        return
                    }

                    let currentBounds = reader.map?.coordinateBounds(
                        for: CGRect(origin: .zero, size: geometry.size)
                    )

                    if onMapIdleShouldDeselectPark(currentBounds) {
                        selectedInfrastructure = nil
                    }
                }
                .onChange(of: lightPreset) { _, lightPreset in
                    guard let mapboxMap = reader.map else { return }
                    applyVirginBasemap(mapboxMap: mapboxMap, lightPreset: lightPreset)
                }
                .ignoresSafeArea()
                .overlay { overlayContent(searchThisArea) }
                .task { await onInitialMapLoad() }
                .onChange(of: selectedParkId) { _, nextSelectedParkId in
                    Task {
                        await onSelectedParkChange(nextSelectedParkId)
                    }
                }
                .onChange(of: selectedInfrastructure) { _, infrastructure in
                    focusSelectedInfrastructure(infrastructure)
                }
                .onChange(of: parkCameraRequestId) { _, requestId in
                    handleParkCameraRequestChange(requestId, mapboxMap: reader.map)
                }
                .onDisappear { onDisappearCameraState?(reader.map?.cameraState) }
            }
        }
    }

    private func focusSelectedInfrastructure(_ infrastructure: SupabaseInfrastructure?) {
        guard let infrastructure else { return }

        let focusedCenter = LocationCoordinate2D(
            latitude: infrastructure.center.value.coordinates.latitude - 0.00025,
            longitude: infrastructure.center.value.coordinates.longitude
        )

        withViewportAnimation(.easeInOut(duration: 0.3)) {
            viewport = .camera(
                center: focusedCenter,
                zoom: 17,
                bearing: 0,
                pitch: 0
            )
        }
    }

    private func handleParkCameraRequestChange(_ requestId: Int, mapboxMap: MapboxMap?) {
        guard requestId != 0 else { return }
        guard let bounds = cameraBoundsOnLoading else { return }
        guard let mapboxMap else { return }

        onParkCameraRequestHandled(requestId)

        let coordinates = [
            CLLocationCoordinate2D(latitude: bounds.north, longitude: bounds.west),
            CLLocationCoordinate2D(latitude: bounds.north, longitude: bounds.east),
            CLLocationCoordinate2D(latitude: bounds.south, longitude: bounds.east),
            CLLocationCoordinate2D(latitude: bounds.south, longitude: bounds.west)
        ]

        let camera = mapboxMap.camera(
            for: coordinates,
            padding: UIEdgeInsets(top: 100, left: 50, bottom: 100, right: 50),
            bearing: nil,
            pitch: nil
        )

        withViewportAnimation(.easeInOut(duration: 1.2)) {
            viewport = .camera(
                center: camera.center,
                zoom: camera.zoom,
                bearing: camera.bearing,
                pitch: camera.pitch
            )
        }
    }
}

extension ParkInfrastructureMapCanvas where Overlay == EmptyView {
    init(
        viewport: Binding<Viewport>,
        locationModel: Binding<LocationDataModel>,
        selectedParkId: Binding<Int32?>,
        selectedInfrastructure: Binding<SupabaseInfrastructure?>,
        parks: [SupabasePark],
        infrastructures: [SupabaseInfrastructure],
        parkCameraRequestId: Int,
        cameraBoundsOnLoading: CoordinateBounds?,
        annotationSize: CGFloat,
        triangleYOffset: CGFloat,
        mapStyle: MapStyle,
        lightPreset: StandardLightPreset? = nil,
        ornamentOptions: OrnamentOptions,
        suspendParkDeselectionWhileInfrastructureSelected: Bool,
        interestSnapshot: ActivityInterestSnapshot? = nil,
        parkEventCount: @escaping (SupabasePark) -> Int,
        infrastructureEventCount: @escaping (SupabaseInfrastructure) -> Int,
        parkMatchesSelectedSports: @escaping (SupabasePark) -> Bool,
        infrastructureMatchesSelectedSports: @escaping (SupabaseInfrastructure) -> Bool,
        onInitialMapLoad: @escaping () async -> Void,
        onSearchArea: @escaping (CoordinateBounds?) async -> Void,
        onSelectedParkChange: @escaping (Int32?) async -> Void,
        onCameraChanged: @escaping (CameraState) -> Void,
        onMapIdleShouldDeselectPark: @escaping (CoordinateBounds?) -> Bool,
        onParkCameraRequestHandled: @escaping (Int) -> Void,
        onDisappearCameraState: ((CameraState?) -> Void)? = nil
    ) {
        self.init(
            viewport: viewport,
            locationModel: locationModel,
            selectedParkId: selectedParkId,
            selectedInfrastructure: selectedInfrastructure,
            parks: parks,
            infrastructures: infrastructures,
            parkCameraRequestId: parkCameraRequestId,
            cameraBoundsOnLoading: cameraBoundsOnLoading,
            annotationSize: annotationSize,
            triangleYOffset: triangleYOffset,
            mapStyle: mapStyle,
            lightPreset: lightPreset,
            ornamentOptions: ornamentOptions,
            suspendParkDeselectionWhileInfrastructureSelected: suspendParkDeselectionWhileInfrastructureSelected,
            interestSnapshot: interestSnapshot,
            parkEventCount: parkEventCount,
            infrastructureEventCount: infrastructureEventCount,
            parkMatchesSelectedSports: parkMatchesSelectedSports,
            infrastructureMatchesSelectedSports: infrastructureMatchesSelectedSports,
            onInitialMapLoad: onInitialMapLoad,
            onSearchArea: onSearchArea,
            onSelectedParkChange: onSelectedParkChange,
            onCameraChanged: onCameraChanged,
            onMapIdleShouldDeselectPark: onMapIdleShouldDeselectPark,
            onParkCameraRequestHandled: onParkCameraRequestHandled,
            onDisappearCameraState: onDisappearCameraState
        ) { _ in
            EmptyView()
        }
    }
}
