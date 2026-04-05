//
//  DropdownButton.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-12.
//

import SwiftUI

struct DropdownButton: View {
    @EnvironmentObject var userSession: UserSession
    
    @Binding var showTeammates: Bool
    let buttonHeight: CGFloat
    @Binding var items: Set<String>
    
    let buttonColour: Color = .white
    
    private var selectedTeammates: [TeammateProfileData] {
        userSession.teammatesInfo.filter { items.contains($0.id) }
    }
    
    var body: some View {
        Button {
            withAnimation(.spring(response: 0.4, dampingFraction: 1)) {
                showTeammates.toggle()
            }
        } label: {
            Group {
                if !items.isEmpty {
                    HStack {
                        OverlappingAvatars(items: selectedTeammates, backgroundColour: buttonColour)
                        Text("\(selectedTeammates.count) invitations")
                    }
                } else {
                    Label("invite_teammates".localizedFirstCapitalized, systemImage: "person.2.badge.plus")
                }
            }
            .font(.headline)
            .foregroundStyle(.black)
            .frame(maxWidth: .infinity)
            .frame(height: buttonHeight)
            .compositingGroup()
            .background(buttonColour, in: .capsule)
        }
        .buttonStyle(.plain)
        .pressableOpacity()
    }
}

struct PressableOpacity: ButtonStyle {
    var pressedOpacity: Double = 0.50
    var animationDuration: Double = 0.30
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? pressedOpacity : 1)
            .animation(.easeOut(duration: animationDuration), value: configuration.isPressed)
    }
}

extension View {
    func pressableOpacity() -> some View {
        buttonStyle(PressableOpacity())
    }
}


struct OverlappingAvatars: View {
    @Environment(\.colorScheme) var colourScheme
    
    let items: [TeammateProfileData]
    let backgroundColour: Color
    var maxShown: Int = 2
    var size: CGFloat = 36
    var overlap: CGFloat = 10

    var body: some View {
        let shown = Array(items.prefix(maxShown))
        
        HStack(spacing: -overlap) {
            ForEach(shown.indices, id: \.self) { index in
                let grayValue = 0.25 + (Double(index) * 0.12)
                let clamped = min(grayValue, 0.9)
                
                ProfilePictureDisplay(
                    image: shown[index].image,
                    size: size,
                    fillColor: Color(white: clamped)
                ) {
                    Text(profilePictureInitials(firstname: shown[index].firstName, lastname: shown[index].lastName))
                }
                .overlay(
                    Circle()
                        .stroke(backgroundColour, lineWidth: 2)
                )
                .zIndex(Double(index))
            }

            if items.count > maxShown {
                moreView(count: items.count - maxShown, backgroundColour: backgroundColour)
            }
        }
    }

    private func moreView(count: Int, backgroundColour: Color) -> some View {
        ZStack {
            Circle()
                .fill(.black)
                .innerShadow(shape: Circle(), color: .white.opacity(0.3), lineWidth: 4, offsetX: 1, offsetY: 2)
                .innerShadow(shape: Circle(), color: .black.opacity(0.1), lineWidth: 4, offsetX: -0.5, offsetY: -1.5)
                .overlay(
                    Circle()
                        .stroke(backgroundColour, lineWidth: 2)
                )
            
            Text("+\(count)")
                .font(.footnote.weight(.bold))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
        .zIndex(Double(maxShown + 1))
    }
}

extension View {
    func innerShadow<S: Shape>(shape: S, color: Color, lineWidth: CGFloat, offsetX: CGFloat, offsetY: CGFloat) -> some View {
        self.overlay(
            shape
                .stroke(color, lineWidth: lineWidth)
                .blur(radius: 3)
                .offset(x: offsetX, y: offsetY)
                .mask(shape)
        )
    }
}

#Preview {
    @Previewable @State var showTeammates = false
    
    DropdownButton(
        showTeammates: $showTeammates,
        buttonHeight: 55,
        items: .constant(Set<String>())
    )
    .withPreviewDependencies([.userSession])
}

#Preview("Ovrelapping Avatars") {
    let items = (1...90).map { index in
        TeammateProfileData(
            id: UUID().uuidString,
            firstName: "User \(index)",
            lastName: "",
            image: nil,
            city: nil,
            bio: nil,
            favouriteSports: [.soccer],
            playedTogetherCount: 2,
            lastSportPlayed: .soccer,
            trend: ["WIN"]
        )
    }
    
    ZStack {
        OverlappingAvatars(items: items, backgroundColour: .defaultColourPrimary)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(.defaultColourPrimary)
}
