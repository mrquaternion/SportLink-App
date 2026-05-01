//
//  DiscoverListView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-20.
//

import SwiftUI

struct DiscoverListView: View {
    @EnvironmentObject var activitiesVM: ActivityDetailsVM
    @EnvironmentObject var activityService: ActivityService
    @EnvironmentObject var appData: AppData
    @EnvironmentObject var session: UserSession
    @EnvironmentObject var vm: DiscoverListVM
    
    @FocusState private var isSearching: Bool
    @State private var showFilterOverlay = false
    @State private var deepLinkedActivity: Activity?

    private var deepLinkedBinding: Binding<Activity>? {
        guard deepLinkedActivity != nil else { return nil }
        return Binding(
            get: { deepLinkedActivity! },
            set: { deepLinkedActivity = $0 }
        )
    }
    
    private var withDateRange: Bool {
        return vm.filteredStartDate != vm.filteredEndDate
    }
    
    var body: some View {
        ZStack {
            Color(.customBackgroundSecond)
                .ignoresSafeArea()
            
            VStack {
                /// Search bar, filter by sports button, sort button
                filtersAndSort
                    .padding(.top) // Not too close to Dynamic Island
                
                ScrollView {
                    VStack(spacing: 24) {
                        /// Filter by sports box
                        if showFilterOverlay {
                            FilterBox()
                                .padding(.horizontal, 20)
                                .transition(.scale(scale: 1, anchor: .top).combined(with: .opacity))
                        }
                        
                        /// Activities section
                        VStack(spacing: 8) {
                            /// Dates
                            let startDate = formattedDate(vm.filteredStartDate, style: .full)
                            let endDate = formattedDate(vm.filteredEndDate, style: .full)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(startDate)
                                    .font(.headline)
                                
                                if vm.filteredStartDate != vm.filteredEndDate {
                                    Text(endDate)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                
                                Divider()
                                    .background(Color.primary)
                            }
                            .padding(.horizontal, 20)
                            .contentShape(Rectangle())
                            
                            activitiesSection
                        }
                        .contentShape(.rect)
                        .animation(.default, value: showFilterOverlay)
                        .task { vm.startListening() }
                        .task(id: appData.pendingActivivtyDeepLinkID) {
                            guard let activityID = appData.pendingActivivtyDeepLinkID else { return }
                            defer { appData.pendingActivivtyDeepLinkID = nil }
                            
                            do {
                                let (activity, role) = try await vm.verifyExistenceOfActivityIdComingFromDeepLink(
                                    for: activityID,
                                    user: session.user
                                )
                                deepLinkedActivity = activity
                                appData.resolvedActivityNavigation = ActivityNavigation(activity: activity, role: role)
                            } catch {
                                deepLinkedActivity = nil
                                appData.resolvedActivityNavigation = nil
                                print("Deep link failed: \(error)")
                            }
                        }
                        .refreshable { await vm.refresh() }
                        .onDisappear { vm.stopListening() }
                        .navigationDestination(for: ActivityNavigation.self) { navigation in
                            if let activityId = navigation.activity.id,
                               let binding = vm.bindingActivite(id: activityId) {
                                ActivityDetails(activity: binding)
                                    .environmentObject(activitiesVM)
                                    .environmentObject(activityService)
                                    .environmentObject(appData)
                                    .hideEditableButton(!isOrganizer(binding.wrappedValue))
                                    .hideJoinButton(!isAbleToJoin(binding.wrappedValue))
                            }
                        }
                        .navigationDestination(item: $appData.resolvedActivityNavigation) { navigation in
                            if let binding = deepLinkedBinding {
                                ActivityDetails(activity: binding)
                                    .environmentObject(activitiesVM)
                                    .environmentObject(activityService)
                                    .environmentObject(appData)
                                    .hideEditableButton(!isOrganizer(binding.wrappedValue))
                                    .hideJoinButton(!isAbleToJoin(binding.wrappedValue))
                                    .onDisappear {
                                        appData.resolvedActivityNavigation = nil
                                        deepLinkedActivity = nil
                                    }
                            }
                        }
                        .onTapGesture {
                            if showFilterOverlay { showFilterOverlay = false }
                            
                            isSearching = false
                        }
                    }
                }
            }
            .onTapGesture { hideKeyboard() }
        }
        .environmentObject(vm)
    }
    
    private var filtersAndSort: some View {
        HStack(spacing: 8) {
            SearchBar(
                searchText: $vm.searchText,
                showFilterOverlay: $showFilterOverlay,
                filteredDate: $vm.filteredStartDate
            )
            .focused($isSearching)
            .toolbar { toolbarContent }
            
            SortButton(sortOption: $vm.sortOption)
        }
        .padding([.leading, .trailing], 20)
        .padding(.bottom, showFilterOverlay ? 10 : 20)
    }
    
    private var activitiesSection: some View {
        Group {
            if !vm.sortedActivities.isEmpty {
                LazyVStack(spacing: 20) {
                    ForEach(vm.sortedActivities, id: \.id) { activite in
                        ActivityCardRow(activite: activite)
                            .environment(\.activitySource, .discover)
                            .hideJoinButton(!isAbleToJoin(activite))
                            .extendedDate(withDateRange) // if date range, then true
                            .onTapGesture {
                                // debug
                                print("Infrastructure ID: \(activite.location.infrastructureId)")
                            }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 130) // space for the switch
            } else if vm.hasLoaded {
                GeometryReader { geometry in
                    VStack {
                        Spacer()
                        NoActivityMessage(
                            symbol: "figure.run",
                            text: "no_activity_area_yet",
                            buttonText: "create",
                            subText: "be_first_to_organize",
                            tabToGo: .create
                        )
                        Spacer()
                    }
                    .frame(width: geometry.size.width, height: geometry.size.height)
                }
                .frame(minHeight: 550)
            } else {
                Color.clear.frame(minHeight: 550)
            }
        }
    }
    
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .keyboard) {
            Spacer()
            Button {
                UIApplication.shared.sendAction(
                    #selector(UIResponder.resignFirstResponder),
                    to: nil, from: nil, for: nil
                )
            } label: {
                Image(systemName: "keyboard.chevron.compact.down")
            }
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
    DiscoverListView()
        .withPreviewDependencies([.userSession, .activityDetailsVM])
        .environmentObject(AppData())
        .environmentObject(DiscoverListVM(serviceActivites: PreviewDependencies.activityService))
}
