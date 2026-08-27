//
//  SearchBar.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-12.
//

import SwiftUI

struct SearchBar: View {
    @Binding var searchText: String
    @Binding var showFilterOverlay: Bool
    @FocusState.Binding var isFocused: Bool

    private let height: CGFloat = 42
    
    var body: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .resizable()
                .scaledToFit()
                .frame(width: 18, height: 18)
                .foregroundStyle(.primary)
                .padding(.trailing, 4)
            
            TextField("search_by_title_or".localizedFirstCapitalized, text: $searchText)
                .autocorrectionDisabled(true)
                .simultaneousGesture(
                    TapGesture().onEnded {
                        if showFilterOverlay {
                            showFilterOverlay = false
                        }
                    }
                )
                .overlay(
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color.secondary)
                        .padding(.trailing, 2)
                        .opacity(searchText.isEmpty ? 0.0 : 1.0)
                        .onTapGesture {
                            UIApplication.shared.terminerEditage()
                            searchText = ""
                        }
                    , alignment: .trailing
                )
                .focused($isFocused)
        }
        .font(.subheadline)
        .foregroundStyle(.primary)
        .frame(height: height)
        .padding(.horizontal)
        .contentShape(.rect)
        .background(
            RoundedRectangle(cornerRadius: 25)
                .strokeBorder(Color(.systemGray4), lineWidth: 1)
                .background(Color.customBackground.cornerRadius(25))
        )
        .onTapGesture { isFocused = true }
    }
}

#Preview(traits: .sizeThatFitsLayout) {
    @Previewable @FocusState var isFocused: Bool

    SearchBar(
        searchText: .constant("dsdsd"),
        showFilterOverlay: .constant(false),
        isFocused: $isFocused
    )
}
