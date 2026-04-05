//
//  MapboxSharedFuncs.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-03-29.
//

import MapboxMaps

func applyVirginBasemap(mapboxMap: MapboxMap) {
    let schema = "basemap"
    let configs = [
        "showPlaceLabels": false,
        "showPointOfInterestLabels": false,
        "showTransitLabels": false
    ]

    try? mapboxMap.setStyleImportConfigProperties(for: schema, configs: configs)
}

func removeUnwantedLayers(mapboxMap: MapboxMap) {
    for layer in mapboxMap.allLayerIdentifiers {
        let layerID = layer.id
        if layerID.localizedCaseInsensitiveContains("poi") ||
            layerID.localizedCaseInsensitiveContains("transit") {
            try? mapboxMap.removeLayer(withId: layerID)
        }
    }
}
