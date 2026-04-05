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
    
    static func generateSnapshot(infrastructurePoint: CLLocationCoordinate2D) async -> UIImage? {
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
                drawInfrastructureMarker(
                    context: overlay.context,
                    center: CGPoint(x: infraScreen.x, y: infraScreen.y)
                )
            }
        )
    }

    static func generateDefaultSnapshot() async -> UIImage? {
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
            }
        )
    }

    private static func generateSnapshot(
        cameraProvider: @escaping (Snapshotter) -> CameraOptions,
        overlayHandler: @escaping (SnapshotOverlay) -> Void
    ) async -> UIImage? {
        let scale = UIScreen.main.scale
        let options = MapSnapshotOptions(
            size: CGSize(width: previewWidthPx / scale, height: previewHeightPx / scale),
            pixelRatio: scale
        )

        let snapshotter = Snapshotter(options: options)

        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                snapshotter.styleURI = .outdoors

                var resumed = false
                let camera = cameraProvider(snapshotter)

                snapshotter.setCamera(to: camera)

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
        } onCancel: {
            snapshotter.cancel()
        }
    }
    
    private static func drawInfrastructureMarker(context: CGContext, center: CGPoint) {
        let tipY = center.y
        let circleCenterY = center.y - previewMarkerVerticalOffset

        // Inner pointer
        let innerPointer = UIBezierPath()
        innerPointer.move(to: CGPoint(x: center.x - previewMarkerPointerInnerHalfWidth, y: circleCenterY + previewMarkerPointerInnerTopOffset))
        innerPointer.addLine(to: CGPoint(x: center.x, y: tipY - previewMarkerPointerInnerTipOffset))
        innerPointer.addLine(to: CGPoint(x: center.x + previewMarkerPointerInnerHalfWidth, y: circleCenterY + previewMarkerPointerInnerTopOffset))
        innerPointer.close()

        context.setFillColor(UIColor(hex: 0xFF5A5F).cgColor)
        context.addPath(innerPointer.cgPath)
        context.fillPath()
        context.fillEllipse(in: CGRect(
            x: center.x - previewMarkerInnerRadius,
            y: circleCenterY - previewMarkerInnerRadius,
            width: previewMarkerInnerRadius * 2,
            height: previewMarkerInnerRadius * 2
        ))

        context.setFillColor(UIColor.white.cgColor)
        context.fillEllipse(in: CGRect(
            x: center.x - previewMarkerCenterRadius,
            y: circleCenterY - previewMarkerCenterRadius,
            width: previewMarkerCenterRadius * 2,
            height: previewMarkerCenterRadius * 2
        ))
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
