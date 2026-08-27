//
//  OverlaySauvegarde.swift
//  SportLink
//
//  Created by Michel Lamothe on 2025-07-17.
//

import SwiftUI

struct ValidationSuccessOverlay: View {
    let text: String
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 60))
                .foregroundColor(.green)

            Text(text.localizedFirstCapitalized)
                .font(.headline)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(.ultraThinMaterial)
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.15), radius: 3)
        .transition(.scale.combined(with: .opacity))
    }
}

#Preview {
    ValidationSuccessOverlay(text: "informations_enregistr_es")
}
