//
//  FirstPageContent.swift
//  SportLink
//

import SwiftUI
import Flow

struct FirstPageContent: View {
    @Binding var participantInfos: [ParticipantInfo]
    @Binding var selectedIDs: Set<ParticipantInfo>
    let organizerID: UserID

    private var organizerParticipant: ParticipantInfo? {
        participantInfos.first { $0.id == organizerID.value }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading) {
                Text("who_was_present".localizedFirstCapitalized)
                    .font(.title2)
                    .fontWeight(.semibold)

                Text("select_all_participants_who".localizedFirstCapitalized)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .leading, spacing: 12) {
                HFlow(distributeItemsEvenly: true) {
                    ForEach(participantInfos) { participant in
                        ParticipantSelectionView(
                            participant: participant,
                            selectedIDs: $selectedIDs,
                            isLocked: participant.id == organizerID.value
                        )
                    }
                }

                Group {
                    if !selectedIDs.isEmpty {
                        Text(
                            String(
                                format: NSLocalizedString("count_selected_format", comment: ""),
                                selectedIDs.count
                            )
                        )
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .transition(.opacity)
                    } else {
                        EmptyView()
                    }
                }
            }

            Button {
                selectedIDs = Set(participantInfos)
            } label: {
                Text("select_all".localizedFirstCapitalized)
                    .font(.callout)
                    .foregroundStyle(.white)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 12)
                    .background(.secondary)
                    .clipShape(.capsule)
            }
            .padding(.vertical)
        }
        .padding(.top, 24)
        .onAppear { ensureOrganizerSelected() }
        .onChange(of: selectedIDs) { ensureOrganizerSelected() }
        .onChange(of: participantInfos) { _, _ in ensureOrganizerSelected() }
        .background(
            GeometryReader { geometry in
                Color.clear
                    .preference(key: HeightPreferenceKey.self, value: geometry.size.height)
            }
        )
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func ensureOrganizerSelected() {
        guard let organizer = organizerParticipant else { return }
        if !selectedIDs.contains(organizer) {
            selectedIDs.insert(organizer)
        }
    }
}
