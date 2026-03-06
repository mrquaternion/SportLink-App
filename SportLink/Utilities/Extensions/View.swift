//
//  View.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-12.
//

import Foundation
import SwiftUI

extension View {
    func disableHorizontalGestures() -> some View {
        self
            .gesture(DragGesture())
            .defersSystemGestures(on: .horizontal)
    }
}

struct RoundedGrayButtonModifier: ViewModifier {
    let isLastPage: Bool
    
    init(_ isLastPage: Bool) {
        self.isLastPage = isLastPage
    }
    
    func body(content: Content) -> some View {
        content
            .font(.headline)
            .tint(isLastPage ? .white : .primary)
            .padding(.vertical, 12)
            .padding(.horizontal, 20)
            .background(isLastPage ? .red : Color(.systemGray4))
            .clipShape(Capsule())
    }
}

extension View {
    func roundedGrayButton(isLastPage: Bool = false) -> some View {
        self.modifier(RoundedGrayButtonModifier(isLastPage))
    }
}

extension View {
    func hideKeyboard() {
        let resign = #selector(UIResponder.resignFirstResponder)
        UIApplication.shared.sendAction(resign, to: nil, from: nil, for: nil)
    }
}
