//
//  TeamBucketView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-01.
//

import SwiftUI
import Flow

struct TeamBucketView: View {
    let title: String
    @Binding var participants: [ParticipantInfo]
    @Binding var isTargeted: Bool
    let targetedColour: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.localizedFirstCapitalized)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            HFlow(distributeItemsEvenly: true) {
                ForEach(participants) { participant in
                    ParticipantView(participant: participant)
                        .draggable(participant)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, minHeight: 100)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isTargeted ? targetedColour : .gray.opacity(0.2))
                    .overlay {
                        if isTargeted {
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.black.opacity(0.25), lineWidth: 1)
                                .blur(radius: 3)
                                .offset(x: 0, y: 2)
                                .mask(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color.black)
                                )
                        }
                    }
            )
        }
    }
}

struct ParticipantView: View {
    let participant: ParticipantInfo
    
    var body: some View {
        VStack(spacing: 0) {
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
            
            Text(participant.firstname)
                .font(.callout)
                .lineLimit(1)
                .frame(maxWidth: 64)
        }
    }
}


#Preview("Team Bucket") {
    TeamBucketView(title: "winners", participants: .constant([]), isTargeted: .constant(true), targetedColour: .blue.opacity(0.2))
}
