//
//  CreateView.swift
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

enum CreationMode {
    case activity
    case interest

    var navigationTitleKey: String {
        switch self {
        case .activity: "create_an_activity"
        case .interest: "create_an_activity_interest"
        }
    }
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

struct CreateView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.scenePhase) var scenePhase
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject var appVM: AppData
    @EnvironmentObject var userSession: UserSession
    @EnvironmentObject var vm: CreateActivityVM

    @StateObject private var interestVM = CreateActivityInterestVM()
    
    @State private var showMap = false
    @State private var temporarySportSelection: Sport? = .soccer
    @State private var temporaryInterestSportSelection: Sport? = .soccer
    @State private var temporaryParticipantsCount: Int? = 0
    @State private var temporaryAllowInvites: Bool = true
    @State private var activeOverlay: ActiveOverlayType = .none
    @State private var selectedSportsDisplayNames: Set<String> = [Sport.soccer.displayName]
    @State private var showOverlapAlert = false
    @State private var showTeammatesDropUp = false
    @State private var selectedTeammates: Set<String> = Set<String>()
    @State private var mapSelectionSnapshot: MapSelectionSnapshot?
    
    private let minGap: TimeInterval = 15 * 60 // 15 minutes
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 30) {
                    creationModeBanner()

                    Group {
                        switch appVM.creationMode {
                        case .activity:
                            ActivityCreationContent(
                                vm: vm,
                                userSession: userSession,
                                activeOverlay: $activeOverlay,
                                showMap: $showMap,
                                selectedSportsDisplayNames: $selectedSportsDisplayNames,
                                showTeammatesDropUp: $showTeammatesDropUp,
                                selectedTeammates: $selectedTeammates
                            )
                        case .interest:
                            ActivityInterestCreationContent(
                                vm: interestVM,
                                activeOverlay: $activeOverlay,
                                temporarySportSelection: $temporaryInterestSportSelection
                            )
                        }
                    }
                    .transition(.opacity.combined(with: .move(edge: .trailing)))
                    .padding(.horizontal)
                }
                .padding(.top, 24)
                .animation(.easeInOut(duration: 0.2), value: appVM.creationMode)
            }
            .background(.customBackgroundSecond)
            .navigationTitle(appVM.creationMode.navigationTitleKey.localizedFirstCapitalized)
            .navigationBarTitleDisplayMode(.inline)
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
                vm.resetOuterViewState()
            }
            .fullScreenCover(isPresented: $showMap) {
                NavigationView {
                    InfrastructureSelectionMapView(
                        cancelMapSelection: cancelMapSelection,
                        resetMapSelection: resetMapSelection
                    )
                    .environmentObject(vm)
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
        .onChange(of: interestVM.selectedSport) { _, newSport in
            temporaryInterestSportSelection = newSport
        }
        .onChange(of: appVM.creationMode) { _, newMode in
            activeOverlay = .none
            if newMode == .activity {
                temporarySportSelection = vm.selectedSport
            } else {
                temporaryInterestSportSelection = interestVM.selectedSport
            }
        }
        .onChange(of: vm.selectedInfrastructure) { _, _ in
            Task {
                await vm.refreshPreview(colorScheme: colorScheme)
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
    
    private func creationModeBanner() -> some View {
        HStack(alignment: .center, spacing: 14) {
            if vm.interestSnapshot != nil {
                Text("activity_creation_coming_from_interest_prompt".localizedFirstCapitalized)
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                
                Spacer(minLength: 0)
            } else {
                Image(systemName: appVM.creationMode == .activity ? "lightbulb.fill" : "calendar.badge.plus")
                    .font(.title3)
                    .foregroundStyle(.defaultColourPrimary)

                VStack(alignment: .leading, spacing: 8) {
                    Text(
                        appVM.creationMode == .activity
                            ? "activity_interest_creation_prompt".localizedFirstCapitalized
                            : "activity_creation_prompt".localizedFirstCapitalized
                    )
                    .font(.subheadline)
                    .foregroundStyle(.primary)

                    Button(
                        appVM.creationMode == .activity
                            ? "create_an_activity_interest".localizedFirstCapitalized
                            : "create_an_activity".localizedFirstCapitalized
                    ) {
                        appVM.creationMode = appVM.creationMode == .activity ? .interest : .activity
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.defaultColourPrimary)
                }

                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.gray.opacity(0.12), in: .rect)
    }
    
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .navigationBarTrailing) {
            Button {
                dismiss()
                vm.clearMapStateAndFielsOnExit()
                interestVM.reset()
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
                if appVM.creationMode == .activity {
                    createButton
                } else {
                    createInterestButton
                }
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
                            vm.resetOuterViewState()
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

    private var createInterestButton: some View {
        Button {
            Task {
                guard await interestVM.createInterest() != nil else { return }

                dismiss()
                interestVM.reset()
            }
        } label: {
            HStack(spacing: 8) {
                if interestVM.isCreating {
                    ProgressView()
                        .tint(.white)
                } else {
                    Image(systemName: "checkmark.circle.fill")
                }

                Text("share_your_interest".localizedFirstCapitalized)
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
        .disabled(interestVM.selectedCenter == nil || interestVM.isCreating)
        .alert(
            "unable_to_create_activity_interest".localizedFirstCapitalized,
            isPresented: Binding(
                get: { interestVM.creationError != nil },
                set: { if !$0 { interestVM.creationError = nil } }
            )
        ) {
            Button("ok_2".localizedFirstCapitalized, role: .cancel) { }
        } message: {
            Text(interestVM.creationError ?? "")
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
    
    private func resetMapSelection() {
        mapSelectionSnapshot = nil
        showMap = false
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
                temporarySelection: appVM.creationMode == .activity
                    ? $temporarySportSelection
                    : $temporaryInterestSportSelection,
                currentSelection: appVM.creationMode == .activity
                    ? vm.selectedSport
                    : interestVM.selectedSport,
                onClose: { activeOverlay = .none },
                onConfirm: { confirmed in
                    if let sport = confirmed {
                        if appVM.creationMode == .activity {
                            if sport != vm.selectedSport {
                                vm.resetMapForSelectedSportChange()
                            }
                            vm.selectedSport = sport
                            selectedSportsDisplayNames = [sport.displayName]
                        } else {
                            interestVM.selectedSport = sport
                        }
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
    CreateView()
        .withPreviewDependencies([.userSession])
        .environmentObject(AppData())
        .environmentObject(CreateActivityVM(activityService: PreviewDependencies.activityService))
}
