//
//  ActivityDetails.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-20.
//

import SwiftUI
import MapKit
import FirebaseFirestore

struct ActivityDetails: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colourScheme

    @EnvironmentObject var activitiesVM: ActivityDetailsVM
    @EnvironmentObject var activityService: ActivityService

    @State private var headerOpacity: CGFloat = 0
    @State private var showEditView = false
    @State private var confirmDeletion = false
    @State private var showParticipantsRemovalView = false
    @State private var showInteractiveMapFullscreen = false
    @State private var isFavourite = false // Temporairy variable
    @State private var infrastructureAssets = [InfrastructureImageAsset]()
    
    @State private var openAddAPhotoView = false
    
    @State private var organizerInfo: ParticipantInfo?
    @State private var participantsInfo: [ParticipantInfo] = []
    @State private var isLoadingParticipantsInfo = true
    @State private var activityListener: ListenerRegistration?
    @State private var listenedActivityID: String?
    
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
                    .animation(.snappy, value: showInteractiveMapFullscreen)
                    .transition(.blurReplace)
                    .zIndex(1)
            }
            
            /// Activity details
            ActivityDetailsScrollContentView(
                headerOpacity: $headerOpacity,
                isFavourite: $isFavourite,
                showInteractiveMapFullscreen: $showInteractiveMapFullscreen,
                openAddAPhotoView: $openAddAPhotoView,
                showParticipantsRemovalView: $showParticipantsRemovalView,
                organizerInfo: $organizerInfo,
                participantsInfo: $participantsInfo,
                isLoadingParticipantsInfo: $isLoadingParticipantsInfo,
                isPlaceholderHeader: isPlaceholderHeader,
                firstHeaderAsset: firstHeaderAsset,
                infrastructureAssets: infrastructureAssets,
                activity: activity,
                updateNotificationStatus: updateNotificationStatus
            )
            .ignoresSafeArea()
            .sheet(isPresented: $showParticipantsRemovalView) {
                NavigationStack {
                    ParticipantsRemovalSheetView(
                        participants: $participantsInfo,
                        removePlayer: { playerID in
                            await activitiesVM.removePlayerFromActivity(
                                activityId: activity.id,
                                playerId: playerID
                            )
                        }
                    )
                }
            }
            .fullScreenCover(isPresented: $openAddAPhotoView) {
                AddAPhotoView(location: activity.location)
            }
            .safeAreaBar(edge: .top) {
                ActivityDetailsNavigationBar(
                    activity: $activity,
                    isFavourite: $isFavourite,
                    showEditView: $showEditView,
                    closeDetails: { dismiss() }
                )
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
        .onAppear {
            startActivityListenerIfNeeded()
        }
        .onChange(of: activity.id) { _, _ in
            startActivityListenerIfNeeded()
        }
        .onDisappear {
            if !showEditView && !openAddAPhotoView {
                stopActivityListener()
            }
        }
        .fullScreenCover(isPresented: $showEditView) {
            EditActivityView(
                activity: activity,
                confirmDeletion: $confirmDeletion,
                onSaved: { savedActivity in
                    activity = savedActivity
                }
            )
        }
    }

    private func startActivityListenerIfNeeded() {
        guard let activityID = activity.id else { return }
        guard listenedActivityID != activityID else { return }

        stopActivityListener()
        listenedActivityID = activityID
        activityListener = Firestore.firestore()
            .collection("activities")
            .document(activityID)
            .addSnapshotListener { snapshot, error in
                if let error {
                    print("Activity details listener error: \(error)")
                    return
                }

                guard let snapshot, snapshot.exists else { return }

                do {
                    let dto = try snapshot.data(as: ActivityDTO.self)
                    var updatedActivity = dto.toActivity()
                    updatedActivity.id = snapshot.documentID

                    Task { @MainActor in
                        guard activity.id == updatedActivity.id else { return }
                        activity = updatedActivity
                    }
                } catch {
                    print("Activity details listener mapping error: \(error)")
                }
            }
    }

    private func stopActivityListener() {
        activityListener?.remove()
        activityListener = nil
        listenedActivityID = nil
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
            .environmentObject(HostingActivitiesVM(activityService: PreviewDependencies.activityService))
            .environmentObject(GoingActivitiesVM(activityService: PreviewDependencies.activityService))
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
