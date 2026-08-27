//
//  MapStyleSheetContent.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-03-25.
//

import SwiftUI
import MapboxMaps

enum MapboxMapStyle: CaseIterable, Hashable {
    case standard
    case satellite

    func lightPreset(for colorScheme: ColorScheme) -> StandardLightPreset {
        colorScheme == .light ? .day : .dusk
    }
    
    func configuration(for colorScheme: ColorScheme) -> MapStyle {
        let lightPreset = lightPreset(for: colorScheme)
        
        switch self {
        case .standard:
            return .standard(lightPreset: lightPreset)
        case .satellite:
            return .standardSatellite(lightPreset: lightPreset)
        }
    }
    
    var readableName: String {
        switch self {
        case .standard: return "standard"
        case .satellite: return "satellite"
        }
    }

    var localizedTitle: String {
        switch self {
        case .standard: return "map_type_standard".localizedFirstCapitalized
        case .satellite: return "map_type_satellite".localizedFirstCapitalized
        }
    }
}

struct MapStyleSheetContent: View {
    @Binding var isMapStyleButtonPressed: Bool
    @Binding var settings: MapSettings
    
    var body: some View {
        VStack {
            HStack {
                Spacer()
                Button(action: { isMapStyleButtonPressed = false }) {
                    Image(systemName: "xmark")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 17, height: 17)
                        .font(.title)
                        .foregroundColor(.secondary)
                }
            }
            .padding([.trailing, .top], 24)
            
            HStack(spacing: 0) {
                ForEach(MapboxMapStyle.allCases, id: \.self) { style in
                    Button {
                        settings.mapStyle = style
                        isMapStyleButtonPressed = false
                    } label: {
                        VStack {
                            Image(style.readableName)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 60, height: 60)
                                .clipShape(RoundedRectangle(cornerRadius: 5))
                                .padding(6)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 5)
                                        .stroke(isMapStyle(style) ? .defaultColourSecondary : Color.clear, lineWidth: 2)
                                )
                            
                            Text(style.localizedTitle)
                                .fontWeight(isMapStyle(style) ? .medium : .regular)
                                .foregroundStyle(isMapStyle(style) ? .defaultColourSecondary : .secondary)
                        }
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }
    
    private func isMapStyle(_ style: MapboxMapStyle) -> Bool {
        return style == settings.mapStyle
    }
}
