//
//  MapSnapshotGenerator.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-03-29.
//

import UIKit
import MapboxMaps

@MainActor
class MapSnapshotGenerator {
    static private let defaultPreviewZoom: CGFloat = 14.5
    static private let previewWidthPx: CGFloat = 1200
    static private let previewHeightPx: CGFloat = 600
    static private let fallbackPreviewCenter = CLLocationCoordinate2D(latitude: 45.5019, longitude: -73.5674)
    static private let previewMarkerVerticalOffset: CGFloat = 34
    static private let previewMarkerInnerRadius: CGFloat = 18
    static private let previewMarkerCenterRadius: CGFloat = 7
    static private let previewMarkerPointerInnerHalfWidth: CGFloat = 7
    static private let previewMarkerPointerInnerTopOffset: CGFloat = 10
    static private let previewMarkerPointerInnerTipOffset: CGFloat = 4
    static private let previewUserMarkerOuterRadius: CGFloat = 14
    static private let previewUserMarkerInnerRadius: CGFloat = 10
    
    static func generateSnapshot(
        infrastructurePoint: CLLocationCoordinate2D,
        mapStyle: MapStyle = .outdoors
    ) async -> UIImage? {
        let userCoordinate = LocalizationManager.shared.location?.coordinate

        return await generateSnapshot(
            cameraProvider: { snapshotter in
                if let userCoordinate {
                    return snapshotter.camera(
                        for: [userCoordinate, infrastructurePoint],
                        padding: UIEdgeInsets(top: 56, left: 32, bottom: 40, right: 32),
                        bearing: nil,
                        pitch: nil
                    )
                }

                return CameraOptions(
                    center: infrastructurePoint,
                    zoom: defaultPreviewZoom,
                    bearing: 0,
                    pitch: 0
                )
            },
            overlayHandler: { overlay in
                if let userCoordinate {
                    let userScreen = overlay.pointForCoordinate(userCoordinate)
                    drawUserMarker(
                        context: overlay.context,
                        center: CGPoint(x: userScreen.x, y: userScreen.y)
                    )
                }

                let infraScreen = overlay.pointForCoordinate(infrastructurePoint)
                drawInfrastructureMarker(center: CGPoint(x: infraScreen.x, y: infraScreen.y))
            },
            mapStyle: mapStyle
        )
    }

    static func generateDefaultSnapshot(
        mapStyle: MapStyle = .outdoors
    ) async -> UIImage? {
        let userCoordinate = LocalizationManager.shared.location?.coordinate
        let center = userCoordinate ?? fallbackPreviewCenter

        return await generateSnapshot(
            cameraProvider: { _ in
                CameraOptions(
                    center: center,
                    zoom: defaultPreviewZoom,
                    bearing: 0,
                    pitch: 0
                )
            },
            overlayHandler: { overlay in
                guard let userCoordinate else { return }

                let userScreen = overlay.pointForCoordinate(userCoordinate)
                drawUserMarker(
                    context: overlay.context,
                    center: CGPoint(x: userScreen.x, y: userScreen.y)
                )
            },
            mapStyle: mapStyle
        )
    }

    private static func generateSnapshot(
        cameraProvider: @escaping (Snapshotter) -> CameraOptions,
        overlayHandler: @escaping (SnapshotOverlay) -> Void,
        mapStyle: MapStyle
    ) async -> UIImage? {
        let scale = UIScreen.main.scale
        let options = MapSnapshotOptions(
            size: CGSize(width: previewWidthPx / scale, height: previewHeightPx / scale),
            pixelRatio: scale,
            showsLogo: false,
            showsAttribution: false
        )

        let snapshotter = Snapshotter(options: options)

        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                var resumed = false
                let camera = cameraProvider(snapshotter)

                snapshotter.setCamera(to: camera)

                snapshotter.load(mapStyle: mapStyle) { error in
                    guard !resumed else { return }

                    guard error == nil else {
                        resumed = true
                        continuation.resume(returning: nil)
                        return
                    }

                    snapshotter.start(overlayHandler: overlayHandler, completion: { result in
                        guard !resumed else { return }
                        resumed = true
                        switch result {
                        case .success(let image):
                            continuation.resume(returning: image)
                        case .failure:
                            continuation.resume(returning: nil)
                        }
                    })
                }
            }
        } onCancel: {
            snapshotter.cancel()
        }
    }
    
    private static func drawInfrastructureMarker(center: CGPoint) {
        guard let image = UIImage(named: "center-pin") else { return }
        
        let height: CGFloat = 40
        let aspectRatio = image.size.width / image.size.height
        let width = height * aspectRatio
        
        let rect = CGRect(
            x: center.x - width / 2,
            y: center.y - height,
            width: width,
            height: height
        )
        
        image.draw(in: rect)
    }

    private static func drawUserMarker(context: CGContext, center: CGPoint) {
        context.setFillColor(UIColor.white.cgColor)
        context.fillEllipse(in: CGRect(
            x: center.x - previewUserMarkerOuterRadius,
            y: center.y - previewUserMarkerOuterRadius,
            width: previewUserMarkerOuterRadius * 2,
            height: previewUserMarkerOuterRadius * 2
        ))

        context.setFillColor(UIColor(hex: 0x1E88E5).cgColor)
        context.fillEllipse(in: CGRect(
            x: center.x - previewUserMarkerInnerRadius,
            y: center.y - previewUserMarkerInnerRadius,
            width: previewUserMarkerInnerRadius * 2,
            height: previewUserMarkerInnerRadius * 2
        ))
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red:   CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue:  CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
