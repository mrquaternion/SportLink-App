//
//  NotificationRow.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-10.
//

import SwiftUI

struct NotificationRow<Destination: View>: View {
    let notification: AppNotification
    let activity: Activity?
    let rowAction: NotificationRowAction
    @Binding var showContent: Bool
    var onSheetTap: () -> Void
    var onActivityDetailsTap: () -> Void
    var destination: () -> Destination
    
    @State private var hasPressed = false
    
    var body: some View {
        Group {
            switch rowAction {
            case .sheet:
                GestureButtonScrollView(
                    actionAppui: { hasPressed = true },
                    tempsAppuiLong: 0,
                    actionAppuiLong: {},
                    actionFin: {},
                    actionRelachement: {
                        hasPressed = true
                        
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                            showContent = true
                            onSheetTap()
                        }
                    }
                ) {
                    rowContent
                }
                
            case .activityDetails:
                NavigationLink {
                    destination()
                } label: {
                    rowContent
                }
                .buttonStyle(.plain)
                .onLongPressGesture(
                    minimumDuration: 0,
                    maximumDistance: 20,
                    perform: {},
                    onPressingChanged: { pressing in
                        if !hasPressed {
                            hasPressed = pressing
                        }
                        
                        if !pressing {
                            hasPressed = true
                            showContent = true
                            onActivityDetailsTap()
                        }
                    }
                )
                .simultaneousGesture(
                    TapGesture().onEnded {
                        hasPressed = true
                        showContent = true
                        onActivityDetailsTap() // your side effect on tap
                    }
                )
            }
        }
        .onChange(of: showContent) { _, newValue in
            if !newValue { hasPressed = false }
        }
    }
    
    private var rowContent: some View {
        notification.type.view(notification: notification, activity: activity)
            .contentShape(Rectangle())
            .background(
                Rectangle()
                    .fill(hasPressed ? Color(.systemGray3) : .clear)
            )
    }
}
