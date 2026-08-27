import SwiftUI
import MapKit
import UserNotifications

enum RootTab: Int, Hashable {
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
        self._discoverListVM = StateObject(wrappedValue: DiscoverListVM(activityService: activityService))
        self._supabaseMapVM = StateObject(wrappedValue: SupabaseMapVM(activityService: activityService))
        self._createActivityVM = StateObject(wrappedValue: CreateActivityVM(activityService: activityService))
        self.onLogout = onLogout
    }

    var body: some View {
        NavigationStack(path: $appData.navigationPath) {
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
                CreateView()
                    .environmentObject(appData)
                    .environmentObject(session)
                    .environmentObject(createActivityVM)
            }
            .navigationDestination(for: AppRoute.self) { route in
                appRouteDestination(route)
            }
            .navigationDestination(for: ActivityNavigation.self) { navigation in
                if let activityID = navigation.activity.id {
                    ActivityDetailsRouteHost(
                        activityID: activityID,
                        activitiesVM: activitiesVM,
                        activityService: activityService,
                        isInFavouriteView: appData.selectedTab == .bookings
                            && appData.selectedBookingsTab == .bookmarked
                    )
                    .environmentObject(appData)
                }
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
        TabView(selection: $appData.selectedTab) {
            Tab("home".localizedFirstCapitalized, systemImage: "house", value: RootTab.home) {
                HomeView()
                    .environmentObject(activityService)
                    .environmentObject(activitiesVM)
                    .environmentObject(createActivityVM)
                    .environmentObject(appData)
                    .environmentObject(session)
            }
            
            Tab("discover".localizedFirstCapitalized, systemImage: "magnifyingglass", value: RootTab.discover) {
                DiscoverView()
                    .environmentObject(discoverListVM)
                    .environmentObject(activitiesVM)
                    .environmentObject(appData)
                    .environmentObject(session)
                    .environmentObject(createActivityVM)
                    .environmentObject(supabaseMapVM)
            }
            
            Tab("create".localizedFirstCapitalized, systemImage: "plus.circle", value: RootTab.create) {
                Color.clear
            }
            
            Tab("bookings".localizedFirstCapitalized, systemImage: "calendar", value: RootTab.bookings) {
                BookingsView(activityService: activityService, session: session)
                    .environmentObject(activitiesVM)
                    .environmentObject(appData)
                    .environmentObject(discoverListVM)
                    .environmentObject(createActivityVM)
            }
            
            Tab("profile".localizedFirstCapitalized, systemImage: "person", value: RootTab.profile) {
                ProfileView(onLogout: onLogout)
                    .environmentObject(session)
            }
        }
        .tint(.defaultColourPrimary)
    }
    
    @ViewBuilder
    private func appRouteDestination(_ route: AppRoute) -> some View {
        switch route {
        case .activityDetails(let activityID):
            ActivityDetailsRouteHost(
                activityID: activityID,
                activitiesVM: activitiesVM,
                activityService: activityService,
                isInFavouriteView: false
            )
            .environmentObject(appData)
        }
    }

}

private struct ActivityDetailsRouteHost: View {
    let activityID: String
    @ObservedObject var activitiesVM: ActivityDetailsVM
    @ObservedObject var activityService: ActivityService
    let isInFavouriteView: Bool
    
    @State private var activity: Activity?
    @State private var loadError: String?
    
    var body: some View {
        Group {
            if let activity {
                ActivityDetails(activity: binding(for: activity))
                    .environmentObject(activitiesVM)
                    .environmentObject(activityService)
                    .hideEditableButton(!isOrganizer(activity))
                    .hideJoinButton(!isAbleToJoin(activity))
                    .isInFavouriteView(isInFavouriteView)
            } else if let loadError {
                Text(loadError)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.customBackgroundSecond)
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.customBackgroundSecond)
            }
        }
        .task(id: activityID) {
            await loadActivity()
        }
    }
    
    private func binding(for fallback: Activity) -> Binding<Activity> {
        Binding(
            get: { activity ?? fallback },
            set: { activity = $0 }
        )
    }
    
    private func loadActivity() async {
        do {
            let fetched = try await FirestoreActivityRepository.shared.fetchActivityByID(for: activityID)
            activity = fetched
            loadError = nil
        } catch {
            activity = nil
            loadError = "unable_to_load_activity".localizedFirstCapitalized
            print("Failed to load activity from route (\(activityID)): \(error)")
        }
    }
    
    private func isAbleToJoin(_ activity: Activity) -> Bool {
        guard let uid = try? AuthenticationManager.shared.getAuthenticatedUserResult().uid else { return false }
        let userID = uid.toUserID
        return userID != activity.organizerID && !activity.players.contains(userID)
    }
    
    private func isOrganizer(_ activity: Activity) -> Bool {
        guard let uid = try? AuthenticationManager.shared.getAuthenticatedUserResult().uid else { return false }
        return uid.toUserID == activity.organizerID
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
