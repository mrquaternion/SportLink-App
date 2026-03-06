//
//  OrganizerConfirmationSheetContent.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-29.
//

import SwiftUI
import Flow
import Algorithms

enum NoWinnerReason {
    case draw
    case justForFun
}

struct OrganizerConfirmationSheetContent: View {
    @Binding var participantInfos: [ParticipantInfo]
    @Binding var selectedIDs: Set<ParticipantInfo>
    let activity: Activity
    let pageIndex: Int
    let onSelectNoWinner: (NoWinnerReason) -> Void
    let onClearNoWinner: () -> Void
    @Binding var winners: [ParticipantInfo]
    @Binding var losers: [ParticipantInfo]
    @Binding var hasNoWinner: Bool
    @Binding var noWinnerReason: NoWinnerReason?
    
    
    var body: some View {
        Group {
            if pageIndex == 0 {
                FirstPageContent(
                    participantInfos: $participantInfos,
                    selectedIDs: $selectedIDs,
                    organizerID: activity.organizerID
                )
            } else if pageIndex == 1 {
                SecondPageContent(
                    losers: $losers,
                    winners: $winners,
                    selectedIDs: $selectedIDs,
                    onSelectNoWinner: onSelectNoWinner,
                    onClearNoWinner: onClearNoWinner
                )
            } else if pageIndex == 2 {
                ThirdPageContent(
                    activity: activity,
                    winners: $winners,
                    losers: $losers,
                    hasNoWinner: hasNoWinner,
                    noWinnerReason: noWinnerReason
                )
            }
        }
        .padding(.horizontal, 4)
    }
}

struct FirstPageContent: View {
    @Binding var participantInfos: [ParticipantInfo]
    @Binding var selectedIDs: Set<ParticipantInfo>
    let organizerID: UserID

    private var organizerParticipant: ParticipantInfo? {
        participantInfos.first { $0.id == organizerID.value }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            /// Header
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
                /// Participants
                HFlow(distributeItemsEvenly: true) {
                    ForEach(participantInfos) { participant in
                        ParticipantSelectionView(
                            participant: participant,
                            selectedIDs: $selectedIDs,
                            isLocked: participant.id == organizerID.value
                        )
                         
                    }
                }
                
                /// Selection feedback
                Group {
                    if !selectedIDs.isEmpty {
                        Text(String(format: NSLocalizedString("count_selected_format", comment: ""), selectedIDs.count))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .transition(.opacity)
                    } else {
                        VStack {}
                    }
                }
            }
            
            /// Select All
            Button {
                selectedIDs = Set<ParticipantInfo>(participantInfos)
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
            GeometryReader { geo in
                Color.clear
                    .preference(key: HeightPreferenceKey.self, value: geo.size.height)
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

struct SecondPageContent: View {
    @Binding var losers: [ParticipantInfo]
    @Binding var winners: [ParticipantInfo]
    
    @State private var isLosersTargeted = false
    @State private var isWinnersTargeted = false
    
    @Binding var selectedIDs: Set<ParticipantInfo>
    
    let onSelectNoWinner: (NoWinnerReason) -> Void
    let onClearNoWinner: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            /// Header
            VStack(alignment: .leading) {
                Text("who_won_the_game".localizedFirstCapitalized)
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text("select_everyone_who_was".localizedFirstCapitalized)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            TeamBucketView(title: "lost 🥲", participants: $losers, isTargeted: $isLosersTargeted, targetedColour: .teal.opacity(0.2))
                .dropDestination(for: ParticipantInfo.self) { items, _ in
                    for item in items {
                        winners.removeAll { $0.id == item.id }
                    }
                    let totalParticipants = losers + items
                    losers = Array(totalParticipants.uniqued())
                    onClearNoWinner()
                    return true
                } isTargeted: { isTargeted in
                    withAnimation(.smooth) {
                        isLosersTargeted = isTargeted
                    }
                }
            
            TeamBucketView(title: "won 🏆", participants: $winners, isTargeted: $isWinnersTargeted, targetedColour: .yellow.opacity(0.2))
                .dropDestination(for: ParticipantInfo.self) { items, _ in
                    for item in items {
                        losers.removeAll { $0.id == item.id }
                    }
                    let totalParticipants = winners + items
                    winners = Array(totalParticipants.uniqued())
                    onClearNoWinner()
                    return true
                } isTargeted: { isTargeted in
                    withAnimation(.smooth) {
                        isWinnersTargeted = isTargeted
                    }
                }
            
            HStack {
                Rectangle()
                    .frame(height: 1)
                    .foregroundStyle(Color(.systemGray2))
                
                Text("or".localizedFirstCapitalized)
                    .font(.system(size: 14))
                    .foregroundStyle(.primary)
                
                Rectangle()
                    .frame(height: 1)
                    .foregroundStyle(Color(.systemGray2))
            }
            
            HStack(spacing: 36) {
                Button {
                    onSelectNoWinner(.draw)
                } label: {
                    Text("draw".localizedFirstCapitalized)
                        .foregroundStyle(.white)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 12)
                        .background(.secondary)
                        .clipShape(.capsule)
                }
                
                Button {
                    onSelectNoWinner(.justForFun)
                } label: {
                    Text("it_was_for_fun".localizedFirstCapitalized)
                        .foregroundStyle(.white)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 12)
                        .background(.secondary)
                        .clipShape(.capsule)
                }
            }
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .padding(.top, 24)
        .background(
            GeometryReader { geo in
                Color.clear
                    .preference(key: HeightPreferenceKey.self, value: geo.size.height)
            }
        )
        .frame(maxHeight: .infinity, alignment: .top)
        .onAppear { syncBuckets(with: selectedIDs, losers: &losers, winners: &winners) }
        .onChange(of: selectedIDs) { syncBuckets(with: selectedIDs, losers: &losers, winners: &winners) }
    }
}

struct ThirdPageContent: View {
    let activity: Activity
    @Binding var winners: [ParticipantInfo]
    @Binding var losers: [ParticipantInfo]
    let hasNoWinner: Bool
    let noWinnerReason: NoWinnerReason?

    private var noWinnerTitle: String {
        (noWinnerReason ?? .draw) == .draw ? "Draw 🤝" : "Just for fun 😄"
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            
            /// Header
            VStack(alignment: .leading, spacing: 8) {
                Text("ready_to_confirm".localizedFirstCapitalized)
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text("review_the_game_result".localizedFirstCapitalized)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            /// Info section
            Group{
                if hasNoWinner {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(noWinnerTitle)
                            .font(.callout)
                            .fontWeight(.semibold)

                        (
                            Text("participants".localizedFirstCapitalized)
                                .font(.callout)
                                .fontWeight(.medium)
                            
                            +
                            
                            Text(losers.map(\.name).joined(separator: ", "))
                                .font(.callout)
                        )
                    }
                } else {
                    /// Summary card
                    VStack(alignment: .leading, spacing: 16) {
                        Label(activity.title, systemImage: "sportscourt")
                            .font(.callout)
                        
                        Divider()
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("winners".localizedFirstCapitalized)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                            
                            Text(winners.map(\.name).joined(separator: ", "))
                                .font(.callout)
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("others".localizedFirstCapitalized)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                            
                            Text(losers.map(\.name).joined(separator: ", "))
                                .font(.callout)
                        }
                    }
                    .padding()
                    .background(.gray.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.top, 24)
        .background(
            GeometryReader { geo in
                Color.clear
                    .preference(key: HeightPreferenceKey.self, value: geo.size.height)
            }
        )
        .frame(maxHeight: .infinity, alignment: .top)
    }
}


fileprivate func syncBuckets(
    with selected: Set<ParticipantInfo>,
    losers: inout [ParticipantInfo],
    winners: inout [ParticipantInfo]
) {
    let selectedIDs = Set(selected.map(\.id))
    losers.removeAll { !selectedIDs.contains($0.id) }
    winners.removeAll { !selectedIDs.contains($0.id) }
    
    let existingIDs = Set((losers + winners).map(\.id))
    let newParticipants = selected.filter { !existingIDs.contains($0.id) }
    
    if !newParticipants.isEmpty {
        losers.append(contentsOf: newParticipants)
        losers = Array(losers.uniqued())
    }
}

struct HeightPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}


#Preview("Page 1") {
    @Previewable @State var showSheet = true
    
    let participantInfos = User.mockSamples.map { user in
        ParticipantInfo(id: user.id!, name: user.firstname, image: nil)
    }
    
    VStack {
        Button(action: { showSheet = true }) {
            Text("click_here".localizedFirstCapitalized)
        }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .sheet(isPresented: $showSheet) {
        FirstPageContent(
            participantInfos: .constant(participantInfos),
            selectedIDs: .constant([]),
            organizerID: participantInfos.first?.id.toUserID ?? "".toUserID
        )
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
    }
}

#Preview("Page 2") {
    let participantInfos = User.mockSamples.map { user in
        ParticipantInfo(id: user.id!, name: user.firstname, image: nil)
    }
    
    VStack { Text("hello_world".localizedFirstCapitalized) }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .sheet(isPresented: .constant(true)) {
            SecondPageContent(
                losers: .constant(participantInfos),
                winners: .constant([]),
                selectedIDs: .constant(Set<ParticipantInfo>(participantInfos)),
                onSelectNoWinner: { _ in },
                onClearNoWinner: { }
            )
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
}

#Preview("Page 3") {
    let participantInfos = User.mockSamples.map { user in
        ParticipantInfo(id: user.id!, name: user.firstname, image: nil)
    }
    
    VStack { Text("hello_world".localizedFirstCapitalized) }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .sheet(isPresented: .constant(true)) {
            ThirdPageContent(
                activity: Activity.mockSamples[0],
                winners: .constant([]),
                losers: .constant(participantInfos),
                hasNoWinner: true,
                noWinnerReason: .draw
            )
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
}
