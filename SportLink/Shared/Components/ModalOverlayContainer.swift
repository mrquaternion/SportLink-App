//
//  ModalOverlayContainer.swift
//  SportLink
//
//  Created by Michel Lamothe on 2025-07-02.
//

import SwiftUI

struct ModalOverlayContainer<Content: View>: View {
    @Binding var isPresented: Bool
    let maxWidth: CGFloat
    let maxHeight: CGFloat
    let cornerRadius: CGFloat
    let unconstrained: Bool
    let content: Content

    init(
        isPresented: Binding<Bool>,
        maxWidth: CGFloat = 300,
        maxHeight: CGFloat = 400,
        cornerRadius: CGFloat = 12,
        unconstrained: Bool = false,
        @ViewBuilder content: () -> Content
    ) {
        self._isPresented = isPresented
        self.maxWidth = maxWidth
        self.maxHeight = maxHeight
        self.cornerRadius = cornerRadius
        self.unconstrained = unconstrained
        self.content = content()
    }

    var body: some View {
        if isPresented {
            ZStack {
                Color.black.opacity(0.35)
                    .ignoresSafeArea() 
                    .contentShape(Rectangle())
                    .onTapGesture { isPresented = false }

                VStack { content }
                    .background(.customBackgroundComponent)
                    .cornerRadius(cornerRadius)
                    .shadow(radius: 8)
                    .applyFrameIfNeeded(
                        unconstrained: unconstrained,
                        maxWidth: maxWidth,
                        maxHeight: maxHeight
                    )
                    .accessibilityAddTraits(.isModal)
                    .scaleEffect(unconstrained ? 0.9 : 1)
            }
        }
    }
}

private extension View {
    @ViewBuilder
    func applyFrameIfNeeded(
        unconstrained: Bool,
        maxWidth: CGFloat,
        maxHeight: CGFloat
    ) -> some View {
        if unconstrained {
            self
        } else {
            self.frame(maxWidth: maxWidth, maxHeight: maxHeight)
        }
    }
}

struct ModalOverlayContainer_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            ModalOverlayContainer(isPresented: .constant(true)) {
                VStack {
                    Text("hello".localizedFirstCapitalized)
                    Spacer()
                    Text("bye".localizedFirstCapitalized)
                }
            }
            .preferredColorScheme(.light)
            
            ModalOverlayContainer(isPresented: .constant(true)) {
                VStack {
                    Text("hello".localizedFirstCapitalized)
                    Spacer()
                    Text("bye".localizedFirstCapitalized)
                }
            }
            .preferredColorScheme(.dark)
        }
    }
}
