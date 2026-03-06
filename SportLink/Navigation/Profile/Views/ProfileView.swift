//
//  ProfileView.swift
//  SportLink
//
//  Created by Michel Lamothe on 2025-06-27.
//

import SwiftUI

struct ProfileView: View {
    @Environment(\.colorScheme) var colourScheme
    @EnvironmentObject var userSession: UserSession
    
    @State private var showImagePicker = false
    @State private var showEditionMode = false
    @State private var showPopover = false
    
    let onLogout: () -> Void
    
    var fullname: String {
        return "\(firstname) \(lastname)"
    }
    var firstname: String {
        guard let firstname = userSession.user?.firstname else { return "Unknown" }
        return firstname
    }
    var lastname: String {
        guard let lastname = userSession.user?.lastname else { return "User" }
        return lastname
    }
    var avatar: UIImage? {
        return userSession.avatar
    }
    var cityOptional: String? {
        guard let city = userSession.user?.city else { return nil }
        return city
    }
    var bioOptional: String? {
        guard let bio = userSession.user?.bio else { return nil }
        return bio
    }
    var availabilitiesList: [Int: [String]] {
        if let availabilities = userSession.user?.availabilities {
            return availabilities
        }
        return [:] // this shouldn't happen
    }
    var favouriteSports: [Sport] {
        if let sports = userSession.user?.favouriteSports {
            return sports
        }
        return [] // this shouldn't happen
    }
    
    init(onLogout: @escaping () -> Void) {
        self.onLogout = onLogout
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                VStack {
                    customTopBar
                    Spacer()
                }
                .zIndex(1)
                
                ScrollView {
                    mainContent
                }
                .padding(.top, 40)
            }
            .background(.customBackgroundSecond)
        }
        .fullScreenCover(isPresented: $showEditionMode) {
            EditProfileView(userSession: userSession)
        }
    }
    
    private var customTopBar: some View {
        HStack(alignment: .center) {
            /// Container  to make same space as right side
            HStack() { }
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // title
            Text("you".localizedFirstCapitalized)
                .font(.headline)
            
            HStack(spacing: 16) {
                /// Edit profile
                Button {
                    showEditionMode = true
                } label: {
                    Image("pen")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 24, height: 24)
                }
                
                /// Setting
                NavigationLink {
                    SettingsView(onLogout: onLogout)
                } label: {
                    Image("gear")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 24, height: 24)
                }
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .foregroundStyle(.primary)
        .frame(height: 40)
        .padding(.horizontal)
        .background(
            Color.customBackgroundComponent
                .ignoresSafeArea()
                .shadow(color: .black.opacity(0.15), radius: 5)
        )
    }
    
    private var mainContent: some View {
        VStack(alignment: .leading, spacing: 24) {
            profileCard
                .padding(.horizontal, 20)
                .padding(.top, 24)
            
            /// Calendar (already in a card)
            weeklyAvailabilitiesSection
                .padding(.horizontal, 20)
                .padding(.bottom)
        }
    }
    
    private var profileCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            /// Profile picture and Fullname
            userInfoSection
            
            cardDivider
            
            /// Favourite sports cells
            favouriteSportsSection
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.customBackgroundComponent)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.12), radius: 2)
    }
    
    private var cardDivider: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.08))
            .frame(height: 1)
    }
    
    private var userInfoSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // avatar + fullname + city (optional)
            HStack(spacing: 24) {
                // avatar
                ProfilePictureDisplay(image: avatar, size: 96, overlayContent: {
                    Image(systemName: "person.crop.circle.fill")
                        .resizable()
                        .scaledToFit()
                        .foregroundColor(.secondary)
                })
                
                VStack(alignment: .leading, spacing: 0) {
                    // fullname
                    Text(fullname)
                        .font(.title2)
                        .fontWeight(.semibold)
                
                    // city
                    if let city = cityOptional {
                        Text(city)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            
            // bio
            if let bio = bioOptional {
                Text(bio)
                    .font(.callout)
            }
        }
    }
    
    private var weeklyAvailabilitiesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            /// Subtitle
            weeklyAvailabilitiesSectionTitle
            
            ProfileCalendarTemplate(availabilities: availabilitiesList, showCard: false)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.customBackgroundComponent)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.12), radius: 2)
    }
    
    @ViewBuilder
    private var weeklyAvailabilitiesSectionTitle: some View {
        HStack {
            Text("my_weekly_availabilities".localizedFirstCapitalized)
                .font(.title2.weight(.medium))
            Spacer()
            Button {
                self.showPopover = true
            } label: {
                Image(systemName: "info.circle")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 18, height: 18)
                    .padding(.trailing, 4)
            }
            .foregroundStyle(.secondary)
            .popover(isPresented: $showPopover,
                     attachmentAnchor: .point(.bottom),
                     arrowEdge: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("what_are_weekly_availabilities".localizedFirstCapitalized)
                        .font(.callout.weight(.semibold))

                    Text(
                        "your_weekly_availabilities_are"
                            .localizedFirstCapitalized
                    )
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                }
                .frame(width: 300)
                .padding(16)
                .presentationCompactAdaptation(.popover)
            }

        }
    }
    
    @ViewBuilder
    private var favouriteSportsSection: some View {
        let allSports = Sport.allCases
        let otherSports = allSports.filter { sport in
            !favouriteSports.contains(where: { $0.displayName == sport.displayName })
        }
        
        VStack(alignment: .leading, spacing: 12) {
            /// Subtitle
            Text("my_favourite_sports".localizedFirstCapitalized)
                .font(.title2.weight(.medium))
            
            if favouriteSports.isEmpty {
                Text("no_favourite_sports_shared".localizedFirstCapitalized)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                sportsRow(favouriteSports, style: .defaultColourPrimary, isOutline: false)
            }
            
            if !otherSports.isEmpty {
                cardDivider
                
                Text("other_sports".localizedFirstCapitalized)
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(.secondary)
                
                sportsRow(otherSports, style: Color.gray.opacity(0.4), isOutline: true)
            }
        }
    }

    private func sportsRow<C: ShapeStyle>(
        _ sports: [Sport],
        style: C,
        isOutline: Bool
    ) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: 10) {
                ForEach(sports, id: \.self) { sport in
                    SportChip(sport: sport, style: style, isOutline: isOutline)
                }
            }
            .padding(.vertical, 2)
        }
        .scrollIndicators(.hidden)
    }
    
    func groupSports(_ sports: [Sport], maxPerRow: Int = 3) -> [[Sport]] {
        var rows: [[Sport]] = []
        var currentRow: [Sport] = []
        
        for sport in sports {
            currentRow.append(sport)
            if currentRow.count == maxPerRow {
                rows.append(currentRow)
                currentRow = []
            }
        }
        
        if !currentRow.isEmpty {
            rows.append(currentRow)
        }
        
        return rows
    }
}

struct ProfileView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            previewContent()
                .preferredColorScheme(.light)
            
            previewContent()
                .preferredColorScheme(.dark)
        }
    }
    
    private static func previewContent() -> some View {
        ProfileView(onLogout: { print("Non déconnecté") })
            .withPreviewDependencies([.userSession])
    }
}
