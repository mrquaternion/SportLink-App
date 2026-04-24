//
//  TeammateProfileView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-08.
//

import SwiftUI

struct TeammateProfileView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var notificationService: NotificationService
    
    let teammateID: String
    let profile: TeammateProfileData?
    
    @StateObject private var inviteVM = TeammateInviteActivitiesVM()
    @State private var showInviteSheet = false
    @State private var inviteErrorMessage: String?
    
    init(teammateID: String, profile: TeammateProfileData? = nil) {
        self.teammateID = teammateID
        self.profile = profile
    }
    
    var body: some View {
        ZStack {
            VStack {
                customTopBar
                Spacer()
            }
            .zIndex(1)
            
            ScrollView {
                VStack(spacing: 20) {
                    headerCard
                        .padding(.top, 24)
                    actionButtons
                    statsSection
                    favouriteSportsSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 44)
                .padding(.bottom, 32)
            }
        }
        .navigationBarBackButtonHidden()
        .background(.customBackgroundSecond)
        .sheet(isPresented: $showInviteSheet) {
            inviteSheet
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .alert("could_not_send_invite".localizedFirstCapitalized, isPresented: Binding(
            get: { inviteErrorMessage != nil },
            set: { if !$0 { inviteErrorMessage = nil } }
        )) {
            Button("ok".localizedFirstCapitalized, role: .cancel) {}
        } message: {
            Text(inviteErrorMessage ?? "")
        }
    }
    
    private var displayName: String {
        return firstName + " " + lastName
    }
    
    private var firstName: String {
        guard let firstName = profile?.firstName else { return "Teammate" }
        return firstName
    }
    
    private var lastName: String {
        guard let lastName = profile?.lastName else { return "1" }
        return lastName
    }
    
    private var displayCity: String? {
        profile?.city
    }
    
    private var displayBio: String? {
        guard let bio = profile?.bio, !bio.isEmpty else { return nil }
        return bio
    }
    
    private var displayFavouriteSports: [Sport] {
        profile?.favouriteSports ?? []
    }
    
    private var playedTogetherValue: String {
        guard let count = profile?.playedTogetherCount else { return "—" }
        return "\(count)"
    }
    
    private var lastSportValue: String {
        guard let lastSportPlayed = profile?.lastSportPlayed else { return "-" }
        return lastSportPlayed.displayName.capitalized 
    }
    
    @ViewBuilder
    private var customTopBar: some View {
        HStack(alignment: .center) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.primary)
            }
            .frame(width: 20, height: 20)
            .frame(maxWidth: .infinity, alignment: .leading)
            
            Text("profile".localizedFirstCapitalized)
                .font(.headline)
                .foregroundColor(.primary)
            
            HStack { }
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .frame(height: 40)
        .padding(.horizontal)
        .background(
            Color.customBackgroundComponent
                .ignoresSafeArea()
                .shadow(color: .black.opacity(0.15), radius: 5)
        )
    }
    
    private var headerCard: some View {
        sectionCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 16) {
                    ProfilePictureDisplay(image: profile?.image, size: 86) {
                        Text(profilePictureInitials(firstname: firstName, lastname: lastName))
                            .font(.system(size: 36))
                            .foregroundStyle(.secondary)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(displayName)
                            .font(.title2.weight(.semibold))
                        
                        if let displayCity {
                            Text(displayCity)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                
                if let displayBio {
                    Text(displayBio)
                        .font(.callout)
                } else {
                    Text("no_bio_shared_yet".localizedFirstCapitalized)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
    
    private var actionButtons: some View {
        sectionCard {
            RoundedFilledButton(height: 32, fill: .defaultColourPrimary) {
                showInviteSheet = true
                inviteVM.loadHostedActivities(excluding: teammateID)
            } label: {
                Label("invite".localizedFirstCapitalized, systemImage: "paperplane.fill")
            }
        }
    }

    private var inviteSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Spacer()
                    Button(action: { showInviteSheet = false }) {
                        Image(systemName: "xmark")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 17, height: 17)
                            .font(.title)
                            .foregroundColor(.gray)
                    }
                    
                }
                .padding([.trailing, .top], 12)
                
                Text(String(format: NSLocalizedString("invite_name_format", comment: ""), displayName))
                    .font(.title3.weight(.semibold))
                
                Text("select_one_of_your".localizedFirstCapitalized)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                
                if inviteVM.isLoading {
                    VStack {
                        ProgressView()
                        Text("loading_your_activities".localizedFirstCapitalized)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                } else if inviteVM.activities.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "calendar.badge.exclamationmark")
                            .font(.title)
                            .foregroundStyle(.secondary)
                        Text("you_have_no_eligible".localizedFirstCapitalized)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 10) {
                            ForEach(inviteVM.activities) { activity in
                                inviteActivityCard(activity)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
            .padding(20)
        }
    }

    private func inviteActivityCard(_ activity: Activity) -> some View {
        let isSending = inviteVM.sendingActivityID == activity.id
        let inviteAlreadySent = inviteVM.invitedActivityIDs.contains(activity.id ?? "")
        let dateText = activity.date.displayFormat
        let spotsLeft = max(activity.numberOfPlayers - activity.players.count, 0)
        
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                Text(Sport.fromJSONName(activity.sport).emoji)
                    .font(.title3)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(activity.title)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(2)
                    Text("\(dateText.0) • \(dateText.1) - \(dateText.2)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(String(format: NSLocalizedString("spots_left_format", comment: ""), spotsLeft))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
            }
            
            Button {
                Task {
                    guard let aid = activity.id else { return }
                    await MainActor.run { inviteVM.sendingActivityID = aid }
                    do {
                        try await NotificationRepository.shared.sendActivityInvitation(to: teammateID, activityId: aid)
                        await MainActor.run {
                            inviteVM.invitedActivityIDs.insert(aid)
                        }
                    } catch {
                        await MainActor.run {
                            inviteErrorMessage = error.localizedDescription
                        }
                    }
                    await MainActor.run {
                        if inviteVM.sendingActivityID == aid {
                            inviteVM.sendingActivityID = nil
                        }
                    }
                }
            } label: {
                HStack {
                    if isSending {
                        ProgressView()
                            .tint(.white)
                    }
                    Text(inviteAlreadySent ? "invited".localizedFirstCapitalized : "send_invite".localizedFirstCapitalized)
                        .frame(maxWidth: .infinity)
                }
            }
            .roundedGrayButton(isLastPage: true)
            .disabled(isSending || inviteAlreadySent)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(.customBackgroundComponent)
        )
    }
    
    private var statsSection: some View {
        VStack {
            LazyVGrid(
                columns: [GridItem(.flexible()), GridItem(.flexible())],
                spacing: 12
            ) {
                statCard(title: "played_together".localizedFirstCapitalized, systemImage: "person.2.fill") {
                    Text(playedTogetherValue)
                        .font(.title3.weight(.semibold))
                }
                
                statCard(title: "last_sport".localizedFirstCapitalized, systemImage: "sportscourt") {
                    Text(lastSportValue)
                        .font(.title3.weight(.semibold))
                        .lineLimit(1)
                }
                
                
            }
            
            statCard(title: "recent_form".localizedFirstCapitalized, systemImage: "chart.line.uptrend.xyaxis") {
                TrendRow(trend: profile?.trend ?? [])
            }
        }
    }
    
    private var favouriteSportsSection: some View {
        sectionCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("favourite_sports".localizedFirstCapitalized)
                    .font(.title2.weight(.medium))
                
                if displayFavouriteSports.isEmpty {
                    Text("no_favourite_sports_shared".localizedFirstCapitalized)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    ScrollView(.horizontal) {
                        HStack(spacing: 10) {
                            ForEach(displayFavouriteSports, id: \.self) { sport in
                                SportChip(sport: sport, style: .defaultColourPrimary, isOutline: false)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .scrollIndicators(.hidden)
                }
            }
        }
    }
    
    private func badge(text: String, systemImage: String) -> some View {
        Label(text, systemImage: systemImage)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .foregroundStyle(.defaultColourPrimary)
            .background(
                Capsule()
                    .fill(Color.defaultColourPrimary.opacity(0.12))
            )
    }
    
    private func sectionCard<Content: View>(
        @ViewBuilder content: () -> Content
    ) -> some View {
        content()
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.customBackgroundComponent)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .shadow(color: .black.opacity(0.12), radius: 2)
    }
    
    private func statCard<Content: View>(
        title: String,
        systemImage: String,
        @ViewBuilder value: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                    .foregroundStyle(.defaultColourPrimary)
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            value()
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.customBackgroundComponent)
        )
    }
}

private struct TrendRow: View {
    let trend: [String]
    
    var body: some View {
        if trend.isEmpty {
            Text("—")
                .font(.title3.weight(.semibold))
        } else {
            let items = Array(trend.prefix(4))
            let nbWon = items.filter { $0 == "WIN" }.count
            let nbLost = items.filter { $0 == "LOST" }.count
            let nbDraw = items.filter { $0 == "DRAW" }.count
            HStack(spacing: 6) {
                Text("last_4_games".localizedFirstCapitalized)
                Text(String(format: NSLocalizedString("won_count_inline_format", comment: ""), nbWon))
                Text(String(format: NSLocalizedString("lost_count_inline_format", comment: ""), nbLost))
                Text(String(format: NSLocalizedString("draw_count_inline_format", comment: ""), nbDraw))
            }
            .font(.system(size: 16, weight: .semibold))
        }
    }
}

#Preview {
    let mockProfile = TeammateProfileData(
        id: "1",
        firstName: "Alexandre Tremblay",
        lastName: "",
        image: nil,
        city: "Montréal, QC",
        bio: "Always down for competitive pickup games. Prefer evenings and weekends.",
        favouriteSports: [.soccer, .basketball, .tennis],
        playedTogetherCount: 12,
        lastSportPlayed: .soccer,
        trend: ["WIN", "LOST", "DRAW", "WIN"]
    )
    
    TeammateProfileView(teammateID: "1", profile: mockProfile)
        .withPreviewDependencies([.activityDetailsVM])
        .environmentObject(NotificationService())
}
