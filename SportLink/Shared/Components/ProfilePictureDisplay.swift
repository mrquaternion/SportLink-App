//
//  ProfilePictureDisplay.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-26.
//

import SwiftUI
import NukeUI

func profilePictureInitials(firstname: String?, lastname: String?) -> String {
    let fullname = [firstname, lastname]
        .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
        .filter { !$0.isEmpty }
        .joined(separator: " ")

    let trimmedName = fullname.trimmingCharacters(in: .whitespacesAndNewlines)

    let formatter = PersonNameComponentsFormatter()
    if let components = formatter.personNameComponents(from: trimmedName) {
        formatter.style = .abbreviated
        let formattedInitials = formatter.string(from: components)
        if !formattedInitials.isEmpty {
            return formattedInitials
        }
    }

    return String(trimmedName.prefix(2)).uppercased()
}

struct ProfilePictureDisplay<Label: View>: View {
    let image: UIImage?
    let remoteURL: URL?
    let size: CGFloat
    let overlayContent: Label
    let fillColor: Color
    
    init(
        image: UIImage?,
        remoteURL: URL? = nil,
        size: CGFloat,
        fillColor: Color = Color(.systemFill),
        @ViewBuilder overlayContent: () -> Label
    ) {
        self.image = image
        self.remoteURL = remoteURL
        self.size = size
        self.fillColor = fillColor
        self.overlayContent = overlayContent()
    }
    
    var body: some View {
        if let image {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(Circle())
        } else if let remoteURL {
            LazyImage(url: remoteURL) { state in
                if let image = state.image {
                    image
                        .resizable()
                        .scaledToFill()
                        .frame(width: size, height: size)
                        .clipShape(Circle())
                } else {
                    placeholder
                }
            }
            .onDisappear(nil)
        } else {
            placeholder
        }
    }

    private var placeholder: some View {
        Circle()
            .fill(fillColor)
            .frame(width: size, height: size)
            .overlay(overlayContent)
    }
}

#Preview {
    ProfilePictureDisplay(image: nil, size: 180) {
        Image(systemName: "person.crop.circle.badge.plus")
            .font(.system(size: 72))
            .foregroundColor(.secondary)
    }
}
