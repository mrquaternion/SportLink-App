//
//  SettingsView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-18.
//

import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) var dismiss
    
    @State private var showSignOutDialog = false
    @State private var showAccountDeletionDialog = false
    @State private var showDeleteNeedsReloginAlert = false
    @State private var showDeleteFailedAlert = false
    @State private var distanceUnit: DistanceUnit = UserDefaults.standard.distanceUnit
    
    private let vm = SettingsVM()
    
    let onLogout: () -> Void
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                settingsSection(title: "settings_preferences") {
                    SettingRow(
                        title: "measurement_unit",
                        actionType: .toggler(
                            value: distanceUnit == .kilometers
                            ? "distance_unit_km".localizedFirstCapitalized
                            : "distance_unit_mi".localizedFirstCapitalized
                        )
                    ) {
                        distanceUnit = (distanceUnit == .kilometers) ? .miles : .kilometers
                        UserDefaults.standard.distanceUnit = distanceUnit
                    }
                }
                
                settingsSection(title: "settings_account") {
                    SettingRow(title: "delete_account", actionType: .permanent()) {
                        showAccountDeletionDialog = true
                    }
                }
                
                settingsSection(title: "support") {
                    SettingRow(title: "contact_us", actionType: .permanent()) {
                        if let url = URL(string: Constants.mailToAddress) {
                            UIApplication.shared.open(url)
                        }
                    }
                }
                
                settingsSection(title: "legal") {
                    SettingRow(title: "privacy_policy", actionType: .navigationOpener) {
                    } destination: {
                        WebView(url: URL(string: Constants.privacyPolicyURL)!)
                            .ignoresSafeArea()
                    }
                    
                    Divider()
                        .padding(.horizontal)
                    
                    SettingRow(title: "terms_of_service", actionType: .navigationOpener) {
                    } destination: {
                        WebView(url: URL(string: Constants.termsOfServiceURL)!)
                            .ignoresSafeArea()
                    }
                    
                    Divider()
                        .padding(.horizontal)
                    
                    SettingRow(title: "open_source_licenses", actionType: .navigationOpener) {
                    } destination: {
                        WebView(url: URL(string: Constants.openSourceLicensesURL)!)
                            .ignoresSafeArea()
                    }
                }
                
                settingsSection(title: "") {
                    SettingRow(title: "log_out", actionType: .permanent(highlighted: true)) {
                        showSignOutDialog = true
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 36)
        }
        .background(.customBackgroundSecond)
        .safeAreaBar(edge: .top) { navigationBar }
        .confirmationDialog("", isPresented: $showSignOutDialog, titleVisibility: .hidden) {
            Button("log_out".localizedFirstCapitalized, role: .destructive) {
                Task {
                    do {
                        let authResult = try AuthenticationManager.shared.getAuthenticatedUserResult()
                        try? await UserService.shared.removeUserFCMToken(for: authResult.uid)
                        try AuthenticationManager.shared.logout()
                        await MainActor.run { onLogout() }
                    } catch {
                        print("Erreur déconnexion: \(error.localizedDescription)")
                    }
                }
            }
            Button("cancel_2".localizedFirstCapitalized, role: .cancel) { }
        } message: {
            Text("log_out_confirmation_message".localizedFirstCapitalized)
        }
        .confirmationDialog(
            "delete_account_confirmation_title".localizedFirstCapitalized,
            isPresented: $showAccountDeletionDialog,
            titleVisibility: .visible
        ) {
            Button("delete".localizedFirstCapitalized, role: .destructive) {
                Task {
                    let result = await vm.deleteUser()
                    switch result {
                    case .deleted:
                        await MainActor.run { onLogout() }
                    case .requiresRecentLogin:
                        await MainActor.run { showDeleteNeedsReloginAlert = true }
                    case .failed:
                        await MainActor.run { showDeleteFailedAlert = true }
                    }
                }
            }
            Button("cancel_2".localizedFirstCapitalized, role: .cancel) { }
        } message: {
            Text("delete_account_confirmation_message".localizedFirstCapitalized)
        }
        .alert("delete_account_reauth_title".localizedFirstCapitalized, isPresented: $showDeleteNeedsReloginAlert) {
            Button("ok".localizedFirstCapitalized, role: .cancel) { }
        } message: {
            Text("delete_account_reauth_message".localizedFirstCapitalized)
        }
        .alert("error".localizedFirstCapitalized, isPresented: $showDeleteFailedAlert) {
            Button("ok".localizedFirstCapitalized, role: .cancel) { }
        } message: {
            Text("delete_account_failed_message".localizedFirstCapitalized)
        }
        .navigationBarBackButtonHidden()
    }
    
    @ViewBuilder
    private func settingsSection<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.localizedFirstCapitalized)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)
            
            VStack(spacing: 0) {
                content()
            }
            .background(.customBackgroundComponent)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .shadow(color: .black.opacity(0.08), radius: 1)
        }
    }
    
    private var navigationBar: some View {
        HStack(alignment: .center) {
            Button(action: { dismiss() }) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .regular))
                    .frame(width: 44, height: 44)
                    .glassEffect(.clear.interactive(), in: .circle)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            Text("settings".localizedFirstCapitalized)
                .font(.headline)
            
            /// Container  to make same space as left side
            HStack() { }
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .foregroundStyle(.primary)
        .frame(height: 44)
        .padding(.horizontal)
    }

}

private enum Constants {
    static let mailToAddress: String = "mailto:hello@sportlinkapp.ca"
    static let privacyPolicyURL: String = "https://sportlink-web.github.io/privacy-policy"
    static let termsOfServiceURL: String = "https://sportlink-web.github.io/terms-and-conditions"
    static let openSourceLicensesURL: String = "https://sportlink-web.github.io/open-source-licenses"
}

#Preview {
    SettingsView(onLogout: { print("Est déconnecté") })
}
