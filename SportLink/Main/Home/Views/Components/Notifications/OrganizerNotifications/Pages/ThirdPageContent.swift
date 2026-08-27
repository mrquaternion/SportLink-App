//
//  ThirdPageContent.swift
//  SportLink
//

import SwiftUI

struct ThirdPageContent: View {
    let activity: Activity
    @Binding var winners: [ParticipantInfo]
    @Binding var losers: [ParticipantInfo]
    let participants: Set<ParticipantInfo>
    let gameOutcome: GameOutcome?

    private var participantNames: String {
        participants
            .sorted { $0.firstname < $1.firstname }
            .map(\.firstname)
            .joined(separator: ", ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                Text("ready_to_confirm".localizedFirstCapitalized)
                    .font(.title2)
                    .fontWeight(.semibold)

                Text("review_the_game_result".localizedFirstCapitalized)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Group {
                switch gameOutcome {
                case .draw:
                    VStack(alignment: .leading, spacing: 12) {
                        Label("draw".localizedFirstCapitalized, systemImage: "equal.circle.fill")
                            .fontWeight(.semibold)

                        participantList
                    }
                case .justForFun:
                    VStack(alignment: .leading, spacing: 12) {
                        Label(
                            "just_for_fun".localizedFirstCapitalized,
                            systemImage: "face.smiling.fill"
                        )
                        .fontWeight(.semibold)

                        Text("no_competitive_result".localizedFirstCapitalized)
                            .font(.callout)
                            .foregroundStyle(.secondary)

                        participantList
                    }
                case .winner:
                    winnerSummary
                case nil:
                    EmptyView()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.top, 24)
        .background(
            GeometryReader { geometry in
                Color.clear
                    .preference(key: HeightPreferenceKey.self, value: geometry.size.height)
            }
        )
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private var participantList: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("participants".localizedFirstCapitalized)
                .fontWeight(.semibold)

            Text(participantNames)
                .font(.callout)
        }
    }

    private var winnerSummary: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label(activity.title, systemImage: "sportscourt")
                .font(.callout)

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                Text("winners".localizedFirstCapitalized)
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Text(winners.map(\.firstname).joined(separator: ", "))
                    .font(.callout)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("other_team".localizedFirstCapitalized)
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Text(losers.map(\.firstname).joined(separator: ", "))
                    .font(.callout)
            }
        }
        .padding()
        .background(.gray.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
