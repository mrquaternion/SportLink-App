//
//  ActivityDetailsNavigationBar.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-16.
//

import SwiftUI

struct ActivityDetailsNavigationBar: View {
    // MARK: Variables
    @EnvironmentObject var activitiesVM: ActivityDetailsVM
    @EnvironmentObject var activityService: ActivityService
    @Environment(\.hideEditableButton) private var hideEditableButton
    
    @Binding var headerOpacity: CGFloat
    @Binding var activity: Activity
    @Binding var refreshID: UUID
    @Binding var participantsInfo: [ParticipantInfo]
    @Binding var openAddAPhotoView: Bool
    @Binding var showEditView: Bool
    @Binding var showParticipantsRemovalView: Bool
    let removePlayer: (String) async -> Result<Void, Error>
    let afterTapOptions: () -> Void
    let closeDetails: () -> Void
    
    @State private var showConfirmationParticipantRemoval = false
    @State private var selectedParticipant: ParticipantInfo?
    @State private var unableToRemovePlayerFromActivity = false
    
    let urlPrefixString = "https://sportlinkapp.ca/events"
    
    // MARK: Body et viewbuilders
    var body: some View {
        VStack {
            HStack {
                backButton
                    .frame(maxWidth: .infinity, alignment: .leading)
                
                Text(activity.sport.capitalized)
                    .font(.headline)
                    .foregroundColor(.primary)
                    .opacity(headerOpacity)
                
                HStack{
                    addAPhotoButton
                    
                    shareActivity
                    
                    if !hideEditableButton {
                        settingsButton
                    }
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .padding(.horizontal)
            .padding(.bottom, 10)
            .background(
                Color.customBackgroundComponent
                    .ignoresSafeArea(edges: .top)
                    .opacity(headerOpacity)
                    .shadow(color: .black.opacity(0.15), radius: 5)
            )
            
            Spacer()
        }
        .zIndex(1)
        .sheet(isPresented: $showEditView, content: {
            NavigationStack {
                EditActivitySheetView(activite: $activity) {
                    refreshID = UUID()
                }
                .environmentObject(activityService)
                .environmentObject(activitiesVM)
            }
        })
        .sheet(isPresented: $showParticipantsRemovalView, content: {
            NavigationStack {
                ParticipantsRemovalSheetView(
                    participants: $participantsInfo,
                    showConfirmationParticipantRemoval: $showConfirmationParticipantRemoval,
                    selectedParticipant: $selectedParticipant
                )
            }
        })
        .fullScreenCover(isPresented: $openAddAPhotoView, content: {
            AddAPhotoView(location: activity.location)
        })
        .alert("", isPresented: $showConfirmationParticipantRemoval, actions: {
            Button("no".localizedFirstCapitalized, role: .cancel) {}
            
            Button(role: .destructive) {
                guard let uid = selectedParticipant?.id else { return }
                
                Task {
                    let result = await removePlayer(uid)
                    
                    switch result {
                    case .success:
                        // local change for direct feedback
                        if let index = participantsInfo.firstIndex(where: { $0.id == selectedParticipant?.id }) {
                            participantsInfo.remove(at: index)
                        }
                        break
                    case .failure(_):
                        unableToRemovePlayerFromActivity = true
                    }
                }
            } label: {
                Text("yes".localizedFirstCapitalized)
            }
        }, message: {
            Text("confirmation_participant_removal".localizedFirstCapitalized)
        })
        .alert("", isPresented: $unableToRemovePlayerFromActivity, actions: {}) {
            Text("unable_to_remove_player_from_activity".localizedFirstCapitalized)
        }
    }
    
    @ViewBuilder
    private var backButton: some View {
        Button {
            closeDetails()
            activitiesVM.snapshotImage = nil // Remettre l'image à nil pour éviter de la voir au chargement de la prochaine activité
        } label: {
            Image(systemName: "chevron.left")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.primary)
        }
        .frame(width: 36, height: 36)
        .background(
            Circle()
                .fill(.ultraThinMaterial)
                .shadow(color: Color.black.opacity(0.15), radius: 4)
                .opacity(1 - headerOpacity)
        )
        .contentShape(Circle())
    }
    
    @ViewBuilder
    private var addAPhotoButton: some View {
        Button {
          openAddAPhotoView = true
        } label: {
            Image("add_a_photo")
                .renderingMode(.template)
                .foregroundColor(.primary)
        }
        .frame(width: 36, height: 36)
        .background(
            Circle()
                .fill(.ultraThinMaterial)
                .shadow(color: Color.black.opacity(0.15), radius: 4)
                .opacity(1 - headerOpacity)
        )
        .contentShape(Circle())
    }
    
    @ViewBuilder
    private var shareActivity: some View {
        if let aid = activity.id,
           let url = URL(string: "\(urlPrefixString)/?id=\(aid)") {
            ShareLink(item: url, preview: SharePreview("Invite friends to this activity!", image: Image("app-icon"))) {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 18, weight: .semibold))
                    .tint(.primary)
            }
            .frame(width: 36, height: 36)
            .background(
                Circle()
                    .fill(.ultraThinMaterial)
                    .shadow(color: Color.black.opacity(0.15), radius: 4)
                    .opacity(1 - headerOpacity)
            )
            .contentShape(Circle())
        }
    }
    
    @ViewBuilder
    private var settingsButton: some View {
        Button {
            afterTapOptions()
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.primary)
        }
        .frame(width: 36, height: 36)
        .background(
            Circle()
                .fill(.ultraThinMaterial)
                .shadow(color: Color.black.opacity(0.15), radius: 4)
                .opacity(1 - headerOpacity)
        )
        .contentShape(Circle())
    }
}

#Preview {
    ActivityDetailsNavigationBar(
        headerOpacity: .constant(1.0),
        activity: .constant(Activity.mockSamples[0]),
        refreshID: .constant(UUID()),
        participantsInfo: .constant([ParticipantInfo.mockSamples[1]]),
        openAddAPhotoView: .constant(false),
        showEditView: .constant(false),
        showParticipantsRemovalView: .constant(false),
        removePlayer: { playerId in
            print("Removing \(playerId)")
            return .success(())
        },
        afterTapOptions: { },
        closeDetails: { }
    )
    .hideEditableButton(false)
}

struct ParticipantsRemovalSheetView: View {
    @Environment(\.dismiss) var dismiss
    
    @Binding var participants: [ParticipantInfo]
    @Binding var showConfirmationParticipantRemoval: Bool
    @Binding var selectedParticipant: ParticipantInfo?
    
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
