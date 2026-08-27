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
    @EnvironmentObject var createActivityVM: CreateActivityVM
    @EnvironmentObject var appVM: AppData
    
    @Namespace var line
    
    @StateObject private var hostingActivitiesVM: HostingActivitiesVM
    @StateObject private var goingActivitiesVM: GoingActivitiesVM
    @StateObject private var bookmarkedActivitiesVM: BookmarkedActivitiesVM
    @StateObject private var pastBookingsVM: PastBookingsVM
    
    init(activityService: ActivityService, session: UserSession) {
        self._hostingActivitiesVM = StateObject(wrappedValue: HostingActivitiesVM(
            activityService: activityService
        ))
        
        self._goingActivitiesVM = StateObject(wrappedValue: GoingActivitiesVM(
            activityService: activityService
        ))
        
        self._bookmarkedActivitiesVM = StateObject(wrappedValue: BookmarkedActivitiesVM(
            activityService: activityService,
            session: session
        ))
        
        self._pastBookingsVM = StateObject(wrappedValue: PastBookingsVM(
            activityService: activityService
        ))
    }
    
    var body: some View {
        VStack {
            customTopBar
            
            BookingsSegmentedViewRepresentable(selectedTab: $appVM.selectedBookingsTab)
                .environmentObject(hostingActivitiesVM)
                .environmentObject(goingActivitiesVM)
                .environmentObject(bookmarkedActivitiesVM)
        }
        .background(.customBackgroundComponent)
        .ignoresSafeArea(edges: .bottom)
    }
    
    private var customTopBar: some View {
        ZStack {
            Text("your_activities".localizedFirstCapitalized)
                .font(.headline)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: 200)
            
            HStack {
                Spacer()
                
                NavigationLink {
                    PastBookingsView()
                        .environmentObject(pastBookingsVM)
                        .environmentObject(createActivityVM)
                        .environmentObject(appVM)
                } label: {
                    Image(systemName: "clock.arrow.trianglehead.counterclockwise.rotate.90")
                        .font(.system(size: 18, weight: .regular))
                        .frame(width: 44, height: 44)
                        .glassEffect(.clear.interactive(), in: .circle)
                }
            }
        }
        .foregroundStyle(.primary)
        .frame(height: 44)
        .padding(.horizontal)
    }
}

#Preview {
    BookingsView(
        activityService: PreviewDependencies.activityService,
        session: PreviewDependencies.userSession
    )
    .withPreviewDependencies([.activityDetailsVM])
    .environmentObject(AppData())
}
