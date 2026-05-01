//
//  NotificationsView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-23.
//

import SwiftUI

struct NotificationsView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var notificationsService: NotificationService
    @EnvironmentObject var activitiesVM: ActivityDetailsVM
    @EnvironmentObject var activityService: ActivityService

    
    @Binding var notificationItems: [(AppNotification, Activity?)]
    
    @State private var isOverlayActive: Bool = false
    @State private var page = 0
    
    @State private var notificationBeingProcessed: AppNotification? = nil
    @State private var notificationIndexBeingProcessed: Int? = nil
    @State private var activityOfNotificationBeingProcessed: Activity? = nil
    @State private var participantInfosForSheet: [ParticipantInfo] = []
    @State private var participantFetchTask: Task<Void, Never>? = nil
    
    @State private var selectedIDsForSheet: Set<ParticipantInfo> = []
    @State private var losers: [ParticipantInfo] = []
    @State private var winners: [ParticipantInfo] = []
    @State private var hasNoWinner = false
    @State private var noWinnerReason: NoWinnerReason? = nil
    
    @State private var sheetHeight: CGFloat = 300
    @State private var showNotificationContent = false
    
    var body: some View {
        ZStack {
            headerSection
                .zIndex(1)
            
            /// Space from the header & notifications list
            VStack(spacing: 0) {
                HStack { }
                    .frame(height: 44)
                
                notificationsList
            }
        }
        .sheet(isPresented: $isOverlayActive, onDismiss: { showNotificationContent = false })  {
            // check if there's a notification where the trailing swipe action as been triggered
            // display the customized content of the notification depending of its type
            if
                let notif = notificationBeingProcessed,
                let index = notificationIndexBeingProcessed
            {
                NotificationSheetSkeleton(notif: notif, page: $page) { pageIndex in
                    notif.type.sheetContent(
                        notification: notif,
                        activity: activityOfNotificationBeingProcessed,
                        participantInfos: $participantInfosForSheet,
                        selectedIDs: $selectedIDsForSheet,
                        pageIndex: pageIndex,
                        winners: $winners,
                        losers: $losers,
                        hasNoWinner: $hasNoWinner,
                        noWinnerReason: $noWinnerReason,
                        onSelectNoWinner: handleNoWinnerSelection,
                        onClearNoWinner: clearNoWinnerSelection
                    )
                } onFinish: {
                    changeNotificationStatus(for: notif, at: index, newStatus: .confirmed)
                    isOverlayActive = false
                }
                .onPreferenceChange(HeightPreferenceKey.self) { height in
                    sheetHeight = height + 80 // padding buffer
                }
                .presentationDetents([
                    .height(sheetHeight)
                ])
                .presentationDragIndicator(.visible)
                .onDisappear {
                    participantFetchTask?.cancel()
                    participantFetchTask = nil
                    participantInfosForSheet = []
                    selectedIDsForSheet = []
                    notificationBeingProcessed = nil
                    notificationIndexBeingProcessed = nil
                    activityOfNotificationBeingProcessed = nil
                    page = 0
                    hasNoWinner = false
                    noWinnerReason = nil
                }
            }
        }
        .background(
            Color.customBackgroundSecond
                .ignoresSafeArea()
                .shadow(color: .black.opacity(0.15), radius: 5)
        )
    }
    
    private var headerSection: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.primary)
                }
                .frame(width: 20, height: 20)
                
                Spacer()
                
                Text("notifications".localizedFirstCapitalized)
                    .font(.headline)
                    .foregroundColor(.primary)
                
                Spacer()
                
                HStack { }
                    .frame(width: 20, height: 20)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .padding(.horizontal, 20)
            .background(
                Color.customBackgroundComponent
                    .ignoresSafeArea()
                    .shadow(color: .black.opacity(0.15), radius: 5)
            )
            
            Spacer()
        }
    }
    
    private var notificationsList: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(Array(notificationItems.enumerated()), id: \.1.0.id) { index, item in
                    let notification = item.0
                    let activity = item.1
                    
                    NotificationRow(
                        notification: notification,
                        activity: activity,
                        rowAction: notification.type.rowAction,
                        showContent: $showNotificationContent,
                        onSheetTap: {
                            beginReview(for: notification, at: index, activity: activity)
                        },
                        onActivityDetailsTap: {
                            changeNotificationStatus(for: notification, at: index, newStatus: .read)
                        },
                        destination: {
                            rowDestination(for: notification, at: index, activity: activity)
                        }
                    )
                }
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    @ViewBuilder
    private func rowDestination(for notification: AppNotification, at index: Int, activity: Activity?) -> some View {
        if let activity {
            ActivityDetails(activity: .constant(activity), updateNotificationStatus: {
                changeNotificationStatus(for: notification, at: index, newStatus: .confirmed)
            })
            .onDisappear { showNotificationContent = false }
            .environmentObject(activitiesVM)
            .environmentObject(activityService)
            .hideEditableButton()
            .isComingFromNotifications(true)
        } else {
            NotificationLoadingRow(notification: notification)
        }
    }
    
    /**
        The `Task` logic is necessary because here, we are fetching photos and on bad network, this can take some time. Thus, the user
        has totally the time to 1. swipe another notification 2. trigger the swipe's action. In that case, race conditions happen.
     */
    @MainActor
    private func beginReview(for notification: AppNotification, at index: Int, activity: Activity?) {
        participantFetchTask?.cancel()
        participantFetchTask = nil
        
        participantInfosForSheet = []
        selectedIDsForSheet = []
        winners = []
        losers = []
        hasNoWinner = false
        noWinnerReason = nil
        page = 0
        
        notificationBeingProcessed = notification
        notificationIndexBeingProcessed = index
        activityOfNotificationBeingProcessed = activity
        
        guard let activity else {
            isOverlayActive = true
            return
        }
        
        // must include the organizer too
        let allParticipants: [UserID] = activity.players + [activity.organizerID]
        participantFetchTask = Task {
            let infos = await activitiesVM.participantImagesAndNames(participantIds: allParticipants)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                participantInfosForSheet = infos
                selectedIDsForSheet = Set(defaultSelectedParticipants(infos, organizerID: activity.organizerID))
                isOverlayActive = true
            }
            changeNotificationStatus(for: notification, at: index, newStatus: .read)
        }
    }
    
    /**
        Change the notification status that can potentially trigger some back-end cloud functions.
     */
    private func changeNotificationStatus(for notif: AppNotification, at index: Int, newStatus: NotificationStatus) {
        let newStatus: NotificationStatus = newStatus
        var revertStatus: NotificationStatus = .unread
        
        switch newStatus {
        case .unread:
            break
        case .read:
            revertStatus = .unread
        case .confirmed:
            revertStatus = .read
        }
        
        notificationItems[index].0.status = newStatus
        notificationsService.syncAppIconBadgeCount()
        
        // preview safety
        if ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1" {
            return
        }
        
        Task {
            do {
                try await NotificationRepository.shared.markNotificationStatus(for: notif, newStatus: newStatus, winners: winners)
            } catch {
                notificationItems[index].0.status = revertStatus
                notificationsService.syncAppIconBadgeCount()
                print("Failed to update notification as \(revertStatus.rawValue): \(error)")
            }
        }
    }

    private func handleNoWinnerSelection(_ reason: NoWinnerReason) {
        hasNoWinner = true
        noWinnerReason = reason
        winners = []
        losers = selectedParticipantsForSheet()
    }

    private func clearNoWinnerSelection() {
        guard hasNoWinner else { return }
        hasNoWinner = false
        noWinnerReason = nil
    }

    private func selectedParticipantsForSheet() -> [ParticipantInfo] {
        participantInfosForSheet.filter { selectedIDsForSheet.contains($0) }
    }

    private func defaultSelectedParticipants(_ participants: [ParticipantInfo], organizerID: UserID) -> [ParticipantInfo] {
        participants.filter { $0.id == organizerID.value }
    }
}

#Preview {
    @Previewable @State var items: [(AppNotification, Activity?)] = [
        (AppNotification.mockSample, Activity.mockSamples[0]),
        (AppNotification.mockSample, Activity.mockSamples[1]),
    ]
    
    NotificationsView(notificationItems: $items)
        .withPreviewDependencies([.userSession, .activityDetailsVM, .activityService])
        .environmentObject(NotificationService())
}
