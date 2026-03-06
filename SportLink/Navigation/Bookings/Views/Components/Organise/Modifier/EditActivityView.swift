import SwiftUI
import MapKit

struct EditActivityView: View {
    @EnvironmentObject var activityService: ActivityService
    @EnvironmentObject var activitesVM: ActivityDetailsVM
    @Environment(\.dismiss) var dismiss
    
    @State private var sauvegardeReussie: Bool = false
    @State private var heureSelectionnee: Date = Date()
    @State private var overlayActif: ActiveOverlayType = .none // Changed to use ActiveOverlayType
    @State private var invitationsOuvertesTemporaire: Bool = true
    @State private var descriptionTemporaire: String = ""
    @State private var temporaryParticipantsCount: Int = 0
    @State private var temporaryAllowInvites: Bool = true
    @State private var tempStartTime: Date? = nil
    @State private var tempEndTime: Date? = nil
    
    @Binding var activite: Activity
    var onSauvegarde: () -> Void = {}
    
    @FocusState private var titreEstEnEdition: Bool
    
    private let minGap: TimeInterval = 15 * 60 // 15 minutes
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                champTitreModifiable
                    .padding(.horizontal)
                
                sectionHeure
                
                sectionPlaces
                
                sectionInvitations
                
                sectionDescription
                    .padding(.horizontal)
                    .padding(.bottom)
                
                RoundedFilledButton(fill: .defaultColourPrimary) {
                    activite.description = descriptionTemporaire
                    
                    saveTitle(title: activite.title, activity: activite, activityService: activityService) {
                        saveDate(activity: activite) {
                            saveParticipants(activity: activite) {
                                saveDescription(activity: activite) {
                                    saveInvitationsStatus(activity: activite) {
                                        withAnimation { sauvegardeReussie = true }
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                            onSauvegarde()
                                            dismiss()
                                        }
                                    }
                                }
                            }
                        }
                    }
                } label: {
                    Text("save".localizedFirstCapitalized)
                }
                .padding(.horizontal)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.customBackgroundSecond)
        .scrollBounceBehavior(.basedOnSize)
        .navigationTitle("edit".localizedFirstCapitalized)
        .navigationBarBackButtonHidden()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbarContent }
        .overlay(overlaySauvegarde)
        .overlay(overlayView) // Use the unified overlay view
        .onAppear {
            descriptionTemporaire = activite.description
            temporaryParticipantsCount = activite.numberOfPlayers
            temporaryAllowInvites = activite.areInvitationsOpen
        }
        .onTapGesture { hideKeyboard() }
        .onChange(of: activite.id) { _, _ in
            descriptionTemporaire = activite.description
            temporaryParticipantsCount = activite.numberOfPlayers
            temporaryAllowInvites = activite.areInvitationsOpen
        }
    }
    
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .navigationBarTrailing) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.subheadline)
            }
            .foregroundStyle(.primary)
        }
        
        ToolbarItemGroup(placement: .keyboard) {
            Spacer()
            Button {
                UIApplication.shared.sendAction(
                    #selector(UIResponder.resignFirstResponder),
                    to: nil, from: nil, for: nil
                )
            } label: {
                Image(systemName: "keyboard.chevron.compact.down")
            }
        }
    }
    
    private var champTitreModifiable: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("title_of_the_activity".localizedFirstCapitalized)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.secondary)
            
            HStack {
                TextField("name_of_the_activity".localizedFirstCapitalized, text: $activite.title)
                    .focused($titreEstEnEdition)
                    .submitLabel(.done)
                    .font(.headline)
                    .fontWeight(.regular)
                    .disabled(overlayActif != .none)
                
                Spacer()
                
                Image(systemName: "pencil")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 18, height: 18)
                    .foregroundColor(.secondary)
                    .padding(.trailing, 8)
            }
            .frame(maxWidth: .infinity, minHeight: 50)
            .padding(.horizontal)
            .background(.customBackground)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color(.systemGray2), lineWidth: 1)
            )
            .contentShape(Rectangle())
            .onTapGesture {
                if overlayActif == .none {
                    titreEstEnEdition = true
                }
            }
        }
    }
    
    private var sectionHeure: some View {
        VStack(spacing: 8) {
            Button(action: { overlayActif = .time }) {
                ChevronBox {
                    HStack(spacing: 8) {
                        Image(systemName: "clock")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 20, height: 20)
                        
                        Text(
                            "\(formatter.string(from: activite.date.start)) – \(formatter.string(from: activite.date.end))"
                        )
                        .font(.body)
                        
                        Spacer()
                        
                        Image(systemName: "pencil")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 18, height: 18)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .buttonStyle(.plain)
        }
    }
    
    private var sectionPlaces: some View {
        Button {
            overlayActif = .participants
        } label: {
            ChevronBox(showChevron: false) {
                HStack {
                    Image(systemName: "person.2")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                    
                    Text(String(format: NSLocalizedString("players_count_format", comment: ""), activite.numberOfPlayers))
                    
                    Spacer()
                    
                    Image(systemName: "pencil")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 18, height: 18)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .buttonStyle(.plain)
    }
    
    private var sectionInvitations: some View {
        Button {
            overlayActif = .invites
        } label: {
            ChevronBox(showChevron: false) {
                HStack {
                    Image(systemName: "envelope.open")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                    
                    Text(activite.areInvitationsOpen ? "open_to_guest_invitations".localizedFirstCapitalized : "closed_to_guest_invitations".localizedFirstCapitalized)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    
                    Spacer()
                    
                    Image(systemName: "pencil")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 18, height: 18)
                        .foregroundColor(.secondary)
                }
            }
        }
        .buttonStyle(.plain)
    }
    
    private var overlaySauvegarde: some View {
        Group {
            if sauvegardeReussie {
                ValidationSuccessOverlay(text: "informations_enregistr_es")
            }
        }
    }
    
    // MARK: - Reused Overlays from CreateActivityView
    @ViewBuilder
    private var overlayView: some View {
        switch overlayActif {
        case .time: pickerForTime
        case .participants: pickerForParticipants
        case .invites: pickerForInvites
        default: EmptyView()
        }
    }
    
    private var pickerForTime: some View {
        ModalOverlayContainer(isPresented: Binding(
            get: { overlayActif == .time },
            set: { if !$0 { overlayActif = .none } }
        )) {
            TimePickerOverlay(
                day: Calendar.current.startOfDay(for: activite.date.start),
                minTime: {
                    let cal = Calendar.current
                    let startOfDay = cal.startOfDay(for: activite.date.start)
                    return cal.date(byAdding: .hour, value: 6, to: startOfDay)!
                }(),
                maxTime: {
                    let cal = Calendar.current
                    let startOfDay = cal.startOfDay(for: activite.date.start)
                    return cal.date(byAdding: .hour, value: 22, to: startOfDay)!
                }(),
                minGap: minGap,
                tempStart: Binding(
                    get: { tempStartTime ?? activite.date.start },
                    set: { tempStartTime = $0 }
                ),
                tempEnd: Binding(
                    get: { tempEndTime ?? activite.date.end },
                    set: { tempEndTime = $0 }
                ),
                onClose: {
                    tempStartTime = nil
                    tempEndTime = nil
                    overlayActif = .none
                },
                onConfirm: { start, end in
                    activite.date = TimeWindow(start: start, end: end)
                    tempStartTime = nil
                    tempEndTime = nil
                    overlayActif = .none
                }
            )
        }
    }
    
    private var pickerForParticipants: some View {
        ModalOverlayContainer(isPresented: Binding(
            get: { overlayActif == .participants },
            set: { if !$0 { overlayActif = .none } }
        )) {
            ParticipantsPickerOverlay(
                temporaryCount: Binding(
                    get: { temporaryParticipantsCount },
                    set: { temporaryParticipantsCount = $0 }
                ),
                range: 1..<21,
                currentCount: activite.numberOfPlayers,
                onClose: { overlayActif = .none },
                onConfirm: { count in
                    activite.numberOfPlayers = count
                    overlayActif = .none
                }
            )
            .frame(width: 300)
        }
    }
    
    private var pickerForInvites: some View {
        ModalOverlayContainer(isPresented: Binding(
            get: { overlayActif == .invites },
            set: { if !$0 { overlayActif = .none } }
        )) {
            InvitesPickerOverlay(
                temporaryAllowInvites: $temporaryAllowInvites,
                currentAllowInvites: activite.areInvitationsOpen,
                onClose: { overlayActif = .none },
                onConfirm: { allow in
                    activite.areInvitationsOpen = allow
                    overlayActif = .none
                }
            )
            .frame(width: 300)
        }
    }
    
    private var sectionDescription: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("description".localizedUppercase)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.secondary)
            
            TextEditor(text: $descriptionTemporaire)
                .frame(minHeight: 120)
                .padding(8)
                .scrollContentBackground(.hidden)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.customBackgroundComponent)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color(.systemGray2), lineWidth: 1)
                        )
                )
                .disabled(overlayActif != .none)
        }
    }
    
    // MARK: - Utils
    private var dateFormatter: DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "fr_CA")
        f.dateStyle = .full
        f.timeStyle = .none
        return f
    }
    
    private var formatter: DateFormatter {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        f.timeZone = TimeZone(identifier: "America/Toronto")
        return f
    }
    
    private var nbPlacesRestantes: String {
        let diff = activite.numberOfPlayers - activite.players.count
        return diff == 0 ? "No spot left" : "\(diff) spots left"
    }
    
    private var nomDuParc: String {
        let (_, parcOpt) = activitesVM.infrastructureAndPark(for: activite.infrastructureID)
        return parcOpt?.name ?? ""
    }
    
    private var infra: Infrastructure? {
        let (infraOpt, _) = activitesVM.infrastructureAndPark(for: activite.infrastructureID)
        return infraOpt
    }
}

#Preview {
    EditActivityView(activite: .constant(Activity.mockSamples[0]))
        .withPreviewDependencies([.activityDetailsVM, .activityService])
}
