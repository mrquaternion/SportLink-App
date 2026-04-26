//
//  DiscoverView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-15.
//

import SwiftUI

struct DiscoverView: View {
    @EnvironmentObject var appVM: AppData
    
    let customNavBarBottomMargin: CGFloat = 36
    let discoverModeSwitchHeight: CGFloat = 45
    
    var body: some View {
        ZStack {
            Group {
                if appVM.selectedDiscoverMode == .list {
                    DiscoverListView()
                        .transition(.move(edge: .leading))
                } else {
                    // DiscoverMapView(bottomMargin: customNavBarBottomMargin)
                    SupabaseMap(bottomMargin: customNavBarBottomMargin, switchButtonHeight: discoverModeSwitchHeight)
                        .transition(.move(edge: .trailing))
                }
            }
            
            VStack {
                Spacer()
                DiscoverModeSwitch(displayMode: $appVM.selectedDiscoverMode, buttonHeight: discoverModeSwitchHeight)
            }
            .padding(.bottom, customNavBarBottomMargin)
        }
        .ignoresSafeArea(.keyboard)
        .animation(.easeInOut, value: appVM.selectedDiscoverMode)
    }
}

#Preview {
    DiscoverView()
        .withPreviewDependencies([.activityDetailsVM])
        .environmentObject(AppData())
        .environmentObject(DiscoverListVM(serviceActivites: PreviewDependencies.activityService))
        .environmentObject(SupabaseMapVM(activityService: PreviewDependencies.activityService))
}
