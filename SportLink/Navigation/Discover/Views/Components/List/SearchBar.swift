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
    @Binding var filteredDate: Date
    
    @FocusState private var isSearchBarFocus: Bool
    
    var body: some View {
        HStack {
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
                            .padding()
                            .offset(x: 10)
                            .opacity(searchText.isEmpty ? 0.0 : 1.0)
                            .onTapGesture {
                                UIApplication.shared.terminerEditage()
                                searchText = ""
                            }
                        , alignment: .trailing
                    )
                    .focused($isSearchBarFocus)
            }
            .frame(maxHeight: .infinity)
            .padding(.vertical, 10)
            .padding(.leading)
            .contentShape(.rect)
            .onTapGesture { isSearchBarFocus.toggle() }
                
            FilterButton(showFilterOverlay: $showFilterOverlay, filteredDate: $filteredDate)
                .padding(.vertical, 10)
                .padding(.trailing)
        }
        .font(.subheadline)
        .foregroundStyle(.primary)
        .frame(height: 55)
        .background(
            RoundedRectangle(cornerRadius: 25)
                .strokeBorder(Color(.systemGray4), lineWidth: 2)
                .background(Color.customBackground.cornerRadius(25))
        )
    }
}

#Preview(traits: .sizeThatFitsLayout) {
        SearchBar(
            searchText: .constant("dsdsd"),
            showFilterOverlay: .constant(false),
            filteredDate: .constant(.now),
        )
}
