//
//  PastActivitySnapshotControllerRepresentable.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-08-23.
//

import SwiftUI
import MapboxMaps

struct PastActivitySnapshotControllerRepresentable: UIViewControllerRepresentable {
    @Environment(\.colorScheme) var colorScheme
    
    let center: CLLocationCoordinate2D
    var polygon: [CLLocationCoordinate2D]
    let onSnapshotLoaded: () -> Void
    
    init(
        center: CLLocationCoordinate2D,
        polygon: [CLLocationCoordinate2D],
        onSnapshotLoaded: @escaping () -> Void = {}
    ) {
        self.center = center
        self.polygon = polygon
        self.onSnapshotLoaded = onSnapshotLoaded
    }
    
    func makeUIViewController(context: Context) -> PastActivitySnapshotController {
        PastActivitySnapshotController(
            center: center,
            polygon: polygon,
            colorScheme: colorScheme,
            onSnapshotLoaded: onSnapshotLoaded
        )
    }
    
    func updateUIViewController(_ uiViewController: PastActivitySnapshotController, context: Context) {
        uiViewController.onSnapshotLoaded = onSnapshotLoaded
        uiViewController.updateSnapshotter(polygon: polygon, colorScheme: colorScheme)
    }
}

final class PastActivitySnapshotController: UIViewController {
    private var snapshotter: Snapshotter!
    private var snapshotView: UIImageView!
    private var hasStartedSnapshot = false
    private var cancelables = Set<AnyCancelable>()
    private var isStyleLoaded = false
    
    let center: CLLocationCoordinate2D
    var polygon: [CLLocationCoordinate2D]
    var colorScheme: ColorScheme
    var onSnapshotLoaded: () -> Void
    
    init(
        center: CLLocationCoordinate2D,
        polygon: [CLLocationCoordinate2D],
        colorScheme: ColorScheme,
        onSnapshotLoaded: @escaping () -> Void
    ) {
        self.center = center
        self.polygon = polygon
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
}

extension PastActivitySnapshotController {
    func updateSnapshotter(polygon: [CLLocationCoordinate2D], colorScheme: ColorScheme) {
        self.colorScheme = colorScheme
        self.polygon = polygon
        
        guard snapshotter != nil, isStyleLoaded else { return }
        startSnapshot()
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
                theme: .faded,
                lightPreset: colorScheme == .light ? .dawn : .dusk,
                showPointOfInterestLabels: false,
                showPlaceLabels: false,
                showRoadLabels: false
            )
        )
        snapshotter.setCamera(to: CameraOptions(
            center: self.center,
            padding: .zero,
            zoom: 17,
            bearing: 0,
            pitch: 60
        ))
        
        snapshotter.onStyleLoaded.observeNext { [weak self] _ in
            guard let self else { return }
            self.isStyleLoaded = true
            self.startSnapshot()
        }.store(in: &cancelables)
    }
    
    private func startSnapshot() {
        snapshotter.start { [weak self] overlayHandler in
            guard let self else { return }
            
            Self.drawPolygon(self.polygon, using: overlayHandler)
            Self.drawPin(self.center, using: overlayHandler)
            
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
    
    private static func drawPin(
        _ center: CLLocationCoordinate2D,
        using overlayHandler: SnapshotOverlay
    ) {
        let point = overlayHandler.pointForCoordinate(center)
        
        guard let image = UIImage(named: "center-pin") else { return }
        
        let height: CGFloat = 40
        let aspectRatio = image.size.width / image.size.height
        let width = height * aspectRatio
        
        let rect = CGRect(
            x: point.x - width / 2,
            y: point.y - height,
            width: width,
            height: height
        )
        
        image.draw(in: rect)
    }
    
    private static func drawPolygon(
        _ coordinates: [CLLocationCoordinate2D],
        using overlayHandler: SnapshotOverlay
    ) {
        let points = coordinates.map {
            overlayHandler.pointForCoordinate($0)
        }
        
        guard let first = points.first else { return }
        
        let path = CGMutablePath()
        path.move(to: first)
        
        for point in points.dropFirst() {
            path.addLine(to: point)
        }
        
        path.closeSubpath()
        
        let context = overlayHandler.context
        
        context.saveGState()
        context.addPath(path)
        context.setStrokeColor(UIColor.systemGray.withAlphaComponent(0.8).cgColor)
        context.setFillColor(UIColor.systemGray.withAlphaComponent(0.2).cgColor)
        context.setLineWidth(1)
        context.drawPath(using: .fillStroke)
        context.restoreGState()
    }
}
