//
//  ProfilePictureDisplay.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-26.
//

import SwiftUI

struct ProfilePictureDisplay<Label: View>: View {
    let image: UIImage?
    let size: CGFloat
    let overlayContent: Label
    
    init(
        image: UIImage?,
        size: CGFloat,
        @ViewBuilder overlayContent: () -> Label
    ) {
        self.image = image
        self.size = size
        self.overlayContent = overlayContent()
    }
    
    var body: some View {
        if let image {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(Circle())
        } else {
            Circle()
                .fill(.tertiary)
                .frame(width: size)
                .overlay(
                    overlayContent
                )
        }
    }
}

#Preview {
    ProfilePictureDisplay(image: nil, size: 180) {
        Image(systemName: "person.crop.circle.badge.plus")
            .font(.system(size: 72))
            .foregroundColor(.secondary)
    }
}
