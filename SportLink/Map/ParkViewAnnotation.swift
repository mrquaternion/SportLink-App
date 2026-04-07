//
//  ParkViewAnnotation.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-03-27.
//

import SwiftUI

struct ParkViewAnnotation: View {
    let text: String
    let eventsCount: Int
    let shapeScale: CGFloat
    let triangleYOffset: CGFloat
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                ZStack {
                    ZStack {
                        Circle()
                            .fill(.green)
                            .frame(width: shapeScale, height: shapeScale)
                            .overlay {
                                Image(systemName: "tree.fill")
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
                    
                    CustomTriangle(scale: shapeScale / 2)
                        .fill(.white)
                        .frame(width: shapeScale / 2, height: shapeScale / 2)
                        .offset(y: triangleYOffset)
                }
                .compositingGroup()
                .shadow(radius: 2, y: 3)
                .onTapGesture { action() }
                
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
            
            Text(text)
                .foregroundStyle(.white)
                .font(.footnote.weight(.bold))
                .stroke(color: .black, width: 0.4)
                .frame(width: 120, alignment: .leading)
                .lineLimit(2)
        }
    }
}

struct CustomTriangle: Shape {
    let scale: CGFloat
    
    var vertex1: CGPoint { .init(x: scale / 2, y: scale) }
    var vertex2: CGPoint { .init(x: -scale / 4, y: 0.0) }
    var vertex3: CGPoint { .init(x: 1.25 * scale, y: 0.0) }
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        
        path.move(to: vertex1)
        
        path.addLine(to: vertex2)
        path.addLine(to: vertex3)
        
        path.closeSubpath()
        
        return path
    }
}

#Preview {
    ParkViewAnnotation(text: "Park", eventsCount: 4, shapeScale: 40, triangleYOffset: 16, isSelected: false, action: {})
}

