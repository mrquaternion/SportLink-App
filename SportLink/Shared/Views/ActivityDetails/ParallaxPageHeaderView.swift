//
//  ParallaxPageHeaderView.swift
//  SportLink
//
//  Created by Codex on 2026-03-04.
//

import SwiftUI

struct ParallaxPageHeaderView<Content: View>: View {
    @Binding var headerOpacity: CGFloat
    let content: Content
    
    let readerHeight: CGFloat = 400
    var spacerHeight: CGFloat { readerHeight + 100 }

    init(
        headerOpacity: Binding<CGFloat>,
        @ViewBuilder content: () -> Content
    ) {
        self._headerOpacity = headerOpacity
        self.content = content()
    }

    var body: some View {
        GeometryReader { geometrie in
            let decalageY = geometrie.frame(in: .global).minY
            let estDefile = decalageY > 0

            let seuil: CGFloat = 200
            let opaciteCalculee = max(0, min(1, -decalageY / seuil))

            Spacer()
                .frame(height: estDefile ? spacerHeight + decalageY : spacerHeight)
                .background(
                    content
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
    ParallaxPageHeaderView(headerOpacity: .constant(1.0)) {
        Color.gray
    }
}
