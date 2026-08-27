//
//  ActivityDetailsNavigationBar.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-16.
//

import SwiftUI

struct ActivityDetailsNavigationBar: View {
    @EnvironmentObject var activitiesVM: ActivityDetailsVM
    @Environment(\.hideJoinButton) private var hideJoinButton
    @Environment(\.hideEditableButton) private var hideEditableButton
    @Environment(\.isInFavouriteView) private var isInFavouriteView

    @Binding var activity: Activity
    @Binding var isFavourite: Bool
    @Binding var showEditView: Bool
    let closeDetails: () -> Void
    
    @State private var showFavouritesDialog = false
    
    let urlPrefixString = "https://sportlinkapp.ca/events"
    
    var body: some View {
        HStack {
            backButton
                .frame(maxWidth: .infinity, alignment: .leading)

            GlassEffectContainer {
                HStack {
                    shareActivity
                    
                    if !hideJoinButton {
                        bookmarkActivity
                    }

                    if !hideEditableButton {
                        editActivity
                    }
                }
            }
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal)
        .alert("remove_bookmark".localizedFirstCapitalized, isPresented: $showFavouritesDialog) {
            Button("cancel".localizedFirstCapitalized, role: .cancel) { }
            Button("remove".localizedFirstCapitalized, role: .destructive) {
                Task {
                    isFavourite = false
                    await activitiesVM.toggleFavorite(for: activity, newState: false)
                    closeDetails()
                }
            }
        } message: {
            Text("this_view_will_be".localizedFirstCapitalized)
        }
    }

    @ViewBuilder
    private var backButton: some View {
        Button {
            closeDetails()
            activitiesVM.snapshotImage = nil // Remettre l'image à nil pour éviter de la voir au chargement de la prochaine activité
        } label: {
            Image(systemName: "chevron.left")
                .font(.system(size: 18, weight: .regular))
                .foregroundColor(.primary)
                .frame(width: 44, height: 44)
                .glassEffect(.clear.interactive(), in: .circle)
        }

    }
    
    @ViewBuilder
    private var shareActivity: some View {
        if let aid = activity.id,
           let url = URL(string: "\(urlPrefixString)/?id=\(aid)") {
            ShareLink(item: url) {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 18, weight: .regular))
                    .tint(.primary)
                    .frame(width: 44, height: 44)
                    .glassEffect(.clear.interactive(), in: .circle)
            }
        }
    }
    
    @ViewBuilder
    private var bookmarkActivity: some View {
        Button {
            if isFavourite && isInFavouriteView {
                showFavouritesDialog = true
            } else {
                isFavourite.toggle()
                Task {
                    await activitiesVM.toggleFavorite(for: activity, newState: isFavourite)
                }
            }
        } label: {
            Image(systemName: isFavourite ? "bookmark.fill" : "bookmark")
                .font(.system(size: 18, weight: .regular))
                .foregroundStyle(isFavourite ? .defaultColourPrimary : .primary)
                .frame(width: 44, height: 44)
                .glassEffect(.clear.interactive(), in: .circle)
        }
        .onAppear {
            isFavourite = activitiesVM.isFavorite(activity)
        }
        .onChange(of: activity.id) { _, _ in
            isFavourite = activitiesVM.isFavorite(activity)
        }
    }

    @ViewBuilder
    private var editActivity: some View {
        Button {
            showEditView = true
        } label: {
            Image(systemName: "square.and.pencil")
                .font(.system(size: 18, weight: .regular))
                .foregroundColor(.primary)
                .frame(width: 44, height: 44)
                .glassEffect(.clear.interactive(), in: .circle)
        }
    }
}

#Preview {
    ActivityDetailsNavigationBar(
        activity: .constant(Activity.mockSamples[0]),
        isFavourite: .constant(false),
        showEditView: .constant(false),
        closeDetails: { }
    )
    .hideEditableButton(false)
    .environmentObject(ActivityDetailsVM(session: UserSession(), activityService: ActivityService()))
}

struct ParticipantsRemovalSheetView: View {
    @Environment(\.dismiss) var dismiss
    
    @Binding var participants: [ParticipantInfo]
    let removePlayer: (String) async -> Result<Void, Error>

    @State private var showConfirmationParticipantRemoval = false
    @State private var selectedParticipant: ParticipantInfo?
    @State private var unableToRemovePlayerFromActivity = false
    
    var body: some View {
        List(participants) { p in
            UserRow(image: p.image, firstname: p.firstname, lastname: p.lastname)
                .swipeActions(edge: .trailing) {
                    Button {
                        selectedParticipant = p
                        showConfirmationParticipantRemoval = true
                    } label: {
                        Label("remove".localizedFirstCapitalized, systemImage: "person.fill.xmark")
                    }
                    .tint(.orange)
                }
        }
        .navigationTitle("remove_participants".localizedFirstCapitalized)
        .navigationBarBackButtonHidden()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbarContent }
        .alert("", isPresented: $showConfirmationParticipantRemoval, actions: {
            Button("no".localizedFirstCapitalized, role: .cancel) { }
            Button(role: .destructive) {
                guard let playerID = selectedParticipant?.id else { return }

                Task {
                    switch await removePlayer(playerID) {
                    case .success:
                        participants.removeAll { $0.id == playerID }
                    case .failure:
                        unableToRemovePlayerFromActivity = true
                    }
                }
            } label: {
                Text("yes".localizedFirstCapitalized)
            }
        }, message: {
            Text("confirmation_participant_removal".localizedFirstCapitalized)
        })
        .alert("", isPresented: $unableToRemovePlayerFromActivity, actions: { }) {
            Text("unable_to_remove_player_from_activity".localizedFirstCapitalized)
        }
    }
    
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .navigationBarTrailing) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.subheadline)
            }
            .foregroundStyle(.primary)
        }
    }
}
