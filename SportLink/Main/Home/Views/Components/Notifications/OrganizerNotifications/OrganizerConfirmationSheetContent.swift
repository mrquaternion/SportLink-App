//
//  OrganizerConfirmationSheetContent.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-29.
//

import SwiftUI

enum GameOutcome: String, CaseIterable, Codable {
    case winner = "WINNER"
    case draw = "DRAW"
    case justForFun = "JUST_FOR_FUN"
}

struct OrganizerConfirmationSheetContent: View {
    @Binding var participantInfos: [ParticipantInfo]
    @Binding var selectedIDs: Set<ParticipantInfo>
    let activity: Activity
    let pageIndex: Int
    @Binding var winners: [ParticipantInfo]
    @Binding var losers: [ParticipantInfo]
    @Binding var gameOutcome: GameOutcome?

    var body: some View {
        Group {
            switch pageIndex {
            case 0:
                FirstPageContent(
                    participantInfos: $participantInfos,
                    selectedIDs: $selectedIDs,
                    organizerID: activity.organizerID
                )
            case 1:
                SecondPageContent(
                    losers: $losers,
                    winners: $winners,
                    selectedIDs: $selectedIDs,
                    gameOutcome: $gameOutcome
                )
            case 2:
                ThirdPageContent(
                    activity: activity,
                    winners: $winners,
                    losers: $losers,
                    participants: selectedIDs,
                    gameOutcome: gameOutcome
                )
            default:
                EmptyView()
            }
        }
        .padding(.horizontal, 4)
    }
}

struct HeightPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

#Preview("Organizer confirmation flow") {
    @Previewable @State var pageIndex = 0
    @Previewable @State var participantInfos = ParticipantInfo.mockSamples
    @Previewable @State var selectedIDs = Set(ParticipantInfo.mockSamples)
    @Previewable @State var winners: [ParticipantInfo] = []
    @Previewable @State var losers = ParticipantInfo.mockSamples
    @Previewable @State var gameOutcome: GameOutcome?

    VStack(spacing: 16) {
        ScrollView {
            OrganizerConfirmationSheetContent(
                participantInfos: $participantInfos,
                selectedIDs: $selectedIDs,
                activity: Activity.mockSamples[0],
                pageIndex: pageIndex,
                winners: $winners,
                losers: $losers,
                gameOutcome: $gameOutcome
            )
        }
        .scrollBounceBehavior(.basedOnSize)

        Divider()

        HStack {
            Button("back".localizedFirstCapitalized) {
                pageIndex = max(pageIndex - 1, 0)
            }
            .disabled(pageIndex == 0)

            Spacer()

            Text("\(pageIndex + 1) / 3")
                .font(.footnote)
                .foregroundStyle(.secondary)

            Spacer()

            Button("next".localizedFirstCapitalized) {
                pageIndex = min(pageIndex + 1, 2)
            }
            .disabled(pageIndex == 2)
        }
        .buttonStyle(.bordered)
    }
    .padding(20)
    .frame(width: 390, height: 700)
}
