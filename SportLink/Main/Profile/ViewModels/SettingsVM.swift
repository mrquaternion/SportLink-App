//
//  SettingsVM.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-28.
//

import Foundation

@MainActor
final class SettingsVM {
    
    func deleteUser() async -> DeleteAccountResult {
        await AuthenticationManager.shared.deleteUserPermanently()
    }
}
