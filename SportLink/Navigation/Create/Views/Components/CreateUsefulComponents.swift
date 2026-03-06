//
//  CreateUsefulComponents.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-17.
//

import SwiftUI
import Combine

struct TitleBox: View {
    @Binding var title: String
    @Binding var activeOverlay: ActiveOverlayType
    @Binding var error: String?
    let titleLimit: Int
    
    @FocusState private var isTitleFocused: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            TextField("title_of_the_activity".localizedFirstCapitalized, text: $title)
                .focused($isTitleFocused)
                .padding(.leading)
                .frame(minHeight: 50)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.customBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(
                                    (error == nil ? Color(.systemGray2) : .red),
                                    lineWidth: 1
                                )
                        )
                )
                .onReceive(Just(title)) { _ in limitText(titleLimit) }
                .contentShape(.rect)
                .onTapGesture { isTitleFocused.toggle() }
                .disabled(activeOverlay != .none)
            
            Text(error ?? " ")
                .font(.caption)
                .foregroundStyle(.defaultColourPrimary)
                .padding(.leading, 4)
        }
        .padding(.horizontal)
    }
    
    func limitText(_ upper: Int) {
        if title.count > upper {
            title = String(title.prefix(upper))
        }
    }
}

struct DescriptionBox: View {
    @Binding var description: String
    @Binding var activeOverlay: ActiveOverlayType
    let descriptionLimit: Int
    
    @FocusState private var isDescriptionFocused: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("description".localizedFirstCapitalized)
                .font(.headline)
            
            Text(String(format: NSLocalizedString("max_characters_format", comment: ""), descriptionLimit))
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.bottom, 4)
            
            TextEditor(text: $description)
                .focused($isDescriptionFocused)
                .frame(minHeight: 100)
                .padding(8)
                .scrollContentBackground(.hidden)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.customBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .strokeBorder(Color(.systemGray2), lineWidth: 1)
                        )
                )
                .onReceive(Just(description)) { _ in limitText(descriptionLimit) }
                .contentShape(.rect)
                .onTapGesture { isDescriptionFocused.toggle() }
                .disabled(activeOverlay != .none)
        }
        .padding(.horizontal)
    }
    
    func limitText(_ upper: Int) {
        if description.count > upper {
            description = String(description.prefix(upper))
        }
    }
}
#Preview {
    @Previewable @State var title: String = ""
    @Previewable @State var description: String = ""
    @Previewable @State var overlayType: ActiveOverlayType = .none
    @Previewable @State var titleError: String? = nil
    
    TitleBox(
        title: $title,
        activeOverlay: $overlayType,
        error: $titleError,
        titleLimit: 50
    )
    
    DescriptionBox(
        description: $description,
        activeOverlay: $overlayType,
        descriptionLimit: 4
    )
}
