//
//  ChevronBox.swift
//  SportLink
//
//  Created by Michel Lamothe on 2025-07-02.
//

import SwiftUI

struct ChevronBox<Content: View>: View {
    @Environment(\.isLocked) private var isLocked
    
    let content: Content
    var cornerRadius: CGFloat = 12
    var fillColor: Color = .white
    var borderColor: Color = Color.gray.opacity(0.3)
    var showChevron: Bool = false
    var erreurCouleur: String? = nil

    init(
        cornerRadius: CGFloat = 12,
        fillColor: Color = .customBackground,
        borderColor: Color = Color(.systemGray2),
        showChevron: Bool = false,
        erreurCouleur: String? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.cornerRadius = cornerRadius
        self.fillColor = fillColor
        self.borderColor = borderColor
        self.showChevron = showChevron
        self.content = content()
        self.erreurCouleur = erreurCouleur
    }

    var body: some View {
        HStack {
            content
            Spacer()
            if showChevron && !isLocked {
                Image(systemName: "chevron.down")
                    .foregroundColor(.gray)
            } else if isLocked {
                Image(systemName: "lock")
                    .foregroundColor(.gray)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, minHeight: 50)
        .background(
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(fillColor)
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .stroke(erreurCouleur != nil ? .red : borderColor, lineWidth: 1)
                )
                .shadow(color: Color.gray.opacity(0.1), radius: 2, x: 0, y: 1)
        )
        .padding(.horizontal)
    }
}

