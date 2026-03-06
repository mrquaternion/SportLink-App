//
//  CustomTabBar.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-16.
//

import SwiftUI

struct CustomTabBar: View {
    @Environment(\.colorScheme) var colourScheme
    
    @Binding var selectedTab: RootTab
    @Binding var isCreatePresented: Bool
    
    var body: some View {
        HStack {
            TabBarButton(
                imageName: selectedTab == .home ? "home_fill" : "home",
                title: "home".localizedFirstCapitalized,
                isSelected: selectedTab == .home
            ) { selectedTab = .home }
            Spacer()
            TabBarButton(
                imageName: selectedTab == .discover ? "discover_fill" : "discover",
                title: "discover".localizedFirstCapitalized,
                isSelected: selectedTab == .discover
            ) { selectedTab = .discover }
            Spacer()
            TabBarButton(
                imageName: selectedTab == .create ? "create_fill" : "create",
                title: "create".localizedFirstCapitalized,
                isSelected: false // modal trigger; not a persistent tab
            ) {  isCreatePresented = true }
            Spacer()
            TabBarButton(
                imageName: selectedTab == .bookings ? "dashboard_fill" : "dashboard",
                title: "bookings".localizedFirstCapitalized,
                isSelected: selectedTab == .bookings
            ) { selectedTab = .bookings }
            Spacer()
            TabBarButton(
                imageName: selectedTab == .profile ? "profile_fill" : "profile",
                title: "profile".localizedFirstCapitalized,
                isSelected: selectedTab == .profile
            ) { selectedTab = .profile }
        }
        .padding(.horizontal)
        .padding(.top, 4)
        .background( // source : https://stackoverflow.com/questions/68765679/swiftui-how-to-show-shadow-only-on-top-side
            Color.customBackgroundComponent
                .shadow(color: Color.black.opacity(0.15), radius: 3, y: 1)
                .mask { Rectangle().padding(.top, -20) }
                .ignoresSafeArea(edges: .bottom)
        )
    }
    
    struct TabBarButton: View {
        @Environment(\.colorScheme) private var colourScheme
        
        let imageName: String
        let title: String
        let isSelected: Bool
        let action: () -> Void
        
        var body: some View {
            VStack(spacing: 3) {
                Image(imageName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 28, height: 28)
                    .foregroundColor(isSelected ? .defaultColourPrimary : (colourScheme == .light ? .gray : .white))
                Text(title)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(isSelected ? .defaultColourPrimary : (colourScheme == .light ? .gray : .white))
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .onTapGesture { action() }
        }
    }
}

#Preview {
    VStack {
        CustomTabBar(selectedTab: .constant(.home), isCreatePresented: .constant(false))
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(.blue)
}
