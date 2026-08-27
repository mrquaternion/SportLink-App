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
    
    private var selectedTeammatesAsParticipants: [ParticipantInfo] {
        userSession
            .teammatesInfo
            .filter { items.contains($0.id) }
            .map(ParticipantInfo.init)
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
                        OverlappingAvatars(
                            items: selectedTeammatesAsParticipants,
                            backgroundColor: buttonColour
                        )
                        Text("\(selectedTeammatesAsParticipants.count) invitations")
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

extension ParticipantInfo {
    init(_ profile: ShortUserProfileDescription) {
        self.init(
            id: profile.id,
            firstname: profile.firstName,
            lastname: profile.lastName,
            image: profile.image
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
    ZStack {
        OverlappingAvatars(items: .mock, backgroundColor: .defaultColourPrimary)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(.defaultColourPrimary)
}
