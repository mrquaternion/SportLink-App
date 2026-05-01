//
//  ActivityDetailsContent.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-16.
//

import SwiftUI
import MapKit
import Flow

struct ActivityDetailsContent: View {
    @Environment(\.hideJoinButton) var hideJoinButton
    @Environment(\.hideEditableButton) var hideEditableButton
    @Environment(\.isInFavouriteView) var isInFavouriteView
    @Environment(\.isComingFromNotifications) var isComingFromNotifications
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colourScheme
    
    // MARK: Variables et propriétés calculées
    @EnvironmentObject var activitiesVM: ActivityDetailsVM
    @EnvironmentObject var activityService: ActivityService
    @EnvironmentObject var appVM: AppData
    
    @State private var showAddToCalendarDialog = false
    @State private var showRouteConfirmation = false
    @State private var mapRouteItem: MKMapItem?
    
    @State private var showFavouritesDialog = false
    @State private var showLeaveDialog = false
    @State private var showAlreadyAddedToCalendar = false
    
    @State private var etendre = false
    @State private var angleRotationChevron: Double = 0
    
    @StateObject private var chatLogVM: ChatLogVM
    
    var activity: Activity
    @Binding var isFavourite: Bool
    @Binding var showInteractiveMapFullscreen: Bool
    @Binding var organizerInfo: ParticipantInfo?
    @Binding var participantsInfo: [ParticipantInfo]
    @Binding var isLoadingParticipantsInfo: Bool
    let updateNotificationStatus: (() -> Void)?
    
    private var coordsInfrastructure: CLLocationCoordinate2D {
        return CLLocationCoordinate2D(latitude: activity.location.latitude, longitude: activity.location.longitude)
    }
    
    private var composantesDate: (String, String) {
        let date = formattedDate(activity.date.start, style: .full)
        let (_, tempsDebut, tempsFin) = activity.date.displayFormat
        return (date, "\(tempsDebut) - \(tempsFin)")
    }
    
    private var estNonRejoignable: Bool {
        activity.finishedStatus != .ongoing ||
        activity.date.end <= Date() ||
        activity.status == .full ||
        activity.numberOfPlayers - activity.players.count <= 0
    }
    
    init(
        activity: Activity,
        isFavourite: Binding<Bool>,
        showInteractiveMapFullscreen: Binding<Bool>,
        organizerInfo: Binding<ParticipantInfo?>,
        participantsInfo: Binding<[ParticipantInfo]>,
        isLoadingParticipantsInfo: Binding<Bool>,
        updateNotificationStatus: (() -> Void)?
    ) {
        self.activity = activity
        _isFavourite = isFavourite
        _showInteractiveMapFullscreen = showInteractiveMapFullscreen
        _organizerInfo = organizerInfo
        _participantsInfo = participantsInfo
        _isLoadingParticipantsInfo = isLoadingParticipantsInfo
        self.updateNotificationStatus = updateNotificationStatus
        
        _chatLogVM = StateObject(wrappedValue: ChatLogVM(activityID: activity.id ?? ""))
    }
    
    // MARK: Body et viewbuilders
    var body: some View {
        VStack(alignment: .leading) {
            // VStack permet de masquer le rectangle transparant qui apparaît entre le top du sheet et le bas
            VStack {
                // Entête
                modalSheetHeader
                VStack(spacing: 20) {
                    calendarAndDescriptionAndUsersSection
                    interactiveMapSection
                    buttonOpenInMaps
                    buttonJoin
                    leaveButton
                }
                .padding(.vertical)
                .padding(.horizontal, 20)
                Spacer()
            }
            .frame(minHeight: 600)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(.top, 30)
        .background(.customBackgroundSecond)
        .clipShape(UnevenRoundedRectangle(cornerRadii: .init(topLeading: 30, topTrailing: 30), style: .continuous))
        .shadow(color: Color.black.opacity(0.15), radius: 10, y: -18)
        .alert("add_to_calendar".localizedFirstCapitalized, isPresented: $showAlreadyAddedToCalendar) {
            Button("got_it".localizedFirstCapitalized, role: .cancel) { }
        } message: {
            Text("this_event_has_already".localizedFirstCapitalized)
        }
        .alert("remove_bookmark".localizedFirstCapitalized, isPresented: $showFavouritesDialog) {
            Button("cancel".localizedFirstCapitalized, role: .cancel) { }
            Button("remove".localizedFirstCapitalized, role: .destructive) {
                Task {
                    isFavourite = false
                    await activitiesVM.toggleFavorite(for: activity, newState: isFavourite)
                    dismiss()
                }
            }
        } message: {
            Text("this_view_will_be".localizedFirstCapitalized)
        }
        .alert("leave_activity".localizedFirstCapitalized, isPresented: $showLeaveDialog) {
            Button("cancel".localizedFirstCapitalized, role: .cancel) { }
            Button("leave".localizedFirstCapitalized, role: .destructive) {
                Task {
                    do {
                        let utilisateur = try AuthenticationManager.shared.getAuthenticatedUserResult()
                        
                        try await activityService.updateParticipants(
                            for: activity.id!,
                            with: utilisateur.uid,
                            remove: true
                        )
                        
                        await activitiesVM.updateStatusAndSpots(activityId: activity.id!)
                        
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                            dismiss()
                        }
                    } catch {
                        print("Erreur lors de la mise à jour \(error)")
                    }
                }
            }
        } message: {
            Text("leaving_this_activity_will".localizedFirstCapitalized)
        }
    }
    
    @ViewBuilder
    private var modalSheetHeader: some View {
        HStack {
            VStack(alignment: .leading) {
                // Titre de l'activité
                Text(activity.title)
                    .font(.system(size: 24).weight(.semibold))
                // Sport et parc de l'activité
                HStack(spacing: 6) {
                    HStack(spacing: 4) {
                        Image(systemName: Sport.fromJSONName(activity.sport).icon)
                        Text(activity.sport.capitalized)
                    }
                    .font(.callout.weight(.light))
                    Text("@")
                        .font(.callout)
                    Text(activity.location.parkName)
                        .font(.callout.weight(.light))
                }
                .foregroundStyle(.secondary)
                
            }
            Spacer()
            // MARK: Bouton favoris
            if !hideJoinButton {
                Image(systemName: isFavourite ? "bookmark.fill" : "bookmark")
                    .font(.title2)
                    .foregroundStyle(isFavourite ? .defaultColourPrimary : .primary)
                    .padding(10)
                    .onAppear { isFavourite = activitiesVM.isFavorite(activity) }
                    .onTapGesture {
                        if isFavourite {
                            if isInFavouriteView {
                                showFavouritesDialog = true
                            } else {
                                Task {
                                    isFavourite = false
                                    await activitiesVM.toggleFavorite(for: activity, newState: isFavourite)
                                }
                            }
                        } else {
                            Task {
                                isFavourite = true
                                await activitiesVM.toggleFavorite(for: activity, newState: isFavourite)
                            }
                        }
                    }
                
            }
        }
        .padding(.horizontal)
    }
    
    @ViewBuilder
    private var calendarAndDescriptionAndUsersSection: some View {
        Divider()
        // Date
        HStack(alignment: .center) {
            Image(systemName: "calendar")
                .font(.title2)
            VStack(alignment: .leading, spacing: 4) {
                Text(composantesDate.0)
                    .font(.headline.weight(.semibold))
                Text(composantesDate.1)
                    .font(.subheadline.weight(.light))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
        }
        .contentShape(Rectangle())
        .onTapGesture {
            showAddToCalendarDialog = true
        }
        .confirmationDialog("calendar".localizedFirstCapitalized, isPresented: $showAddToCalendarDialog, titleVisibility: .hidden) {
            Button("add_to_calendar".localizedFirstCapitalized) {
                guard let aid = activity.id else { return }
                
                if let _ = UserDefaults.standard.string(forKey: aid) {
                    showAlreadyAddedToCalendar = true
                } else {
                    Task { @MainActor in
                        await CalendarManager().addToCalendar(
                            for: aid, 
                            title: activity.title,
                            startDate: activity.date.start,
                            endDate: activity.date.end,
                            location: activity.location
                        )
                    }
                }
            }
            Button("cancel".localizedFirstCapitalized, role: .cancel) { }
        }
        
        Divider()
        
        // Messages
        if hideJoinButton {
            NavigationLink {
                CustomChatView(activity: activity, organizerInfo: organizerInfo, participants: $participantsInfo)
                    .environmentObject(chatLogVM)
                    .environmentObject(appVM)
            } label: {
                HStack(alignment: .center) {
                    Image(systemName: "bubble.left.and.bubble.right")
                    VStack(alignment: .leading, spacing: 4) {
                        Text("open_the_conversation".localizedFirstCapitalized)
                            .font(.headline.weight(.semibold))
                        
                        /// Description
                        HStack {
                            Group {
                                if !chatLogVM.lastMessageText.isEmpty,
                                   let lastMessageTime = chatLogVM.lastMessageAt {
                                    (
                                        Text(chatLogVM.lastMessageText)
                                        + Text(" • ").foregroundStyle(.tertiary)
                                        + Text(lastMessageTime, format: .relative(presentation: .named))
                                    )
                                    .lineLimit(1)
                                } else {
                                    Text("no_messages_yet".localizedFirstCapitalized)
                                }
                            }
                            .font(.subheadline.weight(.light))
                            .foregroundColor(.secondary)
                            
                            if chatLogVM.unreadCount > 0 {
                                Text("\(min(chatLogVM.unreadCount, 99))")
                                    .font(.system(size: 8, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(5)
                                    .background(Circle().fill(Color.red))
                            }
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                }
            }
            .tint(.primary)
            
            Divider()
        }
        
        /// Participants
        participants
        
        /// Description
        VStack(alignment: .leading, spacing: 8) {
            Text("description".localizedFirstCapitalized)
                .font(.headline)
                .foregroundColor(.primary)
            
            JustifiedTextView(
                texte: activity.description.isEmpty ? "no_description_available".localizedFirstCapitalized : activity.description,
                font: UIFont.systemFont(ofSize: 16, weight: .regular),
                textColor: .gray,
                bgColor: .customBackgroundComponent,
                cornerRadius: 12
            )
            .frame(minHeight: 100, maxHeight: 500) // ne pas changer la largeur
            .shadow(color: Color.black.opacity(0.1), radius: 2, x: 0, y: 0)
        }
    }
    
    @ViewBuilder
    private var participants: some View {
        let organizerInitials = profilePictureInitials(firstname: organizerInfo?.firstname, lastname: organizerInfo?.lastname)

        /// Organizator
        VStack(alignment: .leading) {
            Text("organizer".localizedFirstCapitalized)
                .font(.headline)
                .foregroundColor(.primary)
            
            HStack(spacing: 12) {
                if let image = organizerInfo?.image {
                    ProfilePictureDisplay(image: image, size: 42, overlayContent: {
                        Text(organizerInitials.isEmpty ? "?" : organizerInitials)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white, Color(.systemGray2))
                    })
                } else {
                    Circle()
                        .frame(width: 40, height: 40)
                        .shimmer(.default(for: colourScheme, speed: 1.5))
                }
                
                if let name = organizerInfo?.firstname {
                    Text(name)
                        .font(.headline)
                        .fontWeight(.regular)
                } else {
                    RoundedRectangle(cornerRadius: 6)
                        .frame(width: 200, height: 20)
                        .shimmer(.default(for: colourScheme, speed: 1.5))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        
        /// Participants
        VStack(alignment: .leading) {
            Text("participants".localizedFirstCapitalized)
                .font(.headline)
                .foregroundColor(.primary)
            
            Group {
                if isLoadingParticipantsInfo {
                    RoundedRectangle(cornerRadius: 10)
                        .frame(height: 100)
                        .shimmer(.default(for: colourScheme))
                } else if !participantsInfo.isEmpty {
                    VStack {
                        HFlow(horizontalAlignment: .leading, verticalAlignment: .top) {
                            ForEach(participantsInfo) { participant in
                                let participantInitials = profilePictureInitials(firstname: participant.firstname, lastname: participant.lastname)

                                HStack {
                                    ProfilePictureDisplay(image: participant.image, size: 34, overlayContent: {
                                        Text(participantInitials.isEmpty ? "?" : participantInitials)
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(.white, Color(.systemGray2))
                                    })
                                    
                                    Text(participant.firstname)
                                        .font(.subheadline)
                                }
                                .padding(.vertical, 8)
                                .padding(.horizontal, 12)
                                .background(
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(Color(.systemGray6))
                                )
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: etendre ? nil : 50, alignment: .topLeading)
                        .clipped()
                        
                        // hard coded value
                        if participantsInfo.count > 3 {
                            HStack(alignment: .center) {
                                Image(systemName: "chevron.up")
                                    .rotationEffect(Angle(degrees: etendre ? 180 : 0))
                                
                                Text(!etendre ? "see_more".localizedFirstCapitalized : "less".localizedFirstCapitalized)
                            }
                            .font(.subheadline)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .contentShape(.rect)
                            .onTapGesture { etendre.toggle() }
                        }
                    }
                    .padding(10)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(.gray, lineWidth: 1)
                    )
                } else {
                    Text("no_participants_yet".localizedFirstCapitalized)
                        .font(.subheadline.weight(.light))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 12)
                        .padding(.horizontal, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(.gray, lineWidth: 1)
                        )
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    
    @ViewBuilder
    private var interactiveMapSection: some View {
        // Aperçu
        VStack {
            if let image = activitiesVM.snapshotImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .mask(RoundedRectangle(cornerRadius: 20))
                    .overlay(alignment: .topTrailing) {
                        // Bouton ouvrir fullscreen
                        Image(systemName: "arrow.down.left.and.arrow.up.right")
                            .font(.system(size: 18))
                            .padding(10)
                            .background(.ultraThinMaterial)
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.2), radius: 2, y: 2)
                            .padding([.trailing, .top], 10)
                            .onTapGesture {
                                withAnimation(.snappy) {
                                    showInteractiveMapFullscreen = true
                                }
                            }
                    }
                    .overlay(alignment: .topLeading) {
                        Label(String(format: NSLocalizedString("distance_away_format", comment: ""), activitiesVM.distanceFromUser(for: activity)), systemImage: "mappin.and.ellipse")
                            .font(.caption)
                            .foregroundStyle(.white)
                            .padding(8)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(.defaultColourPrimary.opacity(0.9))
                            )
                            .padding([.leading, .top], 10)
                    }
                    .shadow(color: Color.black.opacity(0.2), radius: 5, x: 0, y: 5)
            } else {
                RoundedRectangle(cornerRadius: 20)
                    .frame(height: 150)
                    .shimmer(.default(for: colourScheme))
            }
        }
    }
    
    @ViewBuilder
    private var buttonOpenInMaps: some View {
        ZStack {
            OpenInMapsButton(
                showConfirmation: $showRouteConfirmation,
                mapItem: $mapRouteItem,
                label: Label("get_directions".localizedFirstCapitalized, systemImage: "car.fill"),
                style: .regular,
                textAlert: "route",
                fetchMapItem: { completion in
                    PoiSearchVM().openRouteInMaps(
                        destination: coordsInfrastructure,
                        sportName: activity.sport,
                    ) { item in
                        completion(item)
                    }
                },
                launchOptions: [
                    MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving
                ]
            )
            .shadow(color: Color.black.opacity(0.1), radius: 2, x: 0, y: 0)
        }
    }
    
    @ViewBuilder
    private var buttonJoin: some View {
        if !hideJoinButton && activity.finishedStatus == .ongoing && activity.date.end > Date() {
            Button {
                guard !estNonRejoignable else { return }
                Task {
                    do {
                        let utilisateur = try AuthenticationManager.shared.getAuthenticatedUserResult()
                        
                        try await activityService.updateParticipants(
                            for: activity.id!,
                            with: utilisateur.uid,
                            remove: false
                        )
                        
                        if activitiesVM.isFavorite(activity) {
                            Task {
                                isFavourite = false
                                await activitiesVM.toggleFavorite(for: activity, newState: isFavourite)
                            }
                        }
                        
                        if !isComingFromNotifications {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                dismiss()
                                appVM.selectedTab = .bookings
                                appVM.selectedBookingsTab = .going
                            }
                        } else {
                            // update the notification status through this function
                            dismiss()
                            updateNotificationStatus?()
                        }
                    } catch {
                        print("Erreur lors de la mise à jour \(error)")
                    }
                }
            } label: {
                Text(!estNonRejoignable ? "join_activity".localizedFirstCapitalized : "full_right_now".localizedFirstCapitalized)
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 20)
                            .fill(!estNonRejoignable ? .defaultColourPrimary : Color(.darkGray))
                    )
                    .contentShape(RoundedRectangle(cornerRadius: 20))
            }
            .allowsHitTesting(!estNonRejoignable)
            .disabled(estNonRejoignable)
            .opacity(estNonRejoignable ? 0.9 : 1.0)
        }
    }
    
    @ViewBuilder
    private var leaveButton: some View {
        if canLeaveActivity {
            RoundedStrokeButton(height: 40, fill: .clear, strokeColor: .defaultColourSecondary) {
                showLeaveDialog = true
            } label: {
                Text("leave_activity_2".localizedFirstCapitalized)
                    .fontWeight(.medium)
                    .foregroundStyle(.defaultColourSecondary)
            }
        }
    }
    
    private var canLeaveActivity: Bool {
        guard hideJoinButton && hideEditableButton else { return false }
        guard let uid = try? AuthenticationManager.shared.getAuthenticatedUserResult().uid else { return false }
        let userID = uid.toUserID
        return userID != activity.organizerID && activity.players.contains(userID)
    }
}


struct ActivityDetailsContent_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            previewContent()
                .preferredColorScheme(.light)
            
            previewContent()
                .preferredColorScheme(.dark)
        }
    }
    
    private static func previewContent() -> some View {
        ActivityDetailsContent(
            activity: Activity.mockSamples[0],
            isFavourite: .constant(false),
            showInteractiveMapFullscreen: .constant(false),
            organizerInfo: .constant(ParticipantInfo.mockSamples[0]),
            participantsInfo: .constant([ParticipantInfo.mockSamples[1]]),
            isLoadingParticipantsInfo: .constant(false),
            updateNotificationStatus: nil
        )
        .withPreviewDependencies([.activityService, .activityDetailsVM])
        .environmentObject(AppData())
    }
}

extension ParticipantInfo {
    static var mockSamples: [ParticipantInfo] {
        return [
            ParticipantInfo(id: UUID().uuidString, firstname: "Michel", lastname: "Lamothe", image: UIImage(named: "Alexandre")),
            ParticipantInfo(id: UUID().uuidString, firstname: "Mathias", lastname: "La Rochelle", image: nil),
        ]
    }
}
