//
//  SuggestedActivitiesView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-25.
//

import SwiftUI

struct SuggestedActivitiesView: View {
    @EnvironmentObject var session: UserSession
    @EnvironmentObject var appVM: AppData
    @EnvironmentObject var activitiesVM: ActivityDetailsVM
    @State private var showPopover = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 10) {
                title
                cardDivider
            }
            .padding(.horizontal, 20)
            
            VStack(spacing: 14) {
                if session.activities.isEmpty {
                    NoActivityMessage(
                        symbol: "binoculars.fill",
                        text: "no_recommendations_yet",
                        buttonText: "explore",
                        subText: "be_first_to_explore",
                        tabToGo: .discover,
                        style: .homeCard
                    ) 
                } else {
                    ScrollView(.horizontal) {
                        LazyHStack(spacing: 20) {
                            ForEach(Array(session.activities).enumerated(), id: \.offset) { idx, activite in
                                ActivityCard(activite: activite)
                                    .environment(\.activitySource, .discover)
                                    .hideJoinButton(!isAbleToJoin(activite))
                                    .frame(width: UIScreen.main.bounds.width * 0.9)
                                    .padding(.leading, idx == 0 ? 20 : 0)
                            }
                        }
                        .padding(.bottom, 4)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .scrollBounceBehavior(.basedOnSize)
                    .scrollIndicators(.hidden)
                }
            }
        }
    }
    
    private func isAbleToJoin(_ activity: Activity) -> Bool {
        guard let uid = try? AuthenticationManager.shared.getAuthenticatedUserResult().uid else { return false }
        
        let userID = uid.toUserID
        return userID != activity.organizerID && !activity.players.contains(userID)
    }
    
    @ViewBuilder
    private var title: some View {
        HStack {
            Text("recommanded_activites".localizedFirstCapitalized)
                .font(.title2.weight(.semibold))
            Spacer()
            Button {
                self.showPopover = true
            } label: {
                Image(systemName: "info.circle")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 18, height: 18)
                    .padding(.trailing, 4)
            }
            .foregroundStyle(.secondary)
            .popover(isPresented: $showPopover,
                     attachmentAnchor: .point(.bottom),
                     arrowEdge: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("how_recommendations_work".localizedFirstCapitalized)
                        .font(.callout.weight(.semibold))

                    Text("your_recommended_activities_are".localizedFirstCapitalized)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .frame(width: 300)
                .padding(16)
                .presentationCompactAdaptation(.popover)
            }
        }
    }
    
    private var cardDivider: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.08))
            .frame(height: 1)
    }
}

#Preview {
    SuggestedActivitiesView()
        .withPreviewDependencies([.activityService, .userSession, .activityDetailsVM])
        .environmentObject(NotificationService())
        .environmentObject(AppData())
}
