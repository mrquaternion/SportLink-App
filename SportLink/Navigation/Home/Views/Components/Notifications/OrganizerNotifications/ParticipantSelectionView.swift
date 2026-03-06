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
                Group {
                    if let uiImage = participant.image {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                    } else {
                        Image(systemName: "person.crop.circle.fill")
                            .resizable()
                            .scaledToFit()
                    }
                }
                .frame(width: 48, height: 48)
                .clipShape(Circle())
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
                        .padding(2)
                        .background(.ultraThinMaterial, in: Circle())
                }
            }
            
            Text(participant.name)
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
        participant: ParticipantInfo(id: UUID().uuidString, name: "Ibrahim", image: nil),
        selectedIDs: .constant(Set()),
        isLocked: true
    )
}
