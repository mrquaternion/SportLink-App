//
//  HomeView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-12.
//

import SwiftUI
import Firebase

struct HomeView: View {
    @Environment(\.colorScheme) var colourScheme
    @EnvironmentObject var activitiesVM: ActivityDetailsVM
    @EnvironmentObject var notiService: NotificationService
    @EnvironmentObject var createActivityVM: CreateActivityVM
    @EnvironmentObject var appVM: AppData
    @EnvironmentObject var session: UserSession
    
    var unreadCount: Int {
        notiService.notificationItems
            .filter { item in
                let notif = item.0
                return notif.status == .unread
            }
            .count
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 42) {
                BestStatsView()
                    .padding(.top, 24)
            
                VStack(spacing: 32) {
                    ActivityInterestsView(activityInterests: session.activityInterests)
                    SuggestedActivitiesView()
                        .padding(.bottom)
                }
            }
        }
        .scrollIndicators(.hidden)
        .safeAreaBar(edge: .top) { customTopBar }
        .background(.customBackgroundSecond)
    }
    
    @ViewBuilder
    private var customTopBar: some View {
        ZStack {
            Text("home".localizedFirstCapitalized)
                .font(.headline)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: 200)
            
            HStack {
                NavigationLink {
                    JoinedActivityInterestsView(activityInterests: session.joinedActivityInterests)
                        .environmentObject(appVM)
                        .environmentObject(session)
                        .environmentObject(createActivityVM)
                        .hasJoinedInterest(true)
                        .navigationBarBackButtonHidden()
                } label: {
                    Image(systemName: "hand.raised.palm.facing.fill")
                        .font(.system(size: 18, weight: .regular))
                        .frame(width: 44, height: 44)
                        .glassEffect(.clear.interactive(), in: .circle)
                }
                
                Spacer()
                
                NavigationLink {
                    NotificationsView(notificationItems: $notiService.notificationItems)
                        .environmentObject(activitiesVM)
                        .environmentObject(session)
                        .navigationBarBackButtonHidden(true)
                } label: {
                    EmptyView()
                }
                .buttonStyle(BellPressStyle(count: unreadCount))
            }
        }
        .foregroundStyle(.primary)
        .frame(height: 44)
        .padding(.horizontal)
    }
}

struct HomeView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            HomeView()
                .withPreviewDependencies()
                .environmentObject(NotificationService())
                .environmentObject(AppData())
                .previewDisplayName("Recommended activities filled")
            
            HomeView()
                .withPreviewDependencies([.userSession, .activityService, .activityDetailsVM])
                .environmentObject(NotificationService())
                .environmentObject(AppData())
                .previewDisplayName("Recommended activities blank")
        }
    }
}
