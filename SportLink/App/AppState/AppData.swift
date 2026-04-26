//
//  AppData.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-30.
//

import Foundation
import SwiftUI

@MainActor
final class AppData: ObservableObject {
    @Published var selectedTab: RootTab = .discover // default
    @Published var selectedBookingsTab: BookingsTab = .hosting
    @Published var selectedDiscoverMode: DisplayMode = .list
    @Published var isCreatePresented = false
    
    @Published var pendingActivivtyDeepLinkID: String?
    @Published var resolvedActivityNavigation: ActivityNavigation?
}
