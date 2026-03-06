//
//  PlaceholderParallaxHeaderView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-16.
//

import SwiftUI

struct PlaceholderParallaxHeaderView: View {
    @Binding var headerOpacity: CGFloat
    let placeholderAsset: InfrastructureImageAsset
    
    let readerHeight: CGFloat = 400
    var spacerHeight: CGFloat { readerHeight + 100 }
    
    var body: some View {
        GeometryReader { geometrie in
            let decalageY = geometrie.frame(in: .global).minY
            let estDefile = decalageY > 0
            
            // compute opacity based on header scroll
            let seuil: CGFloat = 200 // scroll distance to reach max opacity
            let opaciteCalculee = max(0, min(1, -decalageY / seuil))
            
            Spacer()
                .frame(height: estDefile ? spacerHeight + decalageY : spacerHeight)
                .background(
                    Image(uiImage: placeholderAsset.image)
                        .resizable()
                        .scaledToFill()
                    .offset(y: estDefile ? -decalageY : 0)
                )
                .onChange(of: decalageY) { _, _ in
                    withAnimation(.easeInOut(duration: 0.2)) {
                        headerOpacity = opaciteCalculee
                    }
                }
        }
        .frame(height: readerHeight)
    }
}

#Preview {
    PlaceholderParallaxHeaderView(
        headerOpacity: .constant(1.0),
        placeholderAsset: .placeholder(sport: Sport.soccer)
    )
}
