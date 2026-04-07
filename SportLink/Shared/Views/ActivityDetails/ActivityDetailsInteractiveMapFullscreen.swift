//
//  ActivityDetailsInteractiveMapFullscreen.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-06.
//

import SwiftUI
import CoreLocation
import UIKit
@_spi(Experimental) import MapboxMaps

struct ActivityDetailsInteractiveMapFullscreen: View {
    @Binding var showInteractiveMapFullscreen: Bool
    private let infraCoordinates: CLLocationCoordinate2D
    private let sport: Sport
    private let parkName: String
    
    @State private var viewport: Viewport
    @State private var locationModel = LocationDataModel.createCore()
    @State private var hasConfiguredInitialViewport = false
    
    init(showInteractiveMapFullscreen: Binding<Bool>, activity: Activity, activitiesVM: ActivityDetailsVM) {
        let coordinates = CLLocationCoordinate2D(latitude: activity.location.latitude, longitude: activity.location.longitude)
        let sport = Sport.fromJSONName(activity.sport)
        
        _showInteractiveMapFullscreen = showInteractiveMapFullscreen
        self.infraCoordinates = coordinates
        self.sport = sport
        self.parkName = activity.location.parkName

        _viewport = State(initialValue: .camera(
            center: coordinates,
            zoom: 15,
            bearing: 0,
            pitch: 0
        ))
    }

    var body: some View {
        MapReader { reader in
            Map(viewport: $viewport) {
                StyleProjection(name: .mercator)
                Puck2D(bearing: .heading)
                    .showsAccuracyRing(true)

                MapViewAnnotation(coordinate: infraCoordinates) {
                    VStack(spacing: 8) {
                        Text(parkName)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.primary)
                            .padding(.vertical, 6)
                            .padding(.horizontal, 8)
                            .background(.regularMaterial, in: .capsule)
                        
                        InfrastructureViewAnnotation(
                            sportName: sport.jsonDecodingName,
                            eventsCount: 0,
                            shapeScale: 36,
                            triangleYOffset: 16,
                            isSelected: false,
                            action: {}
                        )
                    }
                }
                .variableAnchors([
                    ViewAnnotationAnchorConfig(anchor: .bottom)
                ])
            }
            .mapStyle(.outdoors)
            .locationDataModel(locationModel)
            .ornamentOptions(OrnamentOptions(
                scaleBar: ScaleBarViewOptions(visibility: .hidden),
                compass: CompassViewOptions(visibility: .hidden),
                logo: LogoViewOptions(position: .bottomLeading, margins: CGPoint(x: 5, y: 5)),
                attributionButton: AttributionButtonOptions(position: .bottomLeading, margins: CGPoint(x: 90, y: 5), tintColor: UIColor(white: 0.4, alpha: 1))
            ))
            .onStyleLoaded { _ in
                Task {
                    await configureInitialViewport(mapboxMap: reader.map)
                }
            }
            .ignoresSafeArea()
            .overlay(alignment: .topTrailing) {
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

    @MainActor
    private func configureInitialViewport(mapboxMap: MapboxMap?) async {
        guard !hasConfiguredInitialViewport else { return }
        guard let mapboxMap else { return }

        do {
            try await LocalizationManager.shared.verifyAuthorization()
        } catch {
            print(error)
        }

        let userCoordinate = await resolvedUserCoordinate()
        let camera: CameraOptions

        if let userCoordinate {
            camera = mapboxMap.camera(
                for: [userCoordinate, infraCoordinates],
                padding: UIEdgeInsets(top: 120, left: 48, bottom: 120, right: 48),
                bearing: nil,
                pitch: nil
            )
        } else {
            camera = CameraOptions(
                center: infraCoordinates,
                zoom: 15,
                bearing: 0,
                pitch: 0
            )
        }

        hasConfiguredInitialViewport = true

        withViewportAnimation(.easeInOut(duration: 0.8)) {
            viewport = .camera(
                center: camera.center,
                zoom: camera.zoom,
                bearing: camera.bearing,
                pitch: camera.pitch
            )
        }
    }

    private func resolvedUserCoordinate() async -> CLLocationCoordinate2D? {
        if let coordinate = LocalizationManager.shared.location?.coordinate {
            return coordinate
        }

        do {
            return try await LocalizationManager.shared.currentLocation.coordinate
        } catch {
            return nil
        }
    }
}

#Preview {
    ActivityDetailsInteractiveMapFullscreen(
        showInteractiveMapFullscreen: .constant(true),
        activity: Activity.mockSamples[0],
        activitiesVM: ActivityDetailsVM(
            session: PreviewDependencies.userSession,
            activityService: PreviewDependencies.activityService
        )
    )
}
