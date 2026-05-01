//
//  CreerActivitesVue.swift
//  SportLink
//
//  Created by Michel Lamothe on 2025-06-21.
//

import SwiftUI
import CoreLocation
import MapboxMaps

enum ActiveOverlayType {
    case none, sport, date, time, participants, invites
}

struct TripleDatesSelection: Equatable {
    let selected: Date
    let start: Date
    let end: Date
}

private struct MapSelectionSnapshot {
    let selectedParkId: Int32?
    let selectedInfrastructure: SupabaseInfrastructure?
    let viewport: Viewport
}

struct CreateActivityView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.scenePhase) var scenePhase
    @EnvironmentObject var appVM: AppData
    @EnvironmentObject var userSession: UserSession
    @EnvironmentObject var vm: CreateActivityVM
    
    @State private var showMap = false
    @State private var temporarySportSelection: Sport? = .soccer
    @State private var temporaryParticipantsCount: Int? = 0
    @State private var temporaryAllowInvites: Bool = true
    @State private var activeOverlay: ActiveOverlayType = .none
    @State private var selectedSportsDisplayNames: Set<String> = [Sport.soccer.displayName]
    @State private var showOverlapAlert = false
    @State private var showTeammatesDropUp = false
    @State private var selectedTeammates: Set<String> = Set<String>()
    @State private var mapSelectionSnapshot: MapSelectionSnapshot?
    
    private let titleLimit = 30
    private let descriptionLimit = 420
    private let minGap: TimeInterval = 15 * 60 // 15 minutes
    
    var body: some View {
        NavigationStack {
            ScrollView {
                mainContent
            }
            .background(.customBackgroundSecond)
            .onChange(of: vm.startTime) { _, nv in
                if vm.endTime < nv {
                    guard let newEndTime = Calendar.current.date(byAdding: .hour, value: 1, to: nv) else { return }
                    vm.endTime = newEndTime
                }
            }
            .toolbar { toolbarContent }
            .safeAreaInset(edge: .bottom, alignment: .center) { actionBar }
            .onDisappear {
                vm.resetErrors()
            }
            .fullScreenCover(isPresented: $showMap) {
                NavigationView {
                    VStack(alignment: .leading, spacing: 14) {
                        (
                            Text("please_select_an_infrastructure".localizedFirstCapitalized) +
                            Text("you_can_leave_once".localizedFirstCapitalized)
                        )
                        .font(.subheadline.weight(.light))
                        .padding([.top, .horizontal])
                        
                        VStack(spacing: 0) {
                            Divider()
                            // Carte
                            InfrastructureSelectionMapView()
                                .environmentObject(vm)
                        }
                    }
                    .background(.customBackgroundSecond)
                    .navigationTitle("select_a_marker".localizedFirstCapitalized)
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .navigationBarLeading) {
                            Button("cancel".localizedFirstCapitalized) {
                                cancelMapSelection()
                            }
                            .fontWeight(.medium)
                            .foregroundStyle(.blue)
                        }
                        
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button("done".localizedFirstCapitalized) {
                                mapSelectionSnapshot = nil
                                showMap = false
                            }
                            .fontWeight(.medium)
                            .tint(vm.selectedInfrastructure == nil ? .gray : .red)
                            .disabled(vm.selectedInfrastructure == nil)
                        }
                    }
                    .toolbarBackground(Color(.systemBackground), for: .navigationBar)
                    .toolbarBackground(.visible, for: .navigationBar)
                }
                .presentationDetents([.large])
                .presentationCornerRadius(24)
                .interactiveDismissDisabled(true)
            }
        }
        .onTapGesture { hideKeyboard() }
        .overlay(overlayView) // above the toolbar "close" button
        .animation(.easeInOut(duration: 0.15), value: activeOverlay)
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }

            vm.refreshDates()

            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(15))
                vm.refreshDates()
            }
        }
        .onChange(of: vm.selectedSport) { _, newSport in
            temporarySportSelection = newSport
            selectedSportsDisplayNames = [newSport.displayName]
        }
        .onChange(of: vm.selectedInfrastructure) { _, _ in
            Task {
                await vm.refreshPreview()
            }
        }
        .onChange(of: showMap) { _, isPresented in
            if isPresented {
                mapSelectionSnapshot = MapSelectionSnapshot(
                    selectedParkId: vm.selectedParkId,
                    selectedInfrastructure: vm.selectedInfrastructure,
                    viewport: vm.viewport
                )
            }
        }
    }
    
    private var mainContent: some View {
        VStack(spacing: 30) {
            VStack(spacing:18) {
                TitleBox(
                    title: $vm.title,
                    activeOverlay: $activeOverlay,
                    error: $vm.titleError,
                    titleLimit: titleLimit
                )
                
                optionButtons
            }
            
            mapSection
            
            participantsAndInvitesSection
            
            Group {
                if let user = userSession.user, !user.recentTeammates.isEmpty {
                    ZStack(alignment: .bottom) {
                        DescriptionBox(
                            description: $vm.description,
                            activeOverlay: $activeOverlay,
                            descriptionLimit: descriptionLimit
                        )
                        // padding so the button doesn't cover the TextEditor's last lines
                        .padding(.bottom, 80)

                        Dropdown(showTeammates: $showTeammatesDropUp, teammates: userSession.teammatesInfo, selectedTeammates: $selectedTeammates)
                    }
                } else {
                    DescriptionBox(
                        description: $vm.description,
                        activeOverlay: $activeOverlay,
                        descriptionLimit: descriptionLimit
                    )
                }
            }
            .padding(.bottom)
        }
        .padding(.horizontal)
        .padding(.top, 40)
        .navigationTitle("create_an_activity".localizedFirstCapitalized)
        .navigationBarTitleDisplayMode(.inline)
    }
    
    private var optionButtons: some View {
        VStack(spacing: 32) {
            OptionOverlayButton(
                icon: vm.selectedSport.icon,
                text: vm.selectedSport.displayName.capitalized,
                action: { activeOverlay = .sport },
                erreurCouleur: .constant(nil)
            )
            
            OptionOverlayButton(
                icon: "calendar",
                text: vm.selectedDateString,
                action: {
                    vm.refreshDates()
                    activeOverlay = .date
                },
                erreurCouleur: .constant(nil)
            )
            
            OptionOverlayButton(
                icon: "clock",
                text: "\(vm.startTimeString) to \(vm.endTimeString)",
                action: {
                    vm.refreshDates()
                    activeOverlay = .time
                },
                erreurCouleur: .constant(nil)
            )
        }
    }
    
    private var mapSection: some View {
        VStack(spacing: 8) {
            MapPreviewButton(
                vm: vm,
                montrerCarte: $showMap,
                sportChoisis: $selectedSportsDisplayNames,
                infraChoisie: Binding(
                    get: { vm.selectedInfrastructure },
                    set: { vm.selectedInfrastructure = $0 }
                )
            )
            .padding(.horizontal)

            
            
        }
    }
    
    @ViewBuilder
    private var participantsAndInvitesSection: some View {
        VStack(spacing: 16) {
            VStack(spacing: 6) {
                /// Number of participants
                OptionOverlayButton(
                    icon: "person.2",
                    text: vm.participantsText,
                    action: { activeOverlay = .participants },
                    erreurCouleur: $vm.participantsError
                )
                
                Text(vm.participantsError ?? " ")
                    .font(.caption)
                    .foregroundStyle(.defaultColourPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
            }
            
            /// Invitations are open
            OptionOverlayButton(
                icon: vm.allowInvitations ? "figure.child.and.lock.open.fill" : "figure.child.and.lock.fill",
                text: vm.invitationsText,
                action: { activeOverlay = .invites },
                erreurCouleur: .constant(nil)
            )
        }
    }
    
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .navigationBarTrailing) {
            Button {
                dismiss()
                vm.clearMapStateAndFielsOnExit()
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
    
    private var actionBar: some View {
        VStack(spacing: 0) {
            Divider()
            HStack {
                createButton
            }
            .padding(.horizontal)
            .padding(.vertical, 12)
            .background(.customBackgroundComponent)
            .ignoresSafeArea(edges: .bottom)
        }
    }
    
    private var createButton: some View {
        Button {
            Task {
                if vm.validateRequiredFields() {
                    if await vm.activitiesAlreadyExist() {
                        showOverlapAlert = true
                    } else {
                        let aid = await vm.createActivity()
                        guard let aid = aid else { return }
                        
                        for teammateID in Array(selectedTeammates) {
                            try await NotificationRepository.shared.sendActivityInvitation(to: teammateID, activityId: aid)
                        }
                        
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                            dismiss()
                            appVM.selectedTab = .bookings
                            appVM.selectedBookingsTab = .hosting
                            vm.clearMapStateAndFielsOnExit()
                        }
                    }
                }
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                Text("create".localizedFirstCapitalized)
                    .font(.title3)
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
        .buttonStyle(.borderedProminent)
        .tint(.defaultColourPrimary)
        .controlSize(.large)
        .shadow(color: Color.black.opacity(0.15), radius: 4, x: 0, y: 2)
        .padding(.horizontal)
        .disabled(isDisabled)
        .alert("overlapping_detected".localizedFirstCapitalized, isPresented: $showOverlapAlert) {
            Button("ok_2".localizedFirstCapitalized, role: .cancel) { }
        } message: {
            Text("an_activity_is_already".localizedFirstCapitalized)
        }
    }
    
    private var isDisabled: Bool {
        vm.title.isEmpty || vm.participantsCount == 0 || vm.selectedInfrastructure == nil || showOverlapAlert
    }

    private func cancelMapSelection() {
        let snapshot = mapSelectionSnapshot
        mapSelectionSnapshot = nil
        showMap = false

        guard let snapshot else { return }
        DispatchQueue.main.async {
            vm.selectedParkId = snapshot.selectedParkId
            vm.selectedInfrastructure = snapshot.selectedInfrastructure
            vm.viewport = snapshot.viewport
        }
    }
    
    @ViewBuilder
    private var overlayView: some View {
        switch activeOverlay {
        case .sport: pickerForSport
        case .date: pickerForDate
        case .time: pickerForTime
        case .participants: pickerForParticipants
        case .invites: pickerForInvites
        default: EmptyView()
        }
    }
    
    private var pickerForSport: some View {
        ModalOverlayContainer(isPresented: Binding(
            get: { activeOverlay == .sport },
            set: { if !$0 { activeOverlay = .none } }
        )) {
            SportPickerOverlay(
                temporarySelection: $temporarySportSelection,
                currentSelection: vm.selectedSport,
                onClose: { activeOverlay = .none },
                onConfirm: { confirmed in
                    if let sport = confirmed {
                        if sport != vm.selectedSport {
                            vm.resetMapForSelectedSportChange()
                        }
                        vm.selectedSport = sport
                        selectedSportsDisplayNames = [sport.displayName]
                    }
                    activeOverlay = .none
                }
            )
        }
    }
    
    private var pickerForDate: some View {
        ModalOverlayContainer(isPresented: Binding(
            get: { activeOverlay == .date },
            set: { if !$0 { activeOverlay = .none } }
        ), unconstrained: true) {
            DatePickerOverlay(
                temporaryDate: Binding(
                    get: { vm.tempSelectedDate ?? vm.selectedDate },
                    set: { vm.tempSelectedDate = $0 }
                ),
                currentDate: vm.selectedDate,
                range: vm.minDate...vm.maxDate,
                currentStart: vm.tempStartTime ?? vm.startTime,
                currentEnd: vm.tempEndTime ?? vm.endTime,
                minGap: minGap,
                onClose: { activeOverlay = .none },
                onConfirm: { newDate, startOnNewDate, endOnNewDate in
                    vm.selectedDate = newDate
                    vm.startTime = startOnNewDate
                    vm.endTime = endOnNewDate
                    vm.enforceTimeWindow(minGap: minGap)
                    activeOverlay = .none
                }
            )
        }
    }
    
    private var pickerForTime: some View {
        ModalOverlayContainer(isPresented: Binding(
            get: { activeOverlay == .time },
            set: { if !$0 { activeOverlay = .none } }
        )) {
            TimePickerOverlay(
                day: vm.selectedDate,
                minTime: vm.minimumSelectableStartTime(for: vm.selectedDate),
                maxTime: vm.maximumSelectableEndTime(for: vm.selectedDate),
                minGap: minGap,
                tempStart: Binding(
                    get: { vm.tempStartTime ?? vm.startTime },
                    set: { vm.tempStartTime = $0 }
                ),
                tempEnd: Binding(
                    get: { vm.tempEndTime ?? vm.endTime },
                    set: { vm.tempEndTime = $0 }
                ),
                onClose: {
                    vm.tempStartTime = vm.startTime
                    vm.tempEndTime = vm.endTime
                    activeOverlay = .none
                },
                onConfirm: { start, end in
                    vm.startTime = start
                    vm.endTime = end
                    vm.enforceTimeWindow(minGap: minGap)
                    activeOverlay = .none
                }
            )
        }
    }
    
    
    private var pickerForParticipants: some View {
        ModalOverlayContainer(isPresented: Binding(
            get: { activeOverlay == .participants },
            set: { if !$0 { activeOverlay = .none } }
        )) {
            ParticipantsPickerOverlay(
                temporaryCount: Binding(
                    get: { temporaryParticipantsCount ?? vm.participantsCount },
                    set: { temporaryParticipantsCount = $0 }
                ),
                range: 0..<16,
                currentCount: vm.participantsCount,
                onClose: { activeOverlay = .none },
                onConfirm: { count in
                    vm.participantsCount = count
                    activeOverlay = .none
                }
            )
            .frame(width: 300)
        }
    }
    
    private var pickerForInvites: some View {
        ModalOverlayContainer(isPresented: Binding(
            get: { activeOverlay == .invites },
            set: { if !$0 { activeOverlay = .none } }
        )) {
            InvitesPickerOverlay(
                temporaryAllowInvites: $temporaryAllowInvites,
                currentAllowInvites: vm.allowInvitations,
                onClose: { activeOverlay = .none },
                onConfirm: { allow in
                    vm.allowInvitations = allow
                    activeOverlay = .none
                }
            )
            .frame(width: 300)
        }
    }
}

#Preview {
    CreateActivityView()
        .withPreviewDependencies([.userSession])
        .environmentObject(AppData())
        .environmentObject(CreateActivityVM(activityService: PreviewDependencies.activityService))
}
