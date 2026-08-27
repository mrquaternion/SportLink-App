//
//  HostedActivitiesView.swift
//  SportLink
//
//  Created by Michel Lamothe on 2025-07-09.
//

import SwiftUI

struct HostedActivitiesView: View {
    @EnvironmentObject var activitiesVM: ActivityDetailsVM
    @EnvironmentObject var hostingActivitiesVM: HostingActivitiesVM
    @EnvironmentObject var appVM: AppData
    @State private var selectedActivity: Activity? = nil

    var body: some View {
        ScrollView { activitiesSection }
            .scrollIndicators(.hidden)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.customBackgroundSecond)
            .task { hostingActivitiesVM.startListening() }
            .refreshable { await hostingActivitiesVM.refresh() }
    }
    
    var activitiesSection: some View {
        Group {
            if !hostingActivitiesVM.activities.isEmpty {
                LazyVStack(spacing: 20) {
                    ForEach(hostingActivitiesVM.activities) { activite in
                        ActivityCard(activite: activite)
                            .hideJoinButton()
                            .extendedDate()
                            .environment(\.activitySource, .hosting)
                    }
                }
                .padding(20)
            } else if hostingActivitiesVM.hasLoaded {
                GeometryReader { geometry in
                    VStack {
                        Spacer()
                        NoActivityMessage(
                            symbol: "calendar.badge.plus",
                            text: "no_hosted_activity_yet",
                            buttonText: "host_activity",
                            subText: "create_and_invite",
                            tabToGo: .create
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
    HostedActivitiesView()
        .withPreviewDependencies([.activityDetailsVM])
        .environmentObject(HostingActivitiesVM(activityService: PreviewDependencies.activityService))
        .environmentObject(AppData())
}
