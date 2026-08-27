//
//  DiscoverModeSwitch.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-20.
//

import SwiftUI

enum DisplayMode: CaseIterable {
    case list
    case map
}

struct DiscoverModeSwitch: View {
    @Environment(\.colorScheme) var colourScheme
    @Binding var displayMode: DisplayMode
    
    let buttonWidth: CGFloat = 90
    let buttonHeight: CGFloat

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: buttonHeight / 2)
                .fill(.clear)
                .frame(width: buttonWidth * 2 + 30, height: buttonHeight)
                .modifier(MapFloatingRectangularCardModifier(height: buttonHeight, roundedCornersRadius: buttonHeight / 2))

            HStack {
                RoundedRectangle(cornerRadius: buttonHeight / 2)
                    .fill(.defaultColourPrimary)
                    .frame(width: buttonWidth, height: buttonHeight - 10)
                    .offset(x: displayMode == .list ? -buttonWidth/2 - 7.5 : buttonWidth/2 + 7.5)
                    .animation(.easeInOut(duration: 0.3), value: displayMode)
            }

            HStack(spacing: 15) {
                Button {
                    displayMode = .list
                } label: {
                    Text("list".localizedFirstCapitalized)
                        .frame(width: buttonWidth, height: buttonHeight)
                        .foregroundColor(tabTextColor(isSelected: displayMode == .list))
                        .fontWeight(displayMode == .list ? .semibold : .light)
                }

                Button {
                    displayMode = .map
                } label: {
                    Text("map".localizedFirstCapitalized)
                        .frame(width: buttonWidth, height: buttonHeight)
                        .foregroundColor(tabTextColor(isSelected: displayMode == .map))
                        .fontWeight(displayMode == .map ? .semibold : .light)
                }
            }
            .font(.callout)
        }
        .frame(width: buttonWidth * 2 + 30, height: buttonHeight)
    }
    
    private func tabTextColor(isSelected: Bool) -> Color {
        if isSelected {
            return .white
        } else {
            return .secondary
        }
    }
}

#Preview {
    DiscoverModeSwitch(displayMode: .constant(.map), buttonHeight: 45)
}
