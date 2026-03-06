//
//  ActivityNavigation.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-23.
//

import Foundation
import SwiftUI

enum ActivityRole: Hashable {
    case discover   // includes list, map, bookmarked
    case hosting
    case going
}

struct ActivityNavigation: Hashable {
    let activity: Activity
    let role: ActivityRole
}

private struct ActivitySourceKey: EnvironmentKey {
    static let defaultValue: ActivityRole = .hosting
}

extension EnvironmentValues {
    var activitySource: ActivityRole {
        get { self[ActivitySourceKey.self] }
        set { self[ActivitySourceKey.self] = newValue }
    }
}
