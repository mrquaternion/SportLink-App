//
//  OverlappingAvatars.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-08-15.
//

import SwiftUI

struct OverlappingAvatars: View {
    @Environment(\.colorScheme) private var colorScheme
    
    let items: [ParticipantInfo]
    let backgroundColor: Color
    var maxShown: Int = 2
    var size: CGFloat = 36
    var overlap: CGFloat = 10
    
    var body: some View {
        let shown = Array(items.prefix(maxShown))
        
        HStack(spacing: -overlap) {
            ForEach(Array(shown.enumerated()), id: \.element.id) { index, participant in
                let grayValue = 0.25 + (Double(index) * 0.12)
                let clamped = min(grayValue, 0.9)
                
                ProfilePictureDisplay(
                    image: participant.image,
                    size: size,
                    fillColor: Color(white: clamped)
                ) {
                    Text(profilePictureInitials(firstname: participant.firstname, lastname: participant.lastname))
                }
                .overlay(
                    Circle()
                        .stroke(backgroundColor, lineWidth: 2)
                )
                .zIndex(Double(index))
            }
            
            if items.count > maxShown {
                moreView(count: items.count - maxShown, backgroundColor: backgroundColor)
            }
        }
    }
    
    private func moreView(count: Int, backgroundColor: Color) -> some View {
        let fillColor: Color = colorScheme == .dark ? .white : .black
        let textColor: Color = colorScheme == .dark ? .black : .white
        
        return ZStack {
            Circle()
                .fill(fillColor)
                .innerShadow(
                    shape: Circle(),
                    color: .white.opacity(colorScheme == .dark ? 0.7 : 0.5),
                    lineWidth: 4, offsetX: 1, offsetY: 2
                )
                .innerShadow(
                    shape: Circle(),
                    color: .black.opacity(colorScheme == .dark ? 0.3 : 0.7),
                    lineWidth: 4, offsetX: -0.5, offsetY: -1.5
                )
            
            Text("+\(count)")
                .font(.footnote.weight(.bold))
                .foregroundStyle(textColor)
        }
        .overlay(
            Circle()
                .stroke(backgroundColor, lineWidth: 2)
        )
        .frame(width: size, height: size)
        .zIndex(Double(maxShown + 1))
    }
}

extension View {
    func innerShadow<S: Shape>(shape: S, color: Color, lineWidth: CGFloat, offsetX: CGFloat, offsetY: CGFloat) -> some View {
        self.overlay(
            shape
                .stroke(color, lineWidth: lineWidth)
                .blur(radius: 3)
                .offset(x: offsetX, y: offsetY)
                .mask(shape)
        )
    }
}

#Preview {
    @Previewable @Environment(\.colorScheme) var colorScheme: ColorScheme
    
    OverlappingAvatars(items: .mock, backgroundColor: colorScheme == .light ? .white : .black)
}
