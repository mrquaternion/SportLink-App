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
    @Binding var infraChoisie: SupabaseInfrastructure?
    
    init(
        vm: CreateActivityVM,
        montrerCarte: Binding<Bool>,
        sportChoisis: Binding<Set<String>>,
        infraChoisie: Binding<SupabaseInfrastructure?>,
    ) {
        self.vm = vm
        _montrerCarte = montrerCarte
        _sportChoisis = sportChoisis
        _infraChoisie = infraChoisie
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            MapPreview(vm: vm)
           
            if infraChoisie != nil && !vm.isGeneratedPreview {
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
    )
}
