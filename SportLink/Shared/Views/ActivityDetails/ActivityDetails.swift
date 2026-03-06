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
    @State private var showInteractiveMapFullscreen = false
    @State private var isFavourite = false // Temporairy variable
    @State private var refreshID = UUID()
    @State private var infrastructureAssets = [InfrastructureImageAsset]()
    
    @State private var openAddAPhotoView = false
    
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
    
    private var infrastructureObject: Infrastructure? {
        activitiesVM.infrastructureAndPark(for: activity.infrastructureID).0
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
                    title: activity.sport.capitalized,
                    openAddAPhotoView: $openAddAPhotoView
                ) {
                    showSettingsDialog = true
                } closeDetails: { dismiss() }
                
                ActivityDetailsScrollContentView(
                    headerOpacity: $headerOpacity,
                    isFavourite: $isFavourite,
                    showInteractiveMapFullscreen: $showInteractiveMapFullscreen,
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
                infrastructureAssets = await activitiesVM.loadInfrastructureImages(for: activity.infrastructureID)
                await activitiesVM.generatePreview(for: activity.infrastructureID)
            }
            .confirmationDialog("settings_2".localizedFirstCapitalized, isPresented: $showSettingsDialog, titleVisibility: .visible) {
                Button("edit_activity".localizedFirstCapitalized) { showEditView = true }
                Button("delete_activity".localizedFirstCapitalized, role: .destructive) { confirmDeletion = true }
                Button("cancel_2".localizedFirstCapitalized, role: .cancel) { }
            }
            .sheet(isPresented: $showEditView) {
                NavigationStack {
                    EditActivityView(activite: $activity) {
                        refreshID = UUID()
                    }
                    .environmentObject(activityService)
                    .environmentObject(activitiesVM)
                }
            }
            .fullScreenCover(isPresented: $openAddAPhotoView, content: {
                if let infrastructureObject {
                    AddAPhotoView(infrastructure: infrastructureObject)
                } else {
                    ContentUnavailableView(
                        "infrastructure_details".localizedFirstCapitalized,
                        systemImage: "mappin.slash"
                    )
                }
            })
            .onChange(of: activity) { _, _ in
                refreshID = UUID()
            }
            .onChange(of: colourScheme) { _, _ in
                Task { @MainActor in
                    await activitiesVM.generatePreview(for: activity.infrastructureID)
                }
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
                    locationsService: PreviewDependencies.locationService,
                    session: PreviewDependencies.userSession,
                    activityService: PreviewDependencies.activityService
                )
            )
    }
}
