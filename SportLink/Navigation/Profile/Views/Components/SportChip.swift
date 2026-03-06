//
//  SportChip.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-17.
//

import SwiftUI

struct SportChip<C: ShapeStyle>: View {
    let sport: Sport
    let style: C
    let isOutline: Bool
    
    var body: some View {
        Label {
            Text(sport.displayName.capitalized)
        } icon: {
            Image(systemName: sport.icon)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .modifier(ChipStyle(style: style, isOutline: isOutline))
        .foregroundColor(isOutline ? .gray : .white)
    }
}

struct ChipStyle<C: ShapeStyle>: ViewModifier {
    let style: C
    let isOutline: Bool
    
    func body(content: Content) -> some View {
        Group {
            if isOutline {
                content.background(Capsule().stroke(style, lineWidth: 1))
            } else {
                content.background(Capsule().fill(style))
            }
        }
    }
}
