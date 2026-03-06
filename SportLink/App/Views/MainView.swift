import SwiftUI
import MapKit

enum RootTab: Int {
    case home, discover, create, bookings, profile
}

struct MainView: View {
    @EnvironmentObject var locationService: LocationService
    @EnvironmentObject var activityService: ActivityService
    @EnvironmentObject var notificationService: NotificationService
    
    @StateObject private var appVM = AppVM()
    @StateObject private var session: UserSession
    @StateObject private var activitiesVM: ActivityDetailsVM
    
    @StateObject private var discoverListVM: DiscoverListVM // keep high so filters persist across tab changes
    @StateObject private var discoverMapVM: DiscoverMapVM
    @StateObject var createActivityVM: CreateActivityVM
    
    
    let onLogout: () -> Void
    
    init(locationService: LocationService, activityService: ActivityService, onLogout: @escaping () -> Void) {
        let session = UserSession(locationsService: locationService)
        self._session = StateObject(wrappedValue: session)
        self._activitiesVM = StateObject(wrappedValue: ActivityDetailsVM(locationsService: locationService, session: session, activityService: activityService))
        self._discoverListVM = StateObject(wrappedValue: DiscoverListVM(
            serviceEmplacements: locationService,
            serviceActivites: activityService
        ))
        self._discoverMapVM = StateObject(wrappedValue: DiscoverMapVM(
            locationService: locationService,
            activityService: activityService
        ))
        self._createActivityVM = StateObject(wrappedValue: CreateActivityVM(activityService: activityService))
        self.onLogout = onLogout
    }

    var body: some View {
        NavigationStack {
            Group {
                if session.isReady {
                    mainContent
                } else {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .ignoresSafeArea(.keyboard, edges: .bottom)
            .fullScreenCover(isPresented: $appVM.isCreatePresented) {
                CreateActivityView()
                    .environmentObject(appVM)
                    .environmentObject(session)
                    .environmentObject(notificationService)
                    .environmentObject(createActivityVM)
            }
        }
        .task { session.start() }
        .onChange(of: appVM.selectedTab) { oldValue, newValue in
            if newValue == .create {
                appVM.isCreatePresented = true
                if oldValue != .create {
                    appVM.selectedTab = oldValue
                }
            }
        }
    }
    
    @ViewBuilder
    private var mainContent: some View {
        VStack(spacing: 0) {
            Group {
                switch appVM.selectedTab {
                case .home:
                    HomeView()
                        .environmentObject(activityService)
                        .environmentObject(activitiesVM)
                        .environmentObject(appVM)
                        .environmentObject(session)
                case .discover:
                    DiscoverView()
                        .environmentObject(discoverListVM)
                        .environmentObject(discoverMapVM)
                        .environmentObject(activitiesVM)
                        .environmentObject(appVM)
                        .environmentObject(createActivityVM)
                case .create:
                    Color.clear // never directly visible
                case .bookings:
                    BookingsView(locationService: locationService, activityService: activityService, session: session)
                        .environmentObject(activitiesVM)
                        .environmentObject(appVM)
                case .profile:
                    ProfileView(onLogout: onLogout)
                        .environmentObject(session)
                }
            }
      
            CustomTabBar(
                selectedTab: $appVM.selectedTab,
                isCreatePresented: $appVM.isCreatePresented
            )
        }
    }

}


#Preview {
    MainView(
        locationService: PreviewDependencies.locationService,
        activityService: PreviewDependencies.activityService,
        onLogout: { print("Non déconnecté") }
    )
    .withPreviewDependencies([.locationService, .activityService])
    .environmentObject(NotificationService())
}
