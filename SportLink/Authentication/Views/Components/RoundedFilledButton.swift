//
//  RoundedRedButton.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-07.
//

import SwiftUI

struct RoundedFilledButton<Label: View>: View {
    let height: CGFloat
    let fill: Color
    let textColour: Color
    let isTappable: Bool
    let action: () -> Void
    let label: Label
    
    init(
        height: CGFloat = 40,
        fill: Color = Color(hex: "#E26578"),
        textColour: Color = .white,
        isTappable: Bool = true,
        action: @escaping () -> Void,
        @ViewBuilder label: () -> Label
    ) {
        self.height = height
        self.fill = fill
        self.textColour = textColour
        self.isTappable = isTappable
        self.action = action
        self.label = label()
    }
    
    var body: some View {
        Button(action: action) {
            label
                .font(.system(.headline, weight: .bold))
                .foregroundStyle(textColour)
                .frame(height: height)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 24)
                        .fill(isTappable ? fill : .gray)
                )
        }
        .disabled(!isTappable)
    }
}

struct RoundedStrokeButton<Label: View>: View {
    let height: CGFloat
    let fill: Color
    let strokeColor: Color?
    let strokeWidth: CGFloat
    let action: () -> Void
    let label: Label
    
    init(
        height: CGFloat = 40,
        fill: Color = .white,
        strokeColor: Color? = nil,
        strokeWidth: CGFloat = 1,
        action: @escaping () -> Void,
        @ViewBuilder label: () -> Label
    ) {
        self.height = height
        self.fill = fill
        self.strokeColor = strokeColor
        self.strokeWidth = strokeWidth
        self.action = action
        self.label = label()
    }
    
    var body: some View {
        Button(action: action) {
            label
                .font(.system(.headline, weight: .semibold))
                .foregroundStyle(Color.primary)
                .frame(height: height)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 24)
                        .fill(fill)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(
                            strokeColor ?? .clear,
                            lineWidth: strokeColor == nil ? 0 : strokeWidth
                        )
                )
        }
    }
}

extension Color {
    init(hex: String) {
        let scanner = Scanner(string: hex)
        _ = scanner.scanString("#")

        var rgb: UInt64 = 0
        scanner.scanHexInt64(&rgb)

        let red = Double((rgb >> 16) & 0xFF) / 255.0
        let green = Double((rgb >> 8) & 0xFF) / 255.0
        let blue = Double(rgb & 0xFF) / 255.0

        self.init(red: red, green: green, blue: blue)
    }
}

#Preview {
    RoundedFilledButton(height: 30, isTappable: true) {
        print("Tapped")
    } label: {
        Text("continue_2".localizedFirstCapitalized)
    }
    
    RoundedStrokeButton(strokeColor: Color(.systemGray4), strokeWidth: 2) {
        print("Tapped")
    } label: {
        Text("continue_2".localizedFirstCapitalized)
    }
}
