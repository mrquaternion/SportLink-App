//
//  PlayWalkthroughScreen.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-03-31.
//

import SwiftUI

struct PlayWalkthroughScreen: View {
    @ObservedObject var vm: SignupVM
    let onComplete: () -> Void
    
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
                    Image("soccer-illustration")
                        .resizable()
                        .scaledToFit()
                        .overlay {
                            Image("soccer-illustration-mask")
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
                        Text("walkthrough_play_title".localizedFirstCapitalized)
                            .font(.title.weight(.semibold))
                            .multilineTextAlignment(.center)
                        
                        Text("walkthrough_play_subtitle".localizedFirstCapitalized)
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
                                .foregroundColor(.gray.opacity(0.4))
                            Circle().frame(width: 8, height: 8)
                                .foregroundColor(.gray.opacity(0.4))
                            Circle().frame(width: 8, height: 8)
                                .foregroundColor(.defaultColourPrimary)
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
                                Task {
                                    await vm.saveProfile()
                                    onComplete()
                                }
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
    PlayWalkthroughScreen(vm: SignupVM(), onComplete: { })
}
