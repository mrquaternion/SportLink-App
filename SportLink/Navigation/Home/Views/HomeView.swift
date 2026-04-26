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
        ZStack {
            VStack {
                customTopBar
                Spacer()
            }
            .zIndex(1)
            
            ScrollView {
                VStack(spacing: 24) {
                    BestStatsView()
                        .padding(.top, 36)
                
                    Group {
                        SuggestedActivities()
                        
                        if let user = session.user, !user.recentTeammates.isEmpty {
                            TopTeammatesView(teammatesInfo: $session.teammatesInfo)
                        }
                    }
                    .padding(.bottom)
                }
                .padding(.horizontal, 20)
            }
            .padding(.top, 40)
        }
        .background(.customBackgroundSecond)
    }
    
    @ViewBuilder
    private var customTopBar: some View {
        HStack(alignment: .center) {
            HStack {}
                .frame(maxWidth: .infinity, alignment: .leading)
            
            /// Page title
            Text("home".localizedFirstCapitalized)
                .font(.headline)
                .foregroundColor(.primary)
            
            /// Notification button
            NavigationLink {
                NotificationsView(notificationItems: $notiService.notificationItems)
                    .environmentObject(activitiesVM)
                    .environmentObject(session)
                    .navigationBarBackButtonHidden(true)
            } label: {
                NotificationBellTag(count: unreadCount)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .foregroundStyle(.primary)
        .frame(height: 40)
        .padding(.horizontal)
        .background(
            Color.customBackgroundComponent
                .ignoresSafeArea()
                .shadow(color: .black.opacity(0.15), radius: 5)
        )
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
