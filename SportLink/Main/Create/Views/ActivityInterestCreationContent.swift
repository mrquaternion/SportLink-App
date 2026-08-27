//
//  ActivityInterestCreationContent.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-08-18.
//

import SwiftUI
import MapboxMaps

struct ActivityInterestCreationContent: View {
    @Environment(\.colorScheme) private var colorScheme
    
    @ObservedObject var vm: CreateActivityInterestVM
    
    @Binding var activeOverlay: ActiveOverlayType
    @Binding var temporarySportSelection: Sport?
    
    @State private var viewport: Viewport = .followPuck(zoom: 12)
    
    var body: some View {
        VStack(spacing: 30) {
            OptionOverlayButton(
                icon: vm.selectedSport.icon,
                text: vm.selectedSport.displayName.capitalized,
                action: {
                    temporarySportSelection = vm.selectedSport
                    activeOverlay = .sport
                },
                erreurCouleur: .constant(nil)
            )
            
            Map(viewport: $viewport) {
                Puck2D()
                    .showsAccuracyRing(true)
                
                StyleProjection(name: .mercator)
                
                TapInteraction { context in
                    vm.selectedCenter = context.coordinate
                    return true
                }
                
                if let center = vm.selectedCenter {
                    PolygonAnnotation(
                        polygon: Polygon(
                            center: center,
                            radius: LocationDistance(vm.radiusInKilometers.rawValue * 1000),
                            vertices: 100
                        )
                    )
                    .fillColor(UIColor(named: "DefaultColourPrimary")!.withAlphaComponent(0.2))
                    
                    PointAnnotation(coordinate: center)
                        .image(.init(image: UIImage(named: "center-pin")!, name: "center-pin"))
                        .iconAnchor(.bottom)
                }
            }
            .mapStyle(
                .standard(
                    lightPreset: colorScheme == .light ? .day : .dusk,
                    showPointOfInterestLabels: false
                )
            )
            .ornamentOptions(OrnamentOptions(
                scaleBar: .init(visibility: .hidden),
                compass: .init(visibility: .hidden)
            ))
            .overlay(alignment: .topLeading) {
                HStack(spacing: .zero) {
                    Slider(
                        value: $vm.radiusChoiceIndex,
                        in: 0...Double(RadiusChoice.allCases.count - 1),
                        step: 1,
                        label: { },
                        tick: { value in
                            SliderTick(value)
                        }
                    )
                    .tint(.defaultColourPrimary)
                    .frame(width: 180)
                    
                    Spacer()
                    
                    Text(vm.radiusTag.displayName)
                        .font(.footnote)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                .frame(width: 230)
                .padding(.horizontal)
                .padding(.vertical, 10)
                .glassEffect(.regular, in: .capsule)
                .padding()
            }
            .frame(height: 500)
            .clipShape(.rect(cornerRadius: 16))
            .padding(.horizontal)
        }
        .padding(.bottom)
        .onChange(of: Equatables(vm.radiusChoiceIndex, vm.selectedCenter)) { _, _ in
            updateViewport()
        }
    }
    
    private func updateViewport() {
        guard let center = vm.selectedCenter else { return }
        
        withViewportAnimation(.linear(duration: 0.5)) {
            viewport = .camera(center: center, zoom: vm.radiusInKilometers.zoomLevel - 0.5)
        }
    }
}

// source: https://nonstrict.eu/blog/2025/creating-equatable-tuples-swift-parameter-packs/
@available(iOS 17.0, *)
struct Equatables<each T: Equatable>: Equatable {
    let values: (repeat each T)

    init(_ values: repeat each T) {
        self.values = (repeat each values)
    }

    static func == (lhs: Equatables, rhs: Equatables) -> Bool {
        for isEqual in repeat each lhs.values == each rhs.values {
            guard isEqual else { return false }
        }
        return true
    }
}

#Preview {
    @Previewable @State var activeOverlay: ActiveOverlayType = .none
    @Previewable @State var temporarySportSelection: Sport?
    
    ActivityInterestCreationContent(
        vm: CreateActivityInterestVM(),
        activeOverlay: $activeOverlay,
        temporarySportSelection: $temporarySportSelection
    )
}
