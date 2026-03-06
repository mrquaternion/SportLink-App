//
//  SettingRow.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-28.
//

import SwiftUI

enum SettingRowType {
    case toggler(value: String)
    case permanent(highlighted: Bool = false)
    case navigationOpener
}

struct SettingRow: View {
    let title: String
    let actionType: SettingRowType
    let action: () -> Void
    private let destinationBuilder: () -> AnyView
    
    init(
        title: String,
        actionType: SettingRowType,
        action: @escaping () -> Void,
        @ViewBuilder destination: @escaping () -> some View = { EmptyView() }
    ) {
        self.title = title
        self.actionType = actionType
        self.action = action
        
        if case .navigationOpener = actionType {
            self.destinationBuilder = { AnyView(destination()) }
        } else {
            self.destinationBuilder = { AnyView(EmptyView()) }
        }
    }
    
    var body: some View {
        switch actionType {
        case let .toggler(value):
            SettingRowBase(
                title: title,
                trailingText: value,
                highlighted: false,
                action: action
            )
        case let .permanent(highlighted):
            SettingRowBase(
                title: title,
                trailingText: nil,
                highlighted: highlighted,
                action: action
            )
        case .navigationOpener:
            SettingRowNavigationOpener(
                title: title,
                action: action,
                destinationBuilder: destinationBuilder
            )
        }
    }
}

private struct SettingRowBase: View {
    @State private var isPressed = false
    
    let title: String
    let trailingText: String?
    let highlighted: Bool
    let action: () -> Void
    
    var body: some View {
        GestureButtonScrollView(
            actionAppui: {
                withAnimation {
                    isPressed = true
                    action()
                }
            },
            tempsAppuiLong: 0,
            actionAppuiLong: {},
            actionFin: { withAnimation { isPressed = false } },
            actionRelachement: { isPressed = true }
        ) {
            HStack(spacing: 10) {
                Text(title.localizedFirstCapitalized)
                    .font(.body)
                    .foregroundStyle(highlighted ? .defaultColourSecondary : .primary)
                
                Spacer()
                
                if let trailingText {
                    Text(trailingText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .background(isPressed ? Color(.systemGray4) : .customBackgroundComponent)
    }
}

private struct SettingRowNavigationOpener: View {
    @State private var isPressed = false
    @State private var didReleaseInside = false
    @State private var showSettingRowDetails = false
    
    let title: String
    let action: () -> Void
    let destinationBuilder: () -> AnyView
    
    var body: some View {
        GestureButtonScrollView(
            actionAppui: {
                didReleaseInside = false
                isPressed = true
                action()
            },
            tempsAppuiLong: 0,
            actionAppuiLong: {},
            actionFin: {
                // if touch ended outside, clear pressed state.
                if !didReleaseInside {
                    isPressed = false
                }
            },
            actionRelachement: {
                didReleaseInside = true
                isPressed = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                    showSettingRowDetails = true
                }
            }
        ) {
            HStack(spacing: 10) {
                Text(title.localizedFirstCapitalized)
                    .font(.body)
                    .foregroundStyle(.primary)
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .background(isPressed ? Color(.systemGray4) : .customBackgroundComponent)
        .navigationDestination(isPresented: $showSettingRowDetails) {
            destinationBuilder()
        }
        .onChange(of: showSettingRowDetails) { _, newValue in
            if !newValue { isPressed = false }
        }
    }
}
