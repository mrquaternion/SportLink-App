//
//  AppData.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-30.
//

import Foundation
import SwiftUI

enum AppRoute: Hashable {
    case activityDetails(activityID: String)
}

@MainActor
final class AppData: ObservableObject {
    @Published var selectedTab: RootTab = .home // default
    @Published var selectedBookingsTab: BookingsTab = .hosting // default
    @Published var selectedDiscoverMode: DisplayMode = .list // default
    @Published var creationMode: CreationMode = .activity // default
    @Published var isCreatePresented = false
    @Published var navigationPath = NavigationPath()
    @Published var pendingActivivtyDeepLinkID: String?
    @Published var resolvedActivityNavigation: ActivityNavigation?
    
    func openActivityFromDeepLink(_ activityID: String) {
        let trimmed = activityID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        
        selectedTab = .discover
        selectedDiscoverMode = .list
        
        // Clear nested pushes (chat/details...) then open the requested activity.
        navigationPath = NavigationPath()
        navigationPath.append(AppRoute.activityDetails(activityID: trimmed))
    }
    
    func openMapFromDeepLink() {
        selectedTab = .discover
        selectedDiscoverMode = .map
        navigationPath = NavigationPath()
        pendingActivivtyDeepLinkID = nil
        resolvedActivityNavigation = nil
    }
}
