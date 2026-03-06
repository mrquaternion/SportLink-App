//
//  CustomControls.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-29.
//

import SwiftUI

struct CarouselView<Content: View>: View {
    let pageCount: Int
    @Binding var currentIndex: Int
    @ViewBuilder let content: () -> Content

    var body: some View {
        GeometryReader { geometry in
            HStack(spacing: 0) {
                content()
                    .frame(width: geometry.size.width)
            }
            .frame(width: geometry.size.width, alignment: .leading)
            .offset(x: -CGFloat(currentIndex) * geometry.size.width)
            .animation(.spring(duration: 0.7), value: currentIndex)
        }
    }
}

struct GestureButtonScrollView<Label: View>: View {
    var style: StyleGestureButtonScrollView
    var releaseAction: () -> Void
    var label: () -> Label
    
    init(
        actionAppui: @escaping () -> Void = {},
        tempsAppuiLong: TimeInterval = 1,
        actionAppuiLong: @escaping () -> Void = {},
        actionFin: @escaping () -> Void = {},
        actionRelachement: @escaping () -> Void = {},
        etiquette: @escaping () -> Label
    ) {
        self.style = StyleGestureButtonScrollView(
            actionAppui: actionAppui,
            tempsAppuiLong: tempsAppuiLong,
            actionAppuiLong: actionAppuiLong,
            actionFin: actionFin
        )
        self.releaseAction = actionRelachement
        self.label = etiquette
    }
    
    var body: some View {
        Button(action: releaseAction, label: label)
            .buttonStyle(style)
    }
}

