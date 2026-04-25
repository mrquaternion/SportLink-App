//
//  ActivityDetails.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-20.
//

import SwiftUI
import MapKit

struct ActivityDetails: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colourScheme

    @EnvironmentObject var activitiesVM: ActivityDetailsVM
    @EnvironmentObject var activityService: ActivityService

    @State private var headerOpacity: CGFloat = 0
    @State private var showSettingsDialog = false
    @State private var confirmDeletion = false
    @State private var showEditView = false
    @State private var showParticipantsRemovalView = false
    @State private var showInteractiveMapFullscreen = false
    @State private var isFavourite = false // Temporairy variable
    @State private var refreshID = UUID()
    @State private var infrastructureAssets = [InfrastructureImageAsset]()
    
    @State private var openAddAPhotoView = false
    
    @State private var organizerInfo: ParticipantInfo?
    @State private var participantsInfo: [ParticipantInfo] = []
    @State private var isLoadingParticipantsInfo = true
    
    @Binding var activity: Activity
    var updateNotificationStatus: (() -> Void)? = nil

    private var defaultPlaceholderAsset: InfrastructureImageAsset {
        .placeholder(sport: Sport.fromJSONName(activity.sport))
    }

    private var firstHeaderAsset: InfrastructureImageAsset {
        infrastructureAssets.first ?? defaultPlaceholderAsset
    }

    private var isPlaceholderHeader: Bool {
        if case .placeholder = firstHeaderAsset { return true }
        return false
    }
    
    private var peopleTaskKey: String {
        let participantsKey = activity.players.map(\.value).joined(separator: "|")
        return "\(activity.organizerID.value)|\(participantsKey)"
    }
    
    var body: some View {
        ZStack {
            /// Interactive map
            if showInteractiveMapFullscreen {
                ActivityDetailsInteractiveMapFullscreen(showInteractiveMapFullscreen: $showInteractiveMapFullscreen, activity: activity, activitiesVM: activitiesVM)
                    .transition(.opacity)
                    .zIndex(1)
            }
            
            /// Activity details
            ZStack {
                ActivityDetailsNavigationBar(
                    headerOpacity: $headerOpacity,
                    activity: $activity,
                    refreshID: $refreshID,
                    participantsInfo: $participantsInfo,
                    openAddAPhotoView: $openAddAPhotoView,
                    showEditView: $showEditView,
                    showParticipantsRemovalView: $showParticipantsRemovalView,
                    removePlayer: { playerId in
                        await activitiesVM.removePlayerFromActivity(
                            activityId: activity.id,
                            playerId: playerId
                        )
                    },
                    afterTapOptions: { showSettingsDialog = true },
                    closeDetails: { dismiss() }
                )
                
                ActivityDetailsScrollContentView(
                    headerOpacity: $headerOpacity,
                    isFavourite: $isFavourite,
                    showInteractiveMapFullscreen: $showInteractiveMapFullscreen,
                    organizerInfo: $organizerInfo,
                    participantsInfo: $participantsInfo,
                    isLoadingParticipantsInfo: $isLoadingParticipantsInfo,
                    isPlaceholderHeader: isPlaceholderHeader,
                    firstHeaderAsset: firstHeaderAsset,
                    infrastructureAssets: infrastructureAssets,
                    activity: activity,
                    updateNotificationStatus: updateNotificationStatus
                )
                .id(refreshID)
                .ignoresSafeArea()
            }
            .background(.customBackgroundSecond)
            .task {
                infrastructureAssets = await activitiesVM.loadInfrastructureImages(for: activity)
                let coordinates = CLLocationCoordinate2D(latitude: activity.location.latitude, longitude: activity.location.longitude)
                await activitiesVM.generatePreview(coordinates: coordinates)
            }
            .task(id: peopleTaskKey) {
                isLoadingParticipantsInfo = true
                organizerInfo = nil
                participantsInfo = []

                async let fetchedOrganizer = activitiesVM.fetchUserInfo(for: activity.organizerID.value)
                async let fetchedParticipants = activitiesVM.participantImagesAndNames(participantIds: activity.players)

                organizerInfo = await fetchedOrganizer
                participantsInfo = await fetchedParticipants
                isLoadingParticipantsInfo = false
            }
            .confirmationDialog("settings_2".localizedFirstCapitalized, isPresented: $showSettingsDialog, titleVisibility: .visible) {
                Button("edit_activity".localizedFirstCapitalized) { showEditView = true }
                Button("remove_participants".localizedFirstCapitalized) { showParticipantsRemovalView = true }
                Button("delete_activity".localizedFirstCapitalized, role: .destructive) { confirmDeletion = true }
                Button("cancel_2".localizedFirstCapitalized, role: .cancel) { }
            }
            .onChange(of: activity) { _, _ in
                refreshID = UUID()
            }
            .alert("delete_this_activity".localizedFirstCapitalized, isPresented: $confirmDeletion) {
                Button("delete".localizedFirstCapitalized, role: .destructive) {
                    Task {
                        await activitiesVM.deleteActivity(activity)
                        dismiss()
                    }
                }
                Button("cancel".localizedFirstCapitalized, role: .cancel) { }
            } message: {
                Text("this_action_can_t".localizedFirstCapitalized)
            }
            .allowsHitTesting(!showInteractiveMapFullscreen)
        }
        .navigationBarBackButtonHidden(true)
        .navigationBarHidden(true)
    }

}

extension UINavigationController {
    open override func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = nil
    }
}

struct ActivityDetails_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            previewContent()
                .preferredColorScheme(.light)
            
            previewContent()
                .preferredColorScheme(.dark)
        }
    }
    
    private static func previewContent() -> some View {
        ActivityDetails(activity: .constant(Activity.mockSamples[0]))
            .withPreviewDependencies()
            .environmentObject(HostingActivitiesVM(serviceActivites: PreviewDependencies.activityService))
            .environmentObject(GoingActivitiesVM(serviceActivites: PreviewDependencies.activityService))
            .environmentObject(
                BookmarkedActivitiesVM(
                    activityService: PreviewDependencies.activityService,
                    session: PreviewDependencies.userSession
                )
            )
            .environmentObject(
                ActivityDetailsVM(
                    session: PreviewDependencies.userSession,
                    activityService: PreviewDependencies.activityService
                )
            )
    }
}
