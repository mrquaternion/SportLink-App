//
//  GoingActivitiesView.swift
//  SportLink
//
//  Created by Michel Lamothe on 2025-07-08.
//

import SwiftUI

struct GoingActivitiesView: View {

    @EnvironmentObject var goingActivitiesVM: GoingActivitiesVM
    @EnvironmentObject var appVM: AppData
    
    var body: some View {
        ScrollView { activitiesSection }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.customBackgroundSecond)
            .task { goingActivitiesVM.startListening() }
            .refreshable { await goingActivitiesVM.refresh() }
            .onDisappear { goingActivitiesVM.stopListening() }
    }
    
    @ViewBuilder
    var activitiesSection: some View {
        Group {
            if !goingActivitiesVM.activities.isEmpty {
                LazyVStack(spacing: 20) {
                    ForEach(goingActivitiesVM.activities) { activite in
                        ActivityCardRow(activite: activite)
                            .hideJoinButton()
                            .extendedDate()
                            .environment(\.activitySource, .going)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 70) // add space for the tab bar
                .padding(.top, 20) // add space for the top tab
            } else if goingActivitiesVM.hasLoaded {
                GeometryReader { geometry in
                    VStack {
                        Spacer()
                        NoActivityMessage(
                            symbol: "calendar.badge.checkmark",
                            text: "no_going_activity_yet",
                            buttonText: "find_activity",
                            subText: "join_to_start_playing",
                            tabToGo: .discover
                        )
                        Spacer()
                    }
                    .frame(width: geometry.size.width, height: geometry.size.height)
                }
                .frame(minHeight: 650)
            } else {
                Color.clear.frame(minHeight: 650)
            }
        }
    }
}

#Preview {
    let activityService = ActivityService()
    
    GoingActivitiesView()
        .withPreviewDependencies([.activityDetailsVM])
        .environmentObject(GoingActivitiesVM(serviceActivites: activityService))
        .environmentObject(AppData())
}
