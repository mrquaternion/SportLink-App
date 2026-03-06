//
//  DiscoverView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-15.
//

import SwiftUI

struct DiscoverView: View {
    @EnvironmentObject var appVM: AppVM
    
    let customNavBarBottomMargin: CGFloat = 24
    
    var body: some View {
        ZStack {
            Group {
                if appVM.selectedDiscoverMode == .list {
                    DiscoverListView()
                        .transition(.move(edge: .leading))
                } else {
                    DiscoverMapView(bottomMargin: customNavBarBottomMargin)
                        .transition(.move(edge: .trailing))
                }
            }
            
            VStack {
                Spacer()
                DiscoverModeSwitch(displayMode: $appVM.selectedDiscoverMode)
            }
            .padding(.bottom, customNavBarBottomMargin)
        }
        .ignoresSafeArea(.keyboard)
        .animation(.easeInOut, value: appVM.selectedDiscoverMode)
    }
}

#Preview {
    DiscoverView()
        .withPreviewDependencies([.locationService, .activityDetailsVM])
        .environmentObject(AppVM())
        .environmentObject(
            DiscoverListVM(
                serviceEmplacements: PreviewDependencies.locationService,
                serviceActivites: PreviewDependencies.activityService
            )
        )
}
