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
    
    // MARK: Variables et propriétés calculées
    @EnvironmentObject var activitiesVM: ActivityDetailsVM
    @EnvironmentObject var activityService: ActivityService
    @EnvironmentObject var appVM: AppVM
    
    @State private var showAddToCalendarDialog = false
    @State private var showRouteConfirmation = false
    @State private var mapRouteItem: MKMapItem?
    
    @State private var organizerInfo: ParticipantInfo?
    
    @State private var showFavouritesDialog = false
    @State private var showLeaveDialog = false
    @State private var showAlreadyAddedToCalendar = false
    
    @State private var etendre = false
    @State private var angleRotationChevron: Double = 0
    @State private var participantsInfo: [ParticipantInfo] = []
    
    @StateObject private var chatLogVM: ChatLogVM
    
    var activity: Activity
    @Binding var isFavourite: Bool
    @Binding var showInteractiveMapFullscreen: Bool
    let updateNotificationStatus: (() -> Void)?
    
    let couleurDeFondDistance = Color(red: 0.784, green: 0.231, blue: 0.216)
    
    private var park: Park? {
        let (_, parcOpt) = activitiesVM.infrastructureAndPark(for: activity.infrastructureID)
        guard let parc = parcOpt else { return nil }
        return parc
    }
    
    private var coordsInfrastructure: CLLocationCoordinate2D? {
        let (infraOpt, _) = activitiesVM.infrastructureAndPark(for: activity.infrastructureID)
        guard let infra = infraOpt else { return nil }
        
        return infra.coordinates
    }
    
    private var composantesDate: (String, String) {
        let date = formattedDate(activity.date.start, style: .full)
        let (_, tempsDebut, tempsFin) = activity.date.displayFormat
        return (date, "\(tempsDebut) - \(tempsFin)")
    }

    private var peopleTaskKey: String {
        let participantsKey = activity.players.map(\.value).joined(separator: "|")
        return "\(activity.organizerID.value)|\(participantsKey)"
    }
    
    private var estNonRejoignable: Bool {
        activity.status == .full ||
        activity.numberOfPlayers - activity.players.count <= 0
    }
    
    init(
        activity: Activity,
        isFavourite: Binding<Bool>,
        showInteractiveMapFullscreen: Binding<Bool>,
        updateNotificationStatus: (() -> Void)?
    ) {
        self.activity = activity
        _isFavourite = isFavourite
        _showInteractiveMapFullscreen = showInteractiveMapFullscreen
        self.updateNotificationStatus = updateNotificationStatus
        
        _chatLogVM = StateObject(wrappedValue: ChatLogVM(activityID: activity.id ?? ""))
    }
    
    // MARK: Body et viewbuilders
    var body: some View {
        VStack(alignment: .leading) {
            // VStack permet de masquer le rectangle transparant qui apparaît entre le top du sheet et le bas
            VStack {
                // Entête
                enTeteFeuilleModale
                VStack(spacing: 20) {
                    calendrierEtDescriptionEtUtilisateurs
                    carteInteractive
                    boutonOuvrirRouteDansMaps
                    boutonRejoindre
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
                            remove: false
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
        .task(id: peopleTaskKey) {
            organizerInfo = await activitiesVM.fetchUserInfo(for: activity.organizerID.value)
            participantsInfo = await activitiesVM.participantImagesAndNames(participantIds: activity.players)
        }
    }
    
    @ViewBuilder
    private var enTeteFeuilleModale: some View {
        HStack {
            VStack(alignment: .leading) {
                // Titre de l'activité
                Text(activity.title)
                    .font(.system(size: 24).weight(.semibold))
                // Parc de l'activité
                if let park = park, let parkName = park.name {
                    Text(parkName)
                        .font(.callout.weight(.light))
                        .foregroundStyle(.secondary)
                }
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
    private var calendrierEtDescriptionEtUtilisateurs: some View {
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
                            park: park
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
        /// Organizator
        HStack {
            Text("organizer".localizedFirstCapitalized)
                .font(.headline)
                .foregroundColor(.primary)
            if let photo = organizerInfo?.image {
                Image(uiImage: photo)
                    .resizable()
                    .frame(width: 34, height: 34)
                    .clipShape(Circle())
            } else {
                Image(systemName: "person.crop.circle.fill")
                    .resizable()
                    .frame(width: 34, height: 34)
                    .foregroundStyle(Color.gray)
            }
            
            if let name = organizerInfo?.name {
                Text(name)
                    .font(.subheadline)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        
        /// Participants
        VStack(alignment: .leading) {
            Text("participants".localizedFirstCapitalized)
                .font(.headline)
                .foregroundColor(.primary)
            
            Group {
                if !participantsInfo.isEmpty {
                    VStack {
                        HFlow(horizontalAlignment: .leading, verticalAlignment: .top) {
                            ForEach(participantsInfo) { participant in
                                HStack {
                                    if let uiImage = participant.image {
                                        Image(uiImage: uiImage)
                                            .resizable()
                                            .frame(width: 34, height: 34)
                                            .clipShape(Circle())
                                    } else {
                                        Image(systemName: "person.crop.circle.fill")
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: 34, height: 34)
                                    }
                                    
                                    Text(participant.name)
                                        .font(.subheadline)
                                }
                                .padding(.vertical, 6)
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
                    Label("no_participants_yet".localizedFirstCapitalized, systemImage: "person.3")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    
    @ViewBuilder
    private var carteInteractive: some View {
        // Aperçu
        VStack {
            if let image = activitiesVM.snapshotImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
            } else {
                Rectangle()
                    .fill(Color.gray.opacity(0.1))
                    .overlay(ProgressView())
            }
        }
        .mask(RoundedRectangle(cornerRadius: 20))
        .overlay(alignment: .topTrailing) {
            if activitiesVM.snapshotImage != nil {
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
        }
        .overlay(alignment: .topLeading) {
            if activitiesVM.snapshotImage != nil {
                Label(String(format: NSLocalizedString("distance_away_format", comment: ""), activitiesVM.distanceFromUser(for: activity)), systemImage: "mappin.and.ellipse")
                    .font(.caption)
                    .foregroundStyle(.white)
                    .padding(8)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(couleurDeFondDistance.opacity(0.9))
                    )
                    .padding([.leading, .top], 10)
            }
        }
        .shadow(color: Color.black.opacity(0.2), radius: 5, x: 0, y: 5)
    }
    
    @ViewBuilder
    private var boutonOuvrirRouteDansMaps: some View {
        if let coords = coordsInfrastructure {
            ZStack {
                OpenInMapsButton(
                    showConfirmation: $showRouteConfirmation,
                    mapItem: $mapRouteItem,
                    label: Label("get_directions".localizedFirstCapitalized, systemImage: "car.fill"),
                    style: .regular,
                    textAlert: "route",
                    fetchMapItem: { completion in
                        PoiSearchVM().openRouteInMaps(
                            destination: coords,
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
    }
    
    @ViewBuilder
    private var boutonRejoindre: some View {
        if !hideJoinButton {
            Button {
                guard !estNonRejoignable else { return }
                Task {
                    do {
                        let utilisateur = try AuthenticationManager.shared.getAuthenticatedUserResult()
                        
                        try await activityService.updateParticipants(
                            for: activity.id!,
                            with: utilisateur.uid,
                            remove: true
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
            updateNotificationStatus: nil
        )
        .withPreviewDependencies([.activityService, .activityDetailsVM])
        .environmentObject(AppVM())
    }
}
