//
//  InfrastructureViewAnnotation.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-03-27.
//

import SwiftUI

struct InfrastructureViewAnnotation: View {
    let sportName: String
    let eventsCount: Int
    let shapeScale: CGFloat
    let triangleYOffset: CGFloat
    let isSelected: Bool
    let action: () -> Void
    
    @State private var startWobble = false
    
    var sport: Sport {
        Sport.fromJSONName(sportName)
    }
    
    var body: some View {
        ZStack {
            ZStack {
                ZStack {
                    Circle()
                        .fill(.defaultColourPrimary)
                        .frame(width: shapeScale, height: shapeScale)
                        .overlay {
                            Image(systemName: sport.icon)
                                .resizable()
                                .scaledToFit()
                                .frame(width: shapeScale / 2)
                                .foregroundStyle(.white)
                        }
                    
                    Circle()
                        .stroke(lineWidth: 4)
                        .fill(.white)
                        .frame(width: shapeScale, height: shapeScale)
                }
                .zIndex(1)
                .offset(y: isSelected ? -4 : 0)
                .scaleEffect(x: isSelected ? 1.8 : 1, y: isSelected ? 1.8 : 1, anchor: .bottom)
                
                CustomTriangle(scale: shapeScale / 2)
                    .fill(.white)
                    .frame(width: shapeScale / 2, height: shapeScale / 2)
                    .offset(y: triangleYOffset)
            }
            
            if eventsCount != 0 && !isSelected {
                Text("\(eventsCount)")
                    .font(.footnote)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Color(.darkGray))
                    .clipShape(Capsule())
                    .offset(x: shapeScale / 2 - 4, y: -(shapeScale / 2) + 4)
            }
        }
        .compositingGroup()
        .shadow(radius: 2, y: 3)
        .phaseAnimator([0, -12, 10, -6, 3, 0], trigger: isSelected) { content, phase in
            content
                .rotationEffect(.degrees(isSelected ? phase : 0), anchor: .bottom)
        } animation: { phase in
            .spring(response: 0.2, dampingFraction: 0.8)
        }
        .onTapGesture { action() }
    }
}

#Preview {
    @Previewable @State var selected = false
    
    InfrastructureViewAnnotation(
        sportName: "soccer",
        eventsCount: 4,
        shapeScale: 32,
        triangleYOffset: 14,
        isSelected: selected,
        action: { selected.toggle() }
    )
}

