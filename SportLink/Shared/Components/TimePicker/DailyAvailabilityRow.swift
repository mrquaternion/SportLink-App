//
//  DailyAvailabilityRow.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-11-13.
//

import SwiftUI

struct DailyAvailabilityRow: View {
    @Environment(\.colorScheme) var colourScheme
    
    let jour: DayOfWeek
    let creneaux: [TimeSlot]
    let toggle: () -> Void
    let ajouterCreneau: () -> Void
    let editerCreneau: (_ index: Int) -> Void
    let supprimerCreneau: (_ index: Int) -> Void
    let selectionnerJourneeComplete: () -> Void
    let peutAjouterCreneau: Bool
    let nbDeSlots: Int
    
    let defaultColour: Color = .defaultColourPrimary

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(jour.localizedName)
                    .foregroundColor(.primary)

                Spacer()

                Button {
                    selectionnerJourneeComplete()
                } label: {
                    Text("all_day".localizedFirstCapitalized)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(colourScheme == .light ? defaultColour : .secondary)
                        .padding(.vertical, 6)
                        .padding(.horizontal, 10)
                        .background(
                            Capsule()
                                .fill(colourScheme == .light ? .defaultColourTertiary : .customBackground)
                                .stroke(colourScheme == .light ? .clear : .gray)
                        )
                }
                .buttonStyle(.plain)

                Button(action: toggle) {
                    Image(systemName: creneaux.isEmpty ? "square" : "checkmark.square.fill")
                        .foregroundColor(defaultColour)
                }
                .buttonStyle(.plain)
            }

            if !creneaux.isEmpty {
                ForEach(Array(creneaux.enumerated()), id: \.element.id) { index, slot in
                    HStack {
                        Image(systemName: "clock").foregroundColor(defaultColour)
                        Text(slot.formatted()).foregroundColor(.primary)
                        Spacer()
                        Button {
                            supprimerCreneau(index)
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title3)
                        }
                        .buttonStyle(.plain)
                        .foregroundColor(.secondary)
                        .accessibilityLabel(Text("supprimer_ce_cr_neau".localizedFirstCapitalized))
                    }
                    .padding(.vertical, 4)
                    .contentShape(Rectangle())                // agrandit la zone de tap
                    .onTapGesture { editerCreneau(index) }    // tap = éditer
                }
                
                if peutAjouterCreneau {
                    if nbDeSlots < 2 {
                        Button(action: ajouterCreneau) {
                            HStack {
                                Image(systemName: "plus.circle.fill").foregroundColor(defaultColour)
                                Text("add_time_slot".localizedFirstCapitalized).foregroundColor(defaultColour)
                                Spacer()
                            }
                        }
                    }
                }
            }
            Divider()
        }
    }
}
