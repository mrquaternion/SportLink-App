//
//  ActivityInterestSnapshotControllerRepresentable.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-08-17.
//

import UIKit
import MapboxMaps
import SwiftUI

struct ActivityInterestSnapshotControllerRepresentable: UIViewControllerRepresentable {
    
    @Environment(\.colorScheme) var colorScheme
    
    let center: CLLocationCoordinate2D
    let edge: CLLocationCoordinate2D
    let tag: RadiusChoice
    let onSnapshotLoaded: () -> Void
    
    init(
        center: CLLocationCoordinate2D,
        edge: CLLocationCoordinate2D,
        tag: RadiusChoice,
        onSnapshotLoaded: @escaping () -> Void = {}
    ) {
        self.center = center
        self.edge = edge
        self.tag = tag
        self.onSnapshotLoaded = onSnapshotLoaded
    }
    
    func makeUIViewController(context: Context) -> ActivityInterestSnapshotController {
        let controller = ActivityInterestSnapshotController(
            center: center,
            edge: edge,
            tag: tag,
            colorScheme: colorScheme,
            onSnapshotLoaded: onSnapshotLoaded
        )
        return controller
    }
    
    func updateUIViewController(_ uiViewController: ActivityInterestSnapshotController, context: Context) {
        uiViewController.onSnapshotLoaded = onSnapshotLoaded
        uiViewController.updateSnapshotter(colorScheme: colorScheme)
    }
}

final class ActivityInterestSnapshotController: UIViewController {
    private var snapshotter: Snapshotter!
    private var snapshotView: UIImageView!
    private var hasStartedSnapshot = false
    private var cancelables = Set<AnyCancelable>()
    
    let center: CLLocationCoordinate2D
    let edge: CLLocationCoordinate2D
    let tag: RadiusChoice
    private var colorScheme: ColorScheme
    var onSnapshotLoaded: () -> Void
    
    init(
        center: CLLocationCoordinate2D,
        edge: CLLocationCoordinate2D,
        tag: RadiusChoice,
        colorScheme: ColorScheme,
        onSnapshotLoaded: @escaping () -> Void
    ) {
        self.center = center
        self.edge = edge
        self.tag = tag
        self.colorScheme = colorScheme
        self.onSnapshotLoaded = onSnapshotLoaded
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        snapshotView = UIImageView(frame: CGRect.zero)
        snapshotView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(snapshotView)
        
        NSLayoutConstraint.activate([
            snapshotView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            snapshotView.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }
    
    override func viewDidLayoutSubviews() {
        super .viewDidLayoutSubviews()
        guard !hasStartedSnapshot, view.bounds.width > 0, view.bounds.height > 0 else { return }
        hasStartedSnapshot = true
        configureSnapshotter()
    }
    
    private func configureSnapshotter() {
        let options = MapSnapshotOptions(
            size: CGSize(width: view.bounds.width, height: view.bounds.height),
            pixelRatio: view.traitCollection.displayScale,
            showsLogo: false,
            showsAttribution: false
        )
        snapshotter = Snapshotter(options: options)
        snapshotter.load(
            mapStyle: .standard(
                lightPreset: colorScheme == .light ? .day : .dusk,
                showPointOfInterestLabels: false
            )
        )
        snapshotter.setCamera(to: CameraOptions(center: self.center, zoom: tag.zoomLevel - 1))
        
        snapshotter.onStyleLoaded.observeNext { [weak self] _ in
            self?.startSnapshot()
        }.store(in: &cancelables)
    }
    
    func updateSnapshotter(colorScheme: ColorScheme) {
        self.colorScheme = colorScheme
        guard snapshotter != nil else { return }

        snapshotter.onStyleLoaded.observeNext { [weak self] _ in
            self?.startSnapshot()
        }.store(in: &cancelables)
    }
    
    private func startSnapshot() {
        snapshotter.start { [weak self] overlayHandler in
            guard let self else { return }
            let context = overlayHandler.context
            
            let centerToContext = overlayHandler.pointForCoordinate(self.center)
            let edgeToContext = overlayHandler.pointForCoordinate(self.edge)
            
            let dx = edgeToContext.x - centerToContext.x
            let dy = edgeToContext.y - centerToContext.y
            let hypotenuse = sqrt(pow(dx, 2) + pow(dy, 2))
            var textAngle = atan2(dy, dx)
            if textAngle > .pi / 2 {
                textAngle -= .pi
            } else if textAngle < -.pi / 2 {
                textAngle += .pi
            }
            let midpoint = CGPoint(
                x: (centerToContext.x + edgeToContext.x) / 2,
                y: (centerToContext.y + edgeToContext.y) / 2
            )
            var lineNormal = CGPoint(x: -dy / hypotenuse, y: dx / hypotenuse)
            if lineNormal.y > 0 {
                lineNormal.x *= -1
                lineNormal.y *= -1
            }
            
            // zone radius
            context.saveGState()
            context.setStrokeColor(UIColor.systemGray.withAlphaComponent(0.8).cgColor)
            context.setFillColor(UIColor.systemGray.withAlphaComponent(0.2).cgColor)
            context.setLineWidth(2)
            
            context.addArc(
                center: centerToContext,
                radius: hypotenuse,
                startAngle: 0,
                endAngle: 2 * .pi,
                clockwise: true
            )
            context.drawPath(using: .fillStroke)
            context.restoreGState()
            
            // distance line
            context.saveGState()
            let lineColor: UIColor = self.colorScheme == .dark ? .white : .darkGray
            context.setStrokeColor(lineColor.cgColor)
            context.setLineWidth(2.5)
            context.setLineCap(.round)
            context.setLineDash(phase: 1, lengths: [4, 7])
            context.move(to: centerToContext)
            context.addLine(to: edgeToContext)
            context.drawPath(using: .stroke)
            context.restoreGState()
            
            // center
            context.saveGState()
            context.setFillColor(lineColor.cgColor)
            context.setLineWidth(2)
            
            context.addArc(
                center: centerToContext,
                radius: 4,
                startAngle: 0,
                endAngle: 2 * .pi,
                clockwise: true
            )
            context.drawPath(using: .fill)
            context.restoreGState()
            
            // text
            context.saveGState()
            let font = UIFont.systemFont(ofSize: 14, weight: .semibold)
            let string = NSAttributedString(
                string: tag.displayName,
                attributes: [
                    NSAttributedString.Key.font: font,
                    NSAttributedString.Key.foregroundColor: lineColor
                ]
            )
            let size = string.size()
            let labelOffset = size.height / 2 + 4
            let labelPosition = CGPoint(
                x: midpoint.x + lineNormal.x * labelOffset,
                y: midpoint.y + lineNormal.y * labelOffset
            )
            context.translateBy(x: labelPosition.x, y: labelPosition.y)
            context.rotate(by: textAngle)
            string.draw(at: CGPoint(x: -size.width / 2, y: -size.height / 2))
            context.restoreGState()
            
        } completion: { [weak self] result in
            switch result {
            case .success(let image):
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.snapshotView.image = image
                    self.onSnapshotLoaded()
                }
            case .failure(let error):
                print("Error generating snapshot: \(error)")
            }
        }
    }
}

extension SIMD2<Double> {
    func toCLLocationCoordinate() -> CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: self.y, longitude: self.x)
    }
}
