//
//  SortButton.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-13.
//

import SwiftUI

struct SortButton: View {
    @Binding var sortOption: SortOption
    
    private let circleDim: CGFloat = 20
    
    var body: some View {
        Menu {
            Button { sortOption = .dateAscending } label: {
                let selected = sortOption == .dateAscending ? "✓" : ""
                Text(selected + " Time ascending")
            }
            Button { sortOption = .dateDescending } label: {
                let selected = sortOption == .dateDescending ? "✓" : ""
                Text(selected + " Time descending")
            }
            Button { sortOption = .distanceAscending } label: {
                let selected = sortOption == .distanceAscending ? "✓" : ""
                Text(selected + " Distance ascending")
            }
            Button { sortOption = .distanceDescending } label: {
                let selected = sortOption == .distanceDescending ? "✓" : ""
                Text(selected + " Distance descending")
            }
        } label: {
            Image(systemName: "arrow.up.arrow.down")
                .resizable()
                .scaledToFit()
                .frame(width: circleDim, height: circleDim)
                .padding(10)
                .background(
                    Circle()
                        .fill(Color.customBackground)
                )
                .clipShape(Circle())
                .overlay(
                    Circle()
                        .stroke(Color(.systemGray4), lineWidth: 1)
                )
        }
        .tint(.primary)
    }
}

#Preview(traits: .sizeThatFitsLayout) {
    SortButton(sortOption: .constant(.dateAscending))
}
