//
//  SearchWalkthroughScreen.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-03-31.
//

import SwiftUI

struct SearchWalkthroughScreen: View {
    @Binding var steps: [SignUpStep]
    
    let shapeHeightRatio: CGFloat = 0.65
    
    var body: some View {
        GeometryReader { geo in
            let shapeHeight = geo.size.height * shapeHeightRatio
            
            ZStack {
                // Background shape
                VStack {
                    QuadShape()
                        .fill(Color(.lightGray))
                        .frame(height: shapeHeight)
                        .ignoresSafeArea()
                    Spacer()
                }
                
                // Illustration
                VStack {
                    Image("exploring-illustration")
                        .resizable()
                        .scaledToFit()
                        .overlay {
                            Image("exploring-illustration-mask")
                                .resizable()
                                .scaledToFit()
                                .opacity(0.5)
                                .blendMode(.darken)
                        }
                    
                    Spacer()
                }
                
                // Content
                VStack(spacing: 20) {
                    Spacer()
                        .frame(height: shapeHeight * 0.75)
                    
                    VStack(spacing: 12) {
                        Text("walkthrough_explore_title".localizedFirstCapitalized)
                            .font(.title.weight(.semibold))
                            .multilineTextAlignment(.center)
                        
                        Text("walkthrough_explore_subtitle".localizedFirstCapitalized)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 24)
                    
                    Spacer()
                    
                    // CTA
                    HStack {
                        // Progress dots
                        HStack(spacing: 8) {
                            Circle().frame(width: 8, height: 8)
                                .foregroundColor(.defaultColourPrimary)
                            Circle().frame(width: 8, height: 8)
                                .foregroundColor(.gray.opacity(0.4))
                            Circle().frame(width: 8, height: 8)
                                .foregroundColor(.gray.opacity(0.4))
                        }
                        
                        Spacer()
                        
                        Image(systemName: "arrow.right")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 48, height: 48)
                            .background(
                                Circle()
                                    .fill(.defaultColourPrimary)
                                    .shadow(color: .black.opacity(0.25), radius: 6, y: 4)
                            )
                            .onTapGesture {
                                steps.append(.walkthrough(.meet))
                            }
                    }
                    .padding(.horizontal)
                }
                .padding()
            }
        }
        .navigationBarBackButtonHidden(true)
    }
}

#Preview {
    SearchWalkthroughScreen(steps: .constant([.walkthrough(.search)]))
}

struct QuadShape: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            // Start top-left
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            // Top-right
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            // Bottom-right
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            // Curved bottom edge back to bottom-left
            path.addQuadCurve(
                to: CGPoint(x: rect.minX, y: rect.maxY),
                control: CGPoint(x: rect.midX, y: rect.maxY * 0.75)
            )
            path.closeSubpath()
        }
    }
}
