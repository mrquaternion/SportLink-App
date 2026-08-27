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
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    profileCard
                    teammatesSection
                    weeklyAvailabilitiesSection
                }
                .padding(20)
            }
            .scrollIndicators(.hidden)
            .background(.customBackgroundSecond)
            .safeAreaBar(edge: .top) { customTopBar }
        }
        .fullScreenCover(isPresented: $showEditionMode) {
            EditProfileView(userSession: userSession)
        }
    }
    
    private var customTopBar: some View {
        ZStack {
            Text("you".localizedFirstCapitalized)
                .font(.headline)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: 200)
            
            HStack {
                Spacer()
                
                HStack(spacing: 16) {
                    Button {
                        showEditionMode = true
                    } label: {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 18, weight: .regular))
                            .frame(width: 44, height: 44)
                            .glassEffect(.clear.interactive(), in: .circle)
                    }
                    
                    NavigationLink {
                        SettingsView(onLogout: onLogout)
                    } label: {
                        EmptyView()
                    }
                    .buttonStyle(GearPressStyle())
                }
            }
        }
        .foregroundStyle(.primary)
        .frame(height: 44)
        .padding(.horizontal)
    }

    @ViewBuilder
    private var profileCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            // profile picture and Fullname
            VStack(alignment: .leading, spacing: 16) {
                // avatar + fullname + city (optional)
                HStack(spacing: 24) {
                    // avatar
                    ProfilePictureDisplay(image: avatar, size: 96, overlayContent: {
                        Text(profilePictureInitials(firstname: firstname, lastname: lastname))
                            .font(.system(size: 42))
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
            
            Rectangle()
                .fill(Color.primary.opacity(0.08))
                .frame(height: 1)
            
            // favourite sports cells
            VStack(alignment: .leading, spacing: 12) {
                /// Subtitle
                Text("my_favourite_sports".localizedFirstCapitalized)
                    .font(.title3.weight(.medium))
                
                if favouriteSports.isEmpty {
                    Text("no_favourite_sports_shared".localizedFirstCapitalized)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    sportsRow(favouriteSports, style: .defaultColourPrimary, isOutline: false)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.customBackgroundComponent)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }
    
    @ViewBuilder
    private var teammatesSection: some View {
        if let user = userSession.user, !user.recentTeammates.isEmpty {
            TopTeammatesView(teammatesInfo: $userSession.teammatesInfo)
        }
    }
    
    @ViewBuilder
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

struct GearPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Image(systemName: configuration.isPressed ? "gearshape.fill" : "gearshape")
            .font(.system(size: 18, weight: .regular))
            .frame(width: 44, height: 44)
            .glassEffect(.clear.interactive(), in: .circle)
            .contentShape(.circle)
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
