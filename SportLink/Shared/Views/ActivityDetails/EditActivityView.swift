import SwiftUI
import MapKit

struct EditActivityView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var draftActivity: Activity
    @State private var isSaving = false
    @State private var saveErrorMessage: String?
    @State private var heureSelectionnee: Date = Date()
    @State private var overlayActif: ActiveOverlayType = .none // Changed to use ActiveOverlayType
    @State private var invitationsOuvertesTemporaire: Bool = true
    @State private var temporaryParticipantsCount: Int = 0
    @State private var temporaryAllowInvites: Bool = true
    @State private var tempStartTime: Date? = nil
    @State private var tempEndTime: Date? = nil
    
    @Binding var confirmDeletion: Bool
    let onSaved: (Activity) -> Void

    init(
        activity: Activity,
        confirmDeletion: Binding<Bool>,
        onSaved: @escaping (Activity) -> Void = { _ in }
    ) {
        self._confirmDeletion = confirmDeletion
        self._draftActivity = State(initialValue: activity)
        self.onSaved = onSaved
    }
    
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
            }
            .padding(.top, 24)
        }
        .safeAreaBar(edge: .top) { customTopBar }
        .safeAreaBar(edge: .bottom) { deleteAction }
        .background(.customBackgroundSecond)
        .scrollBounceBehavior(.basedOnSize)
        .toolbar { toolbarContent }
        .overlay(overlayView) // use the unified overlay view
        .interactiveDismissDisabled(isSaving)
        .alert(
            "error".localizedFirstCapitalized,
            isPresented: Binding(
                get: { saveErrorMessage != nil },
                set: { if !$0 { saveErrorMessage = nil } }
            )
        ) {
            Button("ok_2".localizedFirstCapitalized, role: .cancel) { }
        } message: {
            Text(saveErrorMessage ?? "")
        }
        .onAppear {
            temporaryParticipantsCount = draftActivity.numberOfPlayers
            temporaryAllowInvites = draftActivity.areInvitationsOpen
        }
        .onTapGesture { hideKeyboard() }
    }
    
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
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

    private var customTopBar: some View {
        ZStack {
            Text("edit".localizedFirstCapitalized)
                .font(.headline)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: 200)

            HStack {
                Button(action: cancel) {
                    Text("cancel".localizedFirstCapitalized)
                        .padding(.vertical, 10)
                        .padding(.horizontal, 12)
                        .glassEffect(.clear.interactive(), in: .capsule)
                }
                .fontWeight(.medium)
                .foregroundStyle(isSaving ? .gray : .blue)
                .disabled(isSaving)
                
                Spacer()

                Button {
                    Task {
                        await saveChanges()
                    }
                } label: {
                    if isSaving {
                        ProgressView()
                            .tint(.primary)
                            .accessibilityLabel("loading".localizedFirstCapitalized)
                    } else {
                        Text("save".localizedFirstCapitalized)
                            .foregroundStyle(.red)
                    }
                }
                .fontWeight(.medium)
                .disabled(isSaving)
                .padding(.vertical, 10)
                .padding(.horizontal, 12)
                .glassEffect(.clear.interactive(), in: .capsule)
            }
        }
        .frame(height: 44)
        .padding(.horizontal)
        .padding(.bottom, 4)
    }

    private var deleteAction: some View {
        RoundedStrokeButton(fill: .clear, strokeColor: .defaultColourSecondary) {
            confirmDeletion = true
            dismiss()
        } label: {
            Text("delete_activity".localizedFirstCapitalized)
        }
        .disabled(isSaving)
        .padding(.horizontal)
        .padding(.vertical, 12)
        .background(.customBackgroundSecond)
    }
    
    private var champTitreModifiable: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("title_of_the_activity".localizedFirstCapitalized)
                .font(.headline.weight(.semibold))
                .foregroundColor(.secondary)
                .padding(.leading, 12)
            
            HStack {
                TextField("name_of_the_activity".localizedFirstCapitalized, text: $draftActivity.title)
                    .focused($titreEstEnEdition)
                    .submitLabel(.done)
                    .font(.headline)
                    .fontWeight(.regular)
                    .disabled(overlayActif != .none || isSaving)
                
                Spacer()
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
                if overlayActif == .none && !isSaving {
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
                            "\(formatter.string(from: draftActivity.date.start)) – \(formatter.string(from: draftActivity.date.end))"
                        )
                        .font(.body)
                        
                        Spacer()
                    }
                }
            }
            .buttonStyle(.plain)
            .disabled(isSaving)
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
                    
                    Text(String(format: NSLocalizedString("players_count_format", comment: ""), draftActivity.numberOfPlayers))
                    
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            }
        }
        .buttonStyle(.plain)
        .disabled(isSaving)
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
                    
                    Text(draftActivity.areInvitationsOpen ? "open_to_guest_invitations".localizedFirstCapitalized : "closed_to_guest_invitations".localizedFirstCapitalized)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    
                    Spacer()
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(isSaving)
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
                day: Calendar.current.startOfDay(for: draftActivity.date.start),
                minTime: {
                    let cal = Calendar.current
                    let startOfDay = cal.startOfDay(for: draftActivity.date.start)
                    return cal.date(byAdding: .hour, value: 6, to: startOfDay)!
                }(),
                maxTime: {
                    let cal = Calendar.current
                    let startOfDay = cal.startOfDay(for: draftActivity.date.start)
                    return cal.date(byAdding: .hour, value: 22, to: startOfDay)!
                }(),
                minGap: minGap,
                tempStart: Binding(
                    get: { tempStartTime ?? draftActivity.date.start },
                    set: { tempStartTime = $0 }
                ),
                tempEnd: Binding(
                    get: { tempEndTime ?? draftActivity.date.end },
                    set: { tempEndTime = $0 }
                ),
                onClose: {
                    tempStartTime = nil
                    tempEndTime = nil
                    overlayActif = .none
                },
                onConfirm: { start, end in
                    draftActivity.date = TimeWindow(start: start, end: end)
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
                currentCount: draftActivity.numberOfPlayers,
                onClose: { overlayActif = .none },
                onConfirm: { count in
                    draftActivity.numberOfPlayers = count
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
                currentAllowInvites: draftActivity.areInvitationsOpen,
                onClose: { overlayActif = .none },
                onConfirm: { allow in
                    draftActivity.areInvitationsOpen = allow
                    overlayActif = .none
                }
            )
            .frame(width: 300)
        }
    }
    
    private var sectionDescription: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("description".localizedFirstCapitalized)
                .font(.headline.weight(.semibold))
                .foregroundColor(.secondary)
                .padding(.leading, 12)
            
            TextEditor(text: $draftActivity.description)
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
                .disabled(overlayActif != .none || isSaving)
        }
    }
    
    // MARK: - Utils
    @MainActor
    private func saveChanges() async {
        guard !isSaving else { return }

        titreEstEnEdition = false
        isSaving = true
        saveErrorMessage = nil

        let activityToSave = draftActivity

        do {
            let savedActivity = try await saveActivityChanges(activityToSave)
            onSaved(savedActivity)
            dismissAfterSuccessfulSave()
        } catch {
            isSaving = false
            saveErrorMessage = "your_changes_could_not".localizedFirstCapitalized
            print("Unable to save activity changes: \(error)")
        }
    }

    private func cancel() {
        dismiss()
    }

    private func dismissAfterSuccessfulSave() {
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 100_000_000)
            dismiss()
        }
    }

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
        let diff = draftActivity.numberOfPlayers - draftActivity.players.count
        return diff == 0 ? "No spot left" : "\(diff) spots left"
    }
    
    private var nomDuParc: String {
        return draftActivity.location.parkName
    }
}

#Preview {
    EditActivityView(activity: Activity.mockSamples[0], confirmDeletion: .constant(false))
        .withPreviewDependencies([.activityDetailsVM, .activityService])
}
