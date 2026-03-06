//
//  TextFields.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-25.
//

import SwiftUI

struct SimpleField: View {
    @Binding var text: String
    let placeholder: String
    @Binding var error: String?
    
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField(placeholder, text: $text)
            .autocapitalization(.none)
            .focused($isFocused)
            .frame(height: 20)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 12)
            .padding(.vertical, 14)
            .contentShape(RoundedRectangle(cornerRadius: 10)) // makes the whole shape tappable
            .onTapGesture { isFocused = true }
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(error != nil ? .red : Color(.systemGray4), lineWidth: 1)
            )
            .accessibilityIdentifier("champDeTexte")
    }
}

struct PasswordFieldWithEye: View {
    @Binding var text: String
    let placeholder: String
    @Binding var isVisible: Bool
    @Binding var error: String?

    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 12) {
            Group {
                if isVisible {
                    TextField(placeholder, text: $text)
                        .textContentType(.password)
                        .accessibilityIdentifier("champAvecOeilDesactive")
                    
                    Button {
                        isVisible.toggle()
                        isFocused = true
                    } label: {
                        Image(systemName: isVisible ? "eye" : "eye.slash")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 20, height: 20)
                            .foregroundColor(.secondary)
                    }
                    .accessibilityIdentifier("basculerVisibiliteMDP")
                } else {
                    SecureField(placeholder, text: $text)
                        .textContentType(.password)
                        .accessibilityIdentifier("champAvecOeilActive")
                    
                    Button {
                        isVisible.toggle()
                        isFocused = true
                    } label: {
                        Image(systemName: isVisible ? "eye" : "eye.slash")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 20, height: 20)
                            .foregroundColor(.secondary)
                    }
                    .accessibilityIdentifier("basculerVisibiliteMDP")
                }
            }
            .textInputAutocapitalization(.never)
            .focused($isFocused)
        }
        .frame(height: 20)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 12)
        .padding(.vertical, 14)
        .contentShape(RoundedRectangle(cornerRadius: 10))
        .onTapGesture { isFocused = true }
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(error != nil ? .red : Color(.systemGray4), lineWidth: 1)
        )
    }
}
