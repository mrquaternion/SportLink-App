//
//  UserRow.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-04-24.
//

import SwiftUI

struct UserRow: View {
    let image: UIImage?
    let firstname: String
    let lastname: String
    var size: UserRowSize = .medium
    
    var body: some View {
        HStack(spacing: 8) {
            ProfilePictureDisplay(image: image, size: size.profileImageSize) {
                Text(profilePictureInitials(firstname: firstname, lastname: lastname))
                    .font(.system(size: size.initialsFontSize))
                    .foregroundColor(.secondary)
            }
            
            Text("\(firstname) \(lastname)")
                .font(size.nameFont)
        }
    }
}

enum UserRowSize {
    case small
    case medium
    case large
    
    var profileImageSize: CGFloat {
        switch self {
        case .small: return 24
        case .medium: return 40
        case .large: return 64
        }
    }
    
    var initialsFontSize: CGFloat {
        switch self {
        case .small: return 12
        case .medium: return 18
        case .large: return 28
        }
    }
    
    var nameFont: Font {
        switch self {
        case .small: return .system(size: 14)
        case .medium: return .system(size: 18, weight: .medium)
        case .large: return .system(size: 22, weight: .semibold)
        }
    }
}
