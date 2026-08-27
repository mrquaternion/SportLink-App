//
//  DiscoverView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-15.
//

import SwiftUI

struct DiscoverView: View {
    @EnvironmentObject var appVM: AppData
    
    let tabBarBottomMargin: CGFloat = 12
    let discoverModeSwitchHeight: CGFloat = 45
    
    var body: some View {
        ZStack {
            Group {
                if appVM.selectedDiscoverMode == .list {
                    DiscoverListView()
                        .transition(.move(edge: .leading))
                } else {
                    // DiscoverMapView(bottomMargin: customNavBarBottomMargin)
                    SupabaseMap(bottomMargin: tabBarBottomMargin, switchButtonHeight: discoverModeSwitchHeight)
                        .transition(.move(edge: .trailing))
                }
            }
            
            VStack(spacing: .zero) {
                Spacer()
                DiscoverModeSwitch(displayMode: $appVM.selectedDiscoverMode, buttonHeight: discoverModeSwitchHeight)
            }
            .padding(.bottom, tabBarBottomMargin)
        }
        .ignoresSafeArea(.keyboard)
        .animation(.easeInOut, value: appVM.selectedDiscoverMode)
    }
}

#Preview {
    DiscoverView()
        .withPreviewDependencies([.activityDetailsVM])
        .environmentObject(AppData())
        .environmentObject(DiscoverListVM(activityService: PreviewDependencies.activityService))
        .environmentObject(SupabaseMapVM(activityService: PreviewDependencies.activityService))
}
