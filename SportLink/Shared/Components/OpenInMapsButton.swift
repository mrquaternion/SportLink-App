//
//  OpenInMapsButton.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-29.
//

import SwiftUI
import MapKit

enum OpenInMapsButtonStyle {
    case compact
    case regular
}

struct OpenInMapsButton: View {
    @Binding var showConfirmation: Bool
    @Binding var mapItem: MKMapItem?
    let label: Label<Text, Image>
    let style: OpenInMapsButtonStyle
    let textAlert: String
    let fetchMapItem: (@escaping (MKMapItem?) -> Void) -> Void
    var launchOptions: [String: Any]?
    
    var body: some View {
        Group {
            switch style {
            case .regular:
                RoundedFilledButton(height: 40, fill: .customBackgroundComponent, textColour: .primary) {
                    trigger()
                } label: {
                    label
                }
                
            case .compact:
                Button(action: trigger) {
                    label
                }
                .controlSize(.small)
            }
        }
        .alert("opening_in_apple_maps".localizedFirstCapitalized, isPresented: $showConfirmation, actions: {
            Button("close_2".localizedFirstCapitalized, role: .cancel) { }
            Button("open".localizedFirstCapitalized) {
                if let opts = launchOptions {
                    mapItem?.openInMaps(launchOptions: opts)
                } else {
                    mapItem?.openInMaps()
                }
            }
        }, message: {
            Text(String(format: NSLocalizedString("open_maps_confirm_format", comment: ""), textAlert))
        })
    }
    
    private func trigger() {
        fetchMapItem { item in
            if let item = item {
                mapItem = item
                showConfirmation = true
            }
        }
    }
}

#Preview {
    let mockItem: MKMapItem = {
        let placemark = MKPlacemark(coordinate: CLLocationCoordinate2D(latitude: 48.8566, longitude: 2.3522))
        let item = MKMapItem(placemark: placemark)
        item.name = "Mock Parc"
        return item
    }()
    
    OpenInMapsButton(
        showConfirmation: .constant(true),
        mapItem: .constant(mockItem),
        label: Label("open_in_maps".localizedFirstCapitalized, systemImage: "arrow.up.right.square"),
        style: .compact,
        textAlert: "parc",
        fetchMapItem: { completion in
            // Simule la récupération du MKMapItem
            completion(mockItem)
        },
        launchOptions: nil
    )
    .padding()
}
