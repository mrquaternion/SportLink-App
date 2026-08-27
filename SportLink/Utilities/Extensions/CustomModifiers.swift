//
//  Modificateurs.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-21.
//

import Foundation
import SwiftUI

private struct HideJoinButtonKey: EnvironmentKey {
    static let defaultValue = false
}

private struct IsComingFromNotificationsKey: EnvironmentKey {
    static let defaultValue = false
}

private struct HideEditableButtonKey: EnvironmentKey {
    static let defaultValue = false
}

private struct ExtendedDateKey: EnvironmentKey {
    static let defaultValue = false
}

private struct IsInFavouriteViewKey: EnvironmentKey {
    static let defaultValue = false
}

private struct HasJoinedInterestKey: EnvironmentKey {
    static let defaultValue = false
}

private struct isLockedKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var hideJoinButton: Bool {
        get { self[HideJoinButtonKey.self] }
        set { self[HideJoinButtonKey.self] = newValue }
    }
    
    var isComingFromNotifications: Bool {
        get { self[IsComingFromNotificationsKey.self] }
        set { self[IsComingFromNotificationsKey.self] = newValue }
    }
    
    var hideEditableButton: Bool {
        get { self[HideEditableButtonKey.self] }
        set { self[HideEditableButtonKey.self] = newValue }
    }
    
    var extendedDate: Bool {
        get { self[ExtendedDateKey.self] }
        set { self[ExtendedDateKey.self] = newValue }
    }
    
    var isInFavouriteView: Bool {
        get { self[IsInFavouriteViewKey.self] }
        set { self[IsInFavouriteViewKey.self] = newValue }
    }
    
    var hasJoinedInterest: Bool {
        get { self[HasJoinedInterestKey.self] }
        set { self[HasJoinedInterestKey.self] = newValue }
    }
    
    var isLocked: Bool {
        get { self[isLockedKey.self] }
        set { self[isLockedKey.self] = newValue }
    }
}

extension View {
    func hideJoinButton(_ hide: Bool = true) -> some View {
        environment(\.hideJoinButton, hide)
    }
    
    func isComingFromNotifications(_ isComing: Bool = false) -> some View {
        environment(\.isComingFromNotifications, isComing)
    }
    
    func hideEditableButton(_ hide: Bool = true) -> some View {
        environment(\.hideEditableButton, hide)
    }
    
    func extendedDate(_ extended: Bool = true) -> some View {
        environment(\.extendedDate, extended)
    }
    
    func isInFavouriteView(_ isIn: Bool = false) -> some View {
        environment(\.isInFavouriteView, isIn)
    }
    
    func hasJoinedInterest(_ joined: Bool = false) -> some View {
        environment(\.hasJoinedInterest, joined)
    }
    
    func isLocked(_ locked: Bool = false) -> some View {
        environment(\.isLocked, locked)
    }
}
