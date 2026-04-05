//
//  Dropdown.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-11.
//

import SwiftUI

struct Dropdown: View {
    @Binding var showTeammates: Bool
    let teammates: [TeammateProfileData]
    @Binding var selectedTeammates: Set<String>
    
    let buttonHeight: CGFloat = 55
    let teammateRowHeight: CGFloat = 55
    let dropUpContentHeight: CGFloat = 240
    let profilePictureSize: CGFloat = 32
    
    private var currentMenuHeight: CGFloat {
        let totalContentHeight = (CGFloat(teammates.count) * (teammateRowHeight + 4)) + teammateRowHeight
        return min(totalContentHeight, dropUpContentHeight)
    }
    
    private func fullName(_ team8: TeammateProfileData) -> String {
        return team8.firstName + " " + team8.lastName
    }
    
    var body: some View {
        ZStack(alignment: .bottom) {
            if showTeammates {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(teammates.indices, id: \.self) { index in
                            let team8 = teammates[index]
                            
                            VStack(spacing: 0) {
                                HStack(spacing: 10) {
                                    ProfilePictureDisplay(image: team8.image, size: profilePictureSize, overlayContent: {
                                        Text(profilePictureInitials(firstname: team8.firstName, lastname: team8.lastName))
                                    })
                                    
                                    VStack(alignment: .leading, spacing: 0) {
                                        Text(fullName(team8))
                                            .fontWeight(.semibold)
                                        
                                        (
                                            Text("played".localizedFirstCapitalized)
                                            +
                                            Text("^[\(team8.playedTogetherCount) game](inflect: true)")
                                            +
                                            Text("together".localizedFirstCapitalized)
                                        )
                                        .font(.caption2)
                                        .foregroundStyle(.gray)
                                    }
                                    
                                    Spacer()
                                    
                                    Image(systemName: isSelected(team8.id) ? "checkmark.square.fill" : "square")
                                        .foregroundStyle(isSelected(team8.id) ? .defaultColourSecondary : .secondary)
                                }
                                .frame(height: teammateRowHeight)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(.rect)
                                .onTapGesture { updateSelected(team8.id) }
                                
                                if index < teammates.count - 1 {
                                    Divider()
                                        .padding(.leading, profilePictureSize + 10)
                                }
                            }
                            .frame(height: teammateRowHeight + 4)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, teammateRowHeight)
                }
                .frame(height: currentMenuHeight)
                .frame(maxWidth: .infinity)
                .background(Color(.systemGray5), in: .rect(cornerRadius: 24))
                .scrollIndicators(.hidden)
                .transition(
                    .from(position: CGPoint(x: 0, y: currentMenuHeight), maskPosition: (buttonHeight / 2), horizontal: false)
                )
            }
                
            VStack {
                Spacer()
                Group {
                    DropdownButton(
                        showTeammates: $showTeammates,
                        buttonHeight: buttonHeight,
                        items: $selectedTeammates
                    )
                }
                .frame(maxWidth: .infinity)
                .frame(height: buttonHeight)
                .background(.white, in: .capsule)
            }
        }
        .compositingGroup()
        .shadow(color: .black.opacity(0.15), radius: 2)
        .padding(.horizontal)
    }
    
    private func updateSelected(_ id: String) {
        if selectedTeammates.contains(id) {
            selectedTeammates.remove(id)
        } else {
            selectedTeammates.insert(id)
        }
    }
    
    private func isSelected(_ id: String) -> Bool {
        return selectedTeammates.contains(id)
    }
}

#Preview {
    @Previewable @State var showTeammates = true
    
    let teammates = [
        TeammateProfileData(
            id: "1",
            firstName: "Alexandre",
            lastName: "",
            image: UIImage(named: "Alexandre"),
            city: nil,
            bio: nil,
            favouriteSports: [.soccer],
            playedTogetherCount: 1,
            lastSportPlayed: .soccer,
            trend: ["WIN", "WIN", "WIN", "DRAW"]
        ),
        TeammateProfileData(
            id: "2",
            firstName: "John",
            lastName: "",
            image: nil,
            city: nil,
            bio: nil,
            favouriteSports: [.soccer],
            playedTogetherCount: 2,
            lastSportPlayed: .soccer,
            trend: ["WIN"]
        ),
       
    ]
    
    Dropdown(showTeammates: $showTeammates, teammates: teammates, selectedTeammates: .constant(Set<String>()))
}
