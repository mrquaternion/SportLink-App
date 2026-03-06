//
//  JustifiedTextView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-16.
//

import SwiftUI

struct JustifiedTextView: UIViewRepresentable {
    var texte: String
    var font: UIFont = .preferredFont(forTextStyle: .body)
    var textColor: UIColor = .label
    var bgColor: UIColor = .clear
    var cornerRadius: CGFloat = 0
    var innerPadding: UIEdgeInsets = .init(top: 12, left: 12, bottom: 12, right: 12)
    
    
    func makeUIView(context: Context) -> UITextView {
        let tv = UITextView()
        tv.isEditable = false
        tv.isScrollEnabled = true
        tv.textAlignment = .justified
        tv.backgroundColor = bgColor
        tv.font = font
        tv.textColor = textColor
        tv.layer.cornerRadius = cornerRadius
        tv.textContainerInset = innerPadding
        return tv
    }
    
    func updateUIView(_ uiView: UITextView, context: Context) {
        uiView.text = texte
    }
}

#Preview {
    JustifiedTextView(texte: "Hi everyone")
}
