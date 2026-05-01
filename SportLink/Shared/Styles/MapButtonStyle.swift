//
//  MapButtonStyle.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-04-25.
//

import SwiftUI

struct MapFloatingCircularButtonStyle: ButtonStyle {
    let height: CGFloat
    
    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        let opacity = configuration.isPressed ? 0.8 : 1
        configuration.label
            .frame(width: height, height: height)
            .floating(Circle())
            .animation(.easeIn, value: opacity)
            .opacity(opacity)
    }
}

struct MapFloatingAdaptiveButtonStyle: ButtonStyle {
    let height: CGFloat
    var isLoading: Bool
    
    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        let opacity = configuration.isPressed ? 0.8 : 1
        if isLoading {
            configuration.label
                .frame(width: height, height: height)
                .floating(Circle())
                .animation(.easeIn, value: opacity)
                .opacity(opacity)
        } else {
            configuration.label
                .frame(height: height)
                .padding(.horizontal)
                .floating(Capsule())
                .animation(.easeIn, value: opacity)
                .opacity(opacity)
        }
    }
}

struct MapFloatingSportChipButtonStyle: ButtonStyle {
    @Environment(\.colorScheme) var colorScheme
    
    var isSelected: Bool
    
    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal)
            .padding(.vertical, 2)
            .foregroundColor(isSelected ? .white : .primary)
            .background(isSelected ? AnyShapeStyle(.defaultColourSecondary) : AnyShapeStyle(.regularMaterial))
            .clipShape(Capsule())
            .shadow(radius: 1.4, y: 0.7)
    }
}

struct FloatingStyle <S: Shape>: ViewModifier {
    var shape: S
    func body(content: Content) -> some View {
        content
            .regularMaterialBackground()
            .clipShape(shape)
            .shadow(radius: 1.4, y: 0.7)
            .padding(5)
    }
}

private extension View {
    @ViewBuilder
    func regularMaterialBackground() -> some View {
        self.background(.regularMaterial)
    }
    
    func floating<S>(_ shape: S) -> some View where S: Shape {
        modifier(FloatingStyle(shape: shape))
    }
}
