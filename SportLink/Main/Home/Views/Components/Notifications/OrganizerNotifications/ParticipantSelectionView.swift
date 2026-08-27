//
//  ParticipantSelectionView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-29.
//

import SwiftUI
import Flow

struct ParticipantSelectionView: View {
    let participant: ParticipantInfo
    
    @Binding var selectedIDs: Set<ParticipantInfo>
    let isLocked: Bool
    
    var isSelected: Bool {
        selectedIDs.contains(participant)
    }
    
    var body: some View {
        VStack(spacing: 0) {
            Group {
                ProfilePictureDisplay(image: participant.image, size: 48, overlayContent: {
                    Text(profilePictureInitials(firstname: participant.firstname, lastname: participant.lastname))
                        .font(.system(size: 20))
                        .foregroundColor(.secondary)
                })
                .padding(4)
                .overlay {
                    if isSelected { Circle().stroke(.green, lineWidth: 2) }
                }
            }
            .padding(4)
            .overlay(alignment: .bottomTrailing) {
                Group {
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                    }
                }
                .foregroundStyle(.green)
            }
            .overlay(alignment: .topTrailing) {
                if isLocked {
                    Image(systemName: "lock.fill")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .padding(4)
                        .background(.ultraThinMaterial, in: Circle())
                }
            }
            
            Text("\(participant.firstname) \(participant.lastname)")
                .font(.callout)
                .lineLimit(1)
                .frame(maxWidth: 64)
        }
        .onTapGesture {
            withAnimation {
                toggleSelection()
            }
        }
    }
    
    private func toggleSelection() {
        if isLocked {
            selectedIDs.insert(participant)
            return
        }
        if selectedIDs.contains(participant) {
            selectedIDs.remove(participant)
        } else {
            selectedIDs.insert(participant)
        }
    }
}

#Preview("Participant Selection") {
    ParticipantSelectionView(
        participant: ParticipantInfo.mockSamples[1],
        selectedIDs: .constant(Set()),
        isLocked: true
    )
}
