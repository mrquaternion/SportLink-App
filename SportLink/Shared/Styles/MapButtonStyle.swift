//
//  MapButtonStyle.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-04-25.
//

import SwiftUI

enum MapFloatingLayout {
    /// Extra spacing added around floating material controls by the shared floating style.
    static let outerPadding: CGFloat = 4
}

struct MapFloatingRectangularCardModifier: ViewModifier {
    let height: CGFloat
    var roundedCornersRadius: CGFloat = 16
    
    @ViewBuilder
    func body(content: Content) -> some View {
        content
            .floating(RoundedRectangle(cornerRadius: roundedCornersRadius))
    }
}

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
    var isSelected: Bool
    
    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        let opacity = configuration.isPressed ? 0.8 : 1
        
        configuration.label
            .padding(.horizontal)
            .padding(.vertical, 2)
            .foregroundColor(isSelected ? .white : .primary)
            .floating(
                Capsule(),
                background: isSelected ? AnyShapeStyle(.defaultColourSecondary) : AnyShapeStyle(.regularMaterial)
            )
            .animation(.easeIn, value: opacity)
            .opacity(opacity)
    }
}

struct FloatingStyle<S: Shape>: ViewModifier {
    var shape: S
    var background: AnyShapeStyle = AnyShapeStyle(.regularMaterial)
    
    func body(content: Content) -> some View {
        content
            .floatingBackground(shape, background: background)
    }
}

private extension View {
    @ViewBuilder
    func floatingBackground<S: Shape>(_ shape: S, background: AnyShapeStyle) -> some View {
        self
            .background(background, in: shape)
            .clipShape(shape)
            .padding(MapFloatingLayout.outerPadding)
    }
    
    func floating<S>(_ shape: S, background: AnyShapeStyle = AnyShapeStyle(.regularMaterial)) -> some View where S: Shape {
        modifier(FloatingStyle(shape: shape, background: background))
    }
}
