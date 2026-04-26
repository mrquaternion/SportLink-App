import SwiftUI
import MapKit
import UserNotifications

enum RootTab: Int {
    case home, discover, create, bookings, profile
}

struct MainView: View {
    @EnvironmentObject var activityService: ActivityService
    @EnvironmentObject var appData: AppData

    @StateObject private var session: UserSession
    @StateObject private var activitiesVM: ActivityDetailsVM
    
    @StateObject private var discoverListVM: DiscoverListVM // keep high so filters persist across tab changes
    @StateObject var supabaseMapVM: SupabaseMapVM
    @StateObject var createActivityVM: CreateActivityVM
    
    let onLogout: () -> Void
    
    init(activityService: ActivityService, onLogout: @escaping () -> Void) {
        let session = UserSession()
        self._session = StateObject(wrappedValue: session)
        self._activitiesVM = StateObject(wrappedValue: ActivityDetailsVM(
            session: session,
            activityService: activityService
        ))
        self._discoverListVM = StateObject(wrappedValue: DiscoverListVM(serviceActivites: activityService))
        self._supabaseMapVM = StateObject(wrappedValue: SupabaseMapVM(activityService: activityService))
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
            .fullScreenCover(isPresented: $appData.isCreatePresented) {
                CreateActivityView()
                    .environmentObject(appData)
                    .environmentObject(session)
                    .environmentObject(createActivityVM)
            }
        }
        .onChange(of: appData.selectedTab) { oldValue, newValue in
            if newValue == .create {
                appData.isCreatePresented = true
                if oldValue != .create {
                    appData.selectedTab = oldValue
                }
            }
        }
        .task { session.start() }
        .task {
            let center = UNUserNotificationCenter.current()
            let settings = await center.notificationSettings()
            
            if settings.authorizationStatus == .notDetermined {
                let granted = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
                if granted == true {
                    UIApplication.shared.registerForRemoteNotifications()
                }
            } else if settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional {
                UIApplication.shared.registerForRemoteNotifications()
            }
        }
    }
    
    @ViewBuilder
    private var mainContent: some View {
        VStack(spacing: 0) {
            Group {
                switch appData.selectedTab {
                case .home:
                    HomeView()
                        .environmentObject(activityService)
                        .environmentObject(activitiesVM)
                        .environmentObject(appData)
                        .environmentObject(session)
                case .discover:
                    DiscoverView()
                        .environmentObject(discoverListVM)
                        .environmentObject(activitiesVM)
                        .environmentObject(appData)
                        .environmentObject(session)
                        .environmentObject(createActivityVM)
                        .environmentObject(supabaseMapVM)
                case .create:
                    Color.clear // never directly visible
                case .bookings:
                    BookingsView(activityService: activityService, session: session)
                        .environmentObject(activitiesVM)
                        .environmentObject(appData)
                case .profile:
                    ProfileView(onLogout: onLogout)
                        .environmentObject(session)
                }
            }
      
            CustomTabBar(
                selectedTab: $appData.selectedTab,
                isCreatePresented: $appData.isCreatePresented
            )
        }
    }

}


#Preview {
    MainView(
        activityService: PreviewDependencies.activityService,
        onLogout: { print("Non déconnecté") }
    )
    .withPreviewDependencies([.activityService])
    .environmentObject(AppData())
}
