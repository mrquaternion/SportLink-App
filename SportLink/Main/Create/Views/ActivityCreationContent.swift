//
//  ActivityCreationContent.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-08-18.
//

import SwiftUI

struct ActivityCreationContent: View {
    @ObservedObject var vm: CreateActivityVM
    @ObservedObject var userSession: UserSession

    @Binding var activeOverlay: ActiveOverlayType
    @Binding var showMap: Bool
    @Binding var selectedSportsDisplayNames: Set<String>
    @Binding var showTeammatesDropUp: Bool
    @Binding var selectedTeammates: Set<String>

    private let titleLimit = 30
    private let descriptionLimit = 420

    var body: some View {
        VStack(spacing: 30) {
            VStack(spacing: 18) {
                TitleBox(
                    title: $vm.title,
                    activeOverlay: $activeOverlay,
                    error: $vm.titleError,
                    titleLimit: titleLimit
                )

                optionButtons
            }

            mapSection
            participantsAndInvitesSection
            descriptionSection
                .padding(.bottom)
        }
    }

    private var optionButtons: some View {
        VStack(spacing: 32) {
            OptionOverlayButton(
                icon: vm.selectedSport.icon,
                text: vm.selectedSport.displayName.capitalized,
                action: {
                    // if there's a interest snapshot, lock the sport
                    // if not, let the user control
                    if vm.interestSnapshot == nil {
                        activeOverlay = .sport
                    }
                },
                erreurCouleur: .constant(nil)
            )
            .isLocked(vm.interestSnapshot != nil)

            OptionOverlayButton(
                icon: "calendar",
                text: vm.selectedDateString,
                action: {
                    vm.refreshDates()
                    activeOverlay = .date
                },
                erreurCouleur: .constant(nil)
            )

            OptionOverlayButton(
                icon: "clock",
                text: "\(vm.startTimeString) to \(vm.endTimeString)",
                action: {
                    vm.refreshDates()
                    activeOverlay = .time
                },
                erreurCouleur: .constant(nil)
            )
        }
    }

    private var mapSection: some View {
        MapPreviewButton(
            vm: vm,
            montrerCarte: $showMap,
            sportChoisis: $selectedSportsDisplayNames,
            infraChoisie: Binding(
                get: { vm.selectedInfrastructure },
                set: { vm.selectedInfrastructure = $0 }
            )
        )
        .padding(.horizontal)
    }

    private var participantsAndInvitesSection: some View {
        VStack(spacing: 16) {
            // # participants
            VStack(spacing: 6) {
                OptionOverlayButton(
                    icon: "person.2",
                    text: vm.participantsText,
                    action: { activeOverlay = .participants },
                    erreurCouleur: $vm.participantsError
                )

                Text(vm.participantsError ?? " ")
                    .font(.caption)
                    .foregroundStyle(.defaultColourPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
            }
            
            // invitations
            if vm.interestSnapshot == nil { // don't show if coming from activity interest
                OptionOverlayButton(
                    icon: vm.allowInvitations ? "figure.child.and.lock.open.fill" : "figure.child.and.lock.fill",
                    text: vm.invitationsText,
                    action: { activeOverlay = .invites },
                    erreurCouleur: .constant(nil)
                )
            }
        }
    }

    @ViewBuilder
    private var descriptionSection: some View {
        if let user = userSession.user, !user.recentTeammates.isEmpty {
            ZStack(alignment: .bottom) {
                DescriptionBox(
                    description: $vm.description,
                    activeOverlay: $activeOverlay,
                    descriptionLimit: descriptionLimit
                )
                .padding(.bottom, 80)

                Dropdown(
                    showTeammates: $showTeammatesDropUp,
                    teammates: userSession.teammatesInfo,
                    selectedTeammates: $selectedTeammates
                )
            }
        } else {
            DescriptionBox(
                description: $vm.description,
                activeOverlay: $activeOverlay,
                descriptionLimit: descriptionLimit
            )
        }
    }
}
