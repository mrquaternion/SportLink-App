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
    @EnvironmentObject var locationDataService: LocationService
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

struct BestStatsView: View {
    @EnvironmentObject var session: UserSession
    
    var body: some View {
        VStack {
            ZStack {
                NavigationLink {
                    StatisticsView(userSession: session)
                        .environmentObject(session)
                } label: {
                    ProfilePictureDisplay(image: session.avatar, size: 150, overlayContent: {
                        Image(systemName: "person.crop.circle.fill")
                            .resizable()
                            .scaledToFit()
                            .foregroundColor(.secondary)
                    })
                }
                .buttonStyle(.plain)
                
                let height: CGFloat = 200
                ProgressBar(
                    points: $session.bestStats.points,
                    levelProgress: $session.bestStats.levelThreshold,
                    sport: $session.bestStats.sport,
                    epaisseurBarreGrise: 6,
                    longueurDash: 2,
                    dashGap: 11,
                    hauteurRectangleOverlay: height + 32
                )
                .frame(height: height)
            }
            .padding(.bottom)
            
            VStack(spacing: 6) {
                (
                    Text("level".localizedFirstCapitalized)
                    +
                    Text(" \(session.bestStats.level): \(session.bestStats.sport.displayName.localizedCapitalized)")
                )
                .font(.title2.weight(.bold))
                
                (
                    Text("this_is_your_most".localizedFirstCapitalized) +
                    Text("click_on_the_image".localizedFirstCapitalized)
                )
                .font(.system(size: 15, weight: .light))
                .multilineTextAlignment(.center)
            }
            .frame(width: UIScreen.main.bounds.width * 0.7)
        }
    }
}

struct HomeView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            HomeView()
                .withPreviewDependencies()
                .environmentObject(NotificationService())
                .environmentObject(AppVM())
                .previewDisplayName("Recommended activities filled")
            
            HomeView()
                .withPreviewDependencies([.userSession, .activityService, .activityDetailsVM])
                .environmentObject(NotificationService())
                .environmentObject(AppVM())
                .previewDisplayName("Recommended activities blank")
        }
    }
}
