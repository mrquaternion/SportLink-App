//
//  SecondPageContent.swift
//  SportLink
//

import SwiftUI
import Flow

struct SecondPageContent: View {
    @Binding var losers: [ParticipantInfo]
    @Binding var winners: [ParticipantInfo]
    @Binding var selectedIDs: Set<ParticipantInfo>
    @Binding var gameOutcome: GameOutcome?

    private var sortedParticipants: [ParticipantInfo] {
        selectedIDs.sorted {
            if $0.firstname == $1.firstname {
                return $0.lastname < $1.lastname
            }
            return $0.firstname < $1.firstname
        }
    }

    private var winnerCountText: String {
        String(
            format: NSLocalizedString("winner_selection_count_format", comment: ""),
            winners.count,
            max(selectedIDs.count - winners.count, 0)
        )
    }

    private var winnerValidationMessage: String? {
        if winners.isEmpty {
            return "select_at_least_one_winner".localizedFirstCapitalized
        }
        if winners.count == selectedIDs.count {
            return "leave_one_player_other_team".localizedFirstCapitalized
        }
        return nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                Text("game_outcome_question".localizedFirstCapitalized)
                    .font(.title2)
                    .fontWeight(.semibold)

                Text("game_outcome_prompt".localizedFirstCapitalized)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: 10) {
                OutcomeOptionCard(
                    title: "there_was_a_winner".localizedFirstCapitalized,
                    subtitle: "select_winning_team".localizedFirstCapitalized,
                    systemImage: "trophy.fill",
                    tint: .yellow,
                    isSelected: gameOutcome == .winner
                ) {
                    selectOutcome(.winner)
                }

                OutcomeOptionCard(
                    title: "draw".localizedFirstCapitalized,
                    subtitle: "both_teams_tied".localizedFirstCapitalized,
                    systemImage: "equal.circle.fill",
                    tint: .teal,
                    isSelected: gameOutcome == .draw
                ) {
                    selectOutcome(.draw)
                }

                OutcomeOptionCard(
                    title: "just_for_fun".localizedFirstCapitalized,
                    subtitle: "no_competitive_result".localizedFirstCapitalized,
                    systemImage: "face.smiling.fill",
                    tint: .orange,
                    isSelected: gameOutcome == .justForFun
                ) {
                    selectOutcome(.justForFun)
                }
            }

            if let gameOutcome {
                Group {
                    switch gameOutcome {
                    case .winner:
                        winnerSelection
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    case .draw:
                        OutcomeConfirmationCard(
                            systemImage: "equal.circle.fill",
                            tint: .teal,
                            message: String(
                                format: NSLocalizedString("draw_recorded_format", comment: ""),
                                selectedIDs.count
                            )
                        )
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    case .justForFun:
                        OutcomeConfirmationCard(
                            systemImage: "face.smiling.fill",
                            tint: .orange,
                            message: String(
                                format: NSLocalizedString("fun_recorded_format", comment: ""),
                                selectedIDs.count
                            )
                        )
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
                .animation(.smooth, value: gameOutcome)
            }
        }
        .padding(.top, 24)
        .background(
            GeometryReader { geometry in
                Color.clear
                    .preference(key: HeightPreferenceKey.self, value: geometry.size.height)
            }
        )
        .frame(maxHeight: .infinity, alignment: .top)
        .onAppear { syncTeams() }
        .onChange(of: selectedIDs) { syncTeams() }
    }

    private var winnerSelection: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("who_was_on_winning_team".localizedFirstCapitalized)
                    .font(.headline)

                Text("tap_winning_players".localizedFirstCapitalized)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            HFlow(distributeItemsEvenly: true) {
                ForEach(sortedParticipants) { participant in
                    WinnerParticipantSelectionView(
                        participant: participant,
                        isSelected: winners.contains { $0.id == participant.id }
                    ) {
                        toggleWinner(participant)
                    }
                }
            }

            Text(winnerCountText)
                .font(.footnote)
                .foregroundStyle(.secondary)

            if let winnerValidationMessage {
                Label(winnerValidationMessage, systemImage: "info.circle")
                    .font(.footnote)
                    .foregroundStyle(.orange)
                    .transition(.opacity)
            }
        }
    }

    private func selectOutcome(_ outcome: GameOutcome) {
        withAnimation(.smooth) {
            gameOutcome = outcome
            syncTeams()
        }
    }

    private func toggleWinner(_ participant: ParticipantInfo) {
        withAnimation(.smooth) {
            if let index = winners.firstIndex(where: { $0.id == participant.id }) {
                winners.remove(at: index)
            } else {
                winners.append(participant)
            }
            syncTeams()
        }
    }

    private func syncTeams() {
        let selectedParticipantIDs = Set(selectedIDs.map(\.id))
        winners.removeAll { !selectedParticipantIDs.contains($0.id) }
        let winnerIDs = Set(winners.map(\.id))
        losers = sortedParticipants.filter { !winnerIDs.contains($0.id) }
    }
}

private struct OutcomeOptionCard: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let tint: Color
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: systemImage)
                    .font(.title3)
                    .foregroundStyle(tint)
                    .frame(width: 28)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)

                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: 8)

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? tint : Color.secondary.opacity(0.5))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? tint.opacity(0.12) : Color.gray.opacity(0.1))
            )
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? tint.opacity(0.7) : Color.clear, lineWidth: 1.5)
            }
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct WinnerParticipantSelectionView: View {
    let participant: ParticipantInfo
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                ProfilePictureDisplay(image: participant.image, size: 48, overlayContent: {
                    Text(profilePictureInitials(firstname: participant.firstname, lastname: participant.lastname))
                        .font(.system(size: 20))
                        .foregroundColor(.secondary)
                })
                .padding(4)
                .overlay {
                    Circle()
                        .stroke(isSelected ? Color.yellow : Color.clear, lineWidth: 2)
                }
                .overlay(alignment: .bottomTrailing) {
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.yellow)
                            .background(Color(.systemBackground), in: Circle())
                    }
                }

                Text(participant.firstname)
                    .font(.callout)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .frame(maxWidth: 64)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(participant.firstname) \(participant.lastname)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct OutcomeConfirmationCard: View {
    let systemImage: String
    let tint: Color
    let message: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.title2)
                .foregroundStyle(tint)

            Text(message.localizedFirstCapitalized)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tint.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
    }
}
