//
//  BookmarkedActivitiesView.swift
//  SportLink
//
//  Created by Michel Lamothe on 2025-07-08.
//


import SwiftUI

struct BookmarkedActivitiesView: View {
    @EnvironmentObject var bookmarkedActivitiesVM: BookmarkedActivitiesVM
    @EnvironmentObject var appVM: AppData
    
    var body: some View {
        ScrollView { activitiesSection }
            .scrollIndicators(.hidden)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.customBackgroundSecond)
            .task { bookmarkedActivitiesVM.startListening() }
            .refreshable { await bookmarkedActivitiesVM.refresh() }
    }
    
    @ViewBuilder
    var activitiesSection: some View {
        Group {
            if !bookmarkedActivitiesVM.activities.isEmpty {
                LazyVStack(spacing: 20) {
                    ForEach(bookmarkedActivitiesVM.activities) { activite in
                        ActivityCard(activite: activite)
                            .extendedDate()
                            .environment(\.activitySource, .discover)
                    }
                }
                .padding(20)
            } else if bookmarkedActivitiesVM.hasLoaded {
                GeometryReader { geometry in
                    VStack {
                        Spacer()
                        NoActivityMessage(
                            symbol: "bookmark.slash",
                            text: "no_bookmarked_activity_yet",
                            buttonText: "discover",
                            subText: "browse_and_save",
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
    BookmarkedActivitiesView()
        .withPreviewDependencies([.activityDetailsVM])
        .environmentObject(AppData())
        .environmentObject(
            BookmarkedActivitiesVM(
                activityService: PreviewDependencies.activityService,
                session: PreviewDependencies.userSession
            )
        )
}
