//
//  MapPreviewButton.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-04.
//

import SwiftUI
import MapKit


struct MapPreviewButton: View {
    private let vm: CreateActivityVM
    
    @Binding var montrerCarte: Bool
    @Binding var sportChoisis: Set<String>
    @Binding var infraChoisie: Infrastructure?
    @Binding var erreur: String?
    
    init(
        vm: CreateActivityVM,
        montrerCarte: Binding<Bool>,
        sportChoisis: Binding<Set<String>>,
        infraChoisie: Binding<Infrastructure?>,
        erreur: Binding<String?>
    ) {
        self.vm = vm
        self._montrerCarte = montrerCarte
        self._sportChoisis = sportChoisis
        self._infraChoisie = infraChoisie
        self._erreur = erreur
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            MapPreview(vm: vm, error: $erreur)
           
            if infraChoisie != nil {
                Text(String(format: NSLocalizedString("distance_away_format", comment: ""), vm.distanceFromUser(for: infraChoisie)))
                    .font(.caption)
                    .padding(.horizontal, 8) // padding INTERNE
                    .padding(.vertical, 4)
                    .background(.thickMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .padding([.trailing, .top], 10) // padding EXTERNE
            }
        }
        .onTapGesture { montrerCarte = true }
    }
}

#Preview {
    MapPreviewButton(
        vm: CreateActivityVM(activityService: PreviewDependencies.activityService),
        montrerCarte: .constant(false),
        sportChoisis: .constant(["All"]),
        infraChoisie: .constant(nil),
        erreur: .constant("")
    )
    .withPreviewDependencies([.locationService])
}
