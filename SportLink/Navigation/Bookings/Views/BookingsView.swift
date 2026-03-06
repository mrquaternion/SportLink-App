//
//  BookingsView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-15.
//

import SwiftUI

enum BookingsTab: String, CaseIterable {
    case hosting
    case going
    case bookmarked

    var localizedTitle: String {
        rawValue.localizedFirstCapitalized
    }
    
    var order: Int {
        switch self {
        case .hosting: 1
        case .going: 2
        case .bookmarked: 3
        }
    }
}

struct BookingsView: View {
    
    @EnvironmentObject var activitesVM: ActivityDetailsVM
    @EnvironmentObject var activityService: ActivityService
    @EnvironmentObject var appVM: AppVM
    
    @Namespace var line
    
    @StateObject private var hostingActivitiesVM: HostingActivitiesVM
    @StateObject private var goingActivitiesVM: GoingActivitiesVM
    @StateObject private var bookmarkedActivitiesVM: BookmarkedActivitiesVM
    
    init(locationService: LocationService, activityService: ActivityService, session: UserSession) {
        self._hostingActivitiesVM = StateObject(wrappedValue: HostingActivitiesVM(
            serviceActivites: activityService,
        ))
        
        self._goingActivitiesVM = StateObject(wrappedValue: GoingActivitiesVM(
            serviceActivites: activityService
        ))
        
        self._bookmarkedActivitiesVM = StateObject(wrappedValue: BookmarkedActivitiesVM(
            activityService: activityService,
            session: session
        ))
    }
    
    var body: some View {
        NavigationStack {
            VStack {
                HStack(alignment: .center) {
                    HStack() { }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    
                    Text("your_activities".localizedFirstCapitalized)
                        .font(.headline)
                    
                    HStack() { }
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .foregroundStyle(.primary)
                .padding(.horizontal)
                .padding(.top, 10)
                
                BookingsSegmentedViewRepresentable(selectedTab: $appVM.selectedBookingsTab)
                    .environmentObject(hostingActivitiesVM)
                    .environmentObject(goingActivitiesVM)
                    .environmentObject(bookmarkedActivitiesVM)
            }
            .background(.customBackgroundComponent)
            .navigationDestination(for: ActivityNavigation.self) { navigation in
                activityDetailView(for: navigation)
                    .environmentObject(activityService)
                    .environmentObject(activitesVM)
                    .environmentObject(appVM)
            }
        }
    }
    
    @ViewBuilder
    private var content: some View {
        VStack(spacing: 0) {
            /// Header
            VStack(spacing: 20) {
                /// Title
                Text("your_activities".localizedFirstCapitalized)
                    .font(.headline)
                    .foregroundColor(.primary)
                    .padding(.top, 10)
                
                /// Custom Tab Bar
                HStack {
                    ForEach(BookingsTab.allCases, id: \.self) { tab in
                        VStack {
                            Button {
                                withAnimation {
                                    appVM.selectedBookingsTab = tab
                                }
                            } label: {
                                Text(tab.localizedTitle)
                                    .font(.headline)
                                    .foregroundColor(appVM.selectedBookingsTab == tab ? .primary : .gray)
                            }
                            .frame(maxWidth: .infinity)
                            
                            ZStack {
                                Rectangle().fill(.defaultColourPrimary)
                                    .frame(height: 1)
                                    .opacity(0)
                                
                                if appVM.selectedBookingsTab == tab {
                                    Rectangle().fill(.defaultColourPrimary)
                                        .frame(height: 1)
                                        .matchedGeometryEffect(id: "tab", in: line)
                                }
                            }
                        }
                    }
                }
            }
            .background(.customBackgroundComponent)
            
            // TabView with pages
            TabView(selection: $appVM.selectedBookingsTab) {
                HostedActivitiesView()
                    .environmentObject(hostingActivitiesVM)
                    .tag(BookingsTab.hosting)
                
                GoingActivitiesView()
                    .environmentObject(goingActivitiesVM)
                    .tag(BookingsTab.going)
                
                BookmarkedActivitiesView()
                    .environmentObject(bookmarkedActivitiesVM)
                    .tag(BookingsTab.bookmarked)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
        }
        
    }
    
    @ViewBuilder
    private func activityDetailView(for navigation: ActivityNavigation) -> some View {
        switch navigation.role {
        case .hosting:
            if let binding = hostingActivitiesVM.bindingActivite(id: navigation.activity.id!) {
                ActivityDetails(activity: binding)
                    .environmentObject(hostingActivitiesVM)
                    .hideEditableButton(false)
                    .hideJoinButton(true)
            }
            
        case .going:
            if let binding = goingActivitiesVM.bindingActivite(id: navigation.activity.id!) {
                ActivityDetails(activity: binding)
                    .environmentObject(goingActivitiesVM)
                    .hideEditableButton(true)
                    .hideJoinButton(true)
            }
            
        case .discover:
            if let binding = bookmarkedActivitiesVM.bindingActivite(id: navigation.activity.id!) {
                ActivityDetails(activity: binding)
                    .environmentObject(bookmarkedActivitiesVM)
                    .hideEditableButton(true)
                    .isInFavouriteView(true)
            }
        }
    }
}

#Preview {
    BookingsView(
        locationService: PreviewDependencies.locationService,
        activityService: PreviewDependencies.activityService,
        session: PreviewDependencies.userSession
    )
    .withPreviewDependencies([.activityDetailsVM])
    .environmentObject(AppVM())
}
