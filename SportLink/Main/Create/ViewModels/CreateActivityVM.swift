//
//  CreerActiviteVueModele.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-06.
//

import Foundation
import SwiftUI
import MapboxMaps
import Combine

@MainActor
class CreateActivityVM: ObservableObject {
    private static let defaultMinGap: TimeInterval = 15 * 60
    private static let defaultDuration: TimeInterval = 60 * 60
    private static let openingHour = 6
    private static let closingHour = 22

    private struct DateSelection {
        let selectedDate: Date
        let startTime: Date
        let endTime: Date
    }

    private let activityService: ActivityService
    private let gestionnaireLocalisation: LocalizationManager = LocalizationManager.shared
    private let mapState: ParkInfrastructureMapState
    private var cancellables = Set<AnyCancellable>()
    var previewGenerationRequestId = 0

    @Published var previewImage: UIImage?
    @Published var isGeneratedPreview = false

    @Published var title: String = ""
    @Published var selectedSport: Sport = .soccer
    @Published var selectedDate: Date
    @Published var startTime: Date
    @Published var endTime: Date
    @Published var tempSelectedDate: Date?
    @Published var tempStartTime: Date?
    @Published var tempEndTime: Date?
    @Published var participantsCount: Int = 0
    @Published var description: String = ""
    @Published var allowInvitations: Bool = true
    @Published var minDate: Date
    @Published var maxDate: Date

    // MARK: - Erreurs de création (inline)
    @Published var titleError: String? = nil
    @Published var participantsError: String? = nil
    @Published var infrastructureError: String? = nil

    /// Snapshot indicating that the current activity creation is coming from an activity interest (`JoinedActivityInterestsView`)
    @Published var interestSnapshot: ActivityInterestSnapshot? = nil

    init(activityService: ActivityService) {
        self.activityService = activityService
        self.mapState = ParkInfrastructureMapState()

        let maintenant = Date.now
        let calendrier = Calendar.current
        let selectionParDefaut = Self.defaultSelection(from: maintenant, calendar: calendrier)

        self.selectedDate = selectionParDefaut.selectedDate
        self.tempSelectedDate = selectionParDefaut.selectedDate
        self.minDate = maintenant
        self.startTime = selectionParDefaut.startTime
        self.tempStartTime = selectionParDefaut.startTime
        self.endTime = selectionParDefaut.endTime
        self.tempEndTime = selectionParDefaut.endTime
        self.maxDate = calendrier.date(byAdding: .weekOfYear, value: 4, to: selectionParDefaut.selectedDate)!
        bindMapState()
    }

    var selectedInfrastructure: SupabaseInfrastructure? {
        get { mapState.selectedInfrastructure }
        set { mapState.selectedInfrastructure = newValue }
    }

    var selectedParkId: Int32? {
        get { mapState.selectedParkId }
        set { mapState.selectedParkId = newValue }
    }

    var parks: [SupabasePark] {
        get { mapState.parks }
        set { mapState.parks = newValue }
    }

    var infrastructures: [SupabaseInfrastructure] {
        get { mapState.infrastructures }
        set { mapState.infrastructures = newValue }
    }

    var isLoadingParks: Bool {
        get { mapState.isLoadingParks }
        set { mapState.isLoadingParks = newValue }
    }

    var parkCameraRequestId: Int {
        get { mapState.parkCameraRequestId }
        set { mapState.parkCameraRequestId = newValue }
    }

    var cameraBoundsOnLoading: CoordinateBounds? {
        get { mapState.cameraBoundsOnLoading }
        set { mapState.cameraBoundsOnLoading = newValue }
    }

    var selectedParkPolygonPoints: [[[Point]]] {
        get { mapState.selectedParkPolygonPoints }
        set { mapState.selectedParkPolygonPoints = newValue }
    }

    var viewport: Viewport {
        get { mapState.viewport }
        set { mapState.viewport = newValue }
    }

    func clearMapStateAndFielsOnExit() {
        mapState.resetForFreshInitialMapLoad()
        title = ""
        selectedSport = .soccer
        participantsCount = 0
        description = ""
    }

    func resetMapForSelectedSportChange() {
        mapState.resetForFreshInitialMapLoad()
    }

    private func bindMapState() {
        mapState.objectWillChange
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)
    }

    func refreshDates(now: Date = .now) {
        let calendrier = Calendar.current
        let selectionParDefaut = Self.defaultSelection(
            from: now,
            preferredDuration: committedDuration,
            calendar: calendrier
        )

        // Always update the boundaries
        self.minDate = now
        self.maxDate = calendrier.date(byAdding: .weekOfYear, value: 4, to: selectionParDefaut.selectedDate)!

        if Self.selectionNeedsRefresh(
            selectedDate: selectedDate,
            startTime: startTime,
            now: now,
            calendar: calendrier
        ) {
            selectedDate = selectionParDefaut.selectedDate
            startTime = selectionParDefaut.startTime
            endTime = selectionParDefaut.endTime
        }

        let tempDate = tempSelectedDate ?? selectedDate
        let tempStart = tempStartTime ?? startTime
        if Self.selectionNeedsRefresh(
            selectedDate: tempDate,
            startTime: tempStart,
            now: now,
            calendar: calendrier
        ) {
            let tempSelection = Self.defaultSelection(
                from: now,
                preferredDuration: temporaryDuration,
                calendar: calendrier
            )
            applyTemporarySelection(tempSelection)
        }
    }

    func prepareForRecreatedActivity(_ activity: Activity, now: Date = .now) {
        let calendrier = Calendar.current
        let selection = Self.recreatedSelection(
            from: activity.date,
            now: now,
            calendar: calendrier
        )

        resetErrors()
        interestSnapshot = nil
        title = activity.title
        selectedSport = Sport.fromJSONName(activity.sport)
        participantsCount = activity.numberOfPlayers
        description = activity.description
        allowInvitations = activity.areInvitationsOpen
        minDate = now
        maxDate = calendrier.date(byAdding: .weekOfYear, value: 4, to: selection.selectedDate)!
        applyCommittedSelection(selection)
        applyTemporarySelection(selection)
    }

    func minimumSelectableStartTime(for date: Date, now: Date = .now) -> Date {
        let calendrier = Calendar.current
        if let minimum = Self.minimumStartTime(on: date, now: now, calendar: calendrier) {
            return minimum
        }

        return Self.defaultSelection(from: now, calendar: calendrier).startTime
    }

    func maximumSelectableEndTime(for date: Date) -> Date {
        Self.closingTime(on: date, calendar: .current)
    }

    func enforceTimeWindow(minGap: TimeInterval = 15 * 60, now: Date = .now) {
        let calendrier = Calendar.current
        let dateSelectionnee = selectedDate
        guard let borneMin = Self.minimumStartTime(on: dateSelectionnee, now: now, calendar: calendrier) else {
            let selectionParDefaut = Self.defaultSelection(
                from: now,
                preferredDuration: committedDuration,
                calendar: calendrier
            )
            applyCommittedSelection(selectionParDefaut)
            return
        }
        let borneMax = maximumSelectableEndTime(for: dateSelectionnee)
        let debutMax = borneMax.addingTimeInterval(-minGap)

        var debut = dateSelectionnee
        let heureDebut = calendrier.component(.hour, from: startTime)
        let minuteDebut = calendrier.component(.minute, from: startTime)
        if let composee = calendrier.date(bySettingHour: heureDebut, minute: minuteDebut, second: 0, of: dateSelectionnee) {
            debut = composee
        }
        debut = min(max(debut, borneMin), debutMax)

        var fin = dateSelectionnee
        let heureFin = calendrier.component(.hour, from: endTime)
        let minuteFin = calendrier.component(.minute, from: endTime)
        if let composee = calendrier.date(bySettingHour: heureFin, minute: minuteFin, second: 0, of: dateSelectionnee) {
            fin = composee
        }
        let finMin = debut.addingTimeInterval(minGap)
        fin = min(max(fin, finMin), borneMax)

        startTime = debut
        endTime = fin
        tempStartTime = debut
        tempEndTime = fin
    }

    private static func openingTime(on date: Date, calendar: Calendar) -> Date {
        calendar.date(bySettingHour: openingHour, minute: 0, second: 0, of: date)!
    }

    private static func closingTime(on date: Date, calendar: Calendar) -> Date {
        calendar.date(bySettingHour: closingHour, minute: 0, second: 0, of: date)!
    }

    private static func defaultSelection(
        from now: Date,
        preferredDuration: TimeInterval = defaultDuration,
        calendar: Calendar
    ) -> DateSelection {
        let start = initialStartDate(from: now, calendar: calendar)
        let end = adjustedEndTime(
            for: start,
            preferredDuration: preferredDuration,
            calendar: calendar
        )
        return DateSelection(selectedDate: start, startTime: start, endTime: end)
    }

    private static func minimumStartTime(on date: Date, now: Date, calendar: Calendar) -> Date? {
        let startOfSelectedDay = calendar.startOfDay(for: date)
        let startOfToday = calendar.startOfDay(for: now)

        guard startOfSelectedDay >= startOfToday else { return nil }

        let opening = openingTime(on: date, calendar: calendar)
        guard startOfSelectedDay == startOfToday else { return opening }

        let latestStart = closingTime(on: date, calendar: calendar).addingTimeInterval(-defaultMinGap)
        let roundedNow = roundUpToQuarterHour(now, calendar: calendar)
        let minimum = max(opening, roundedNow)

        guard minimum <= latestStart else { return nil }
        return minimum
    }

    private static func selectionNeedsRefresh(
        selectedDate: Date,
        startTime: Date,
        now: Date,
        calendar: Calendar
    ) -> Bool {
        guard let minimum = minimumStartTime(on: selectedDate, now: now, calendar: calendar) else {
            return true
        }

        let hour = calendar.component(.hour, from: startTime)
        let minute = calendar.component(.minute, from: startTime)
        let startOnSelectedDate = calendar.date(
            bySettingHour: hour,
            minute: minute,
            second: 0,
            of: selectedDate
        ) ?? startTime

        return startOnSelectedDate < minimum
    }

    private static func adjustedEndTime(
        for start: Date,
        preferredDuration: TimeInterval,
        calendar: Calendar
    ) -> Date {
        let closing = closingTime(on: start, calendar: calendar)
        let normalizedDuration = max(preferredDuration, defaultMinGap)
        return min(start.addingTimeInterval(normalizedDuration), closing)
    }

    private static func recreatedSelection(
        from sourceWindow: TimeWindow,
        now: Date,
        calendar: Calendar
    ) -> DateSelection {
        let today = calendar.startOfDay(for: now)
        let sourceStart = sourceWindow.interval.start
        let duration = max(sourceWindow.interval.duration, defaultMinGap)

        if let minimumToday = minimumStartTime(on: today, now: now, calendar: calendar) {
            let preferredToday = timeOnDay(from: sourceStart, day: today, calendar: calendar)
            let latestStartToday = closingTime(on: today, calendar: calendar)
                .addingTimeInterval(-defaultMinGap)

            if preferredToday >= minimumToday && preferredToday <= latestStartToday {
                return DateSelection(
                    selectedDate: preferredToday,
                    startTime: preferredToday,
                    endTime: adjustedEndTime(for: preferredToday, preferredDuration: duration, calendar: calendar)
                )
            }
        }

        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today)!
        let preferredTomorrow = timeOnDay(from: sourceStart, day: tomorrow, calendar: calendar)
        let earliestStartTomorrow = openingTime(on: tomorrow, calendar: calendar)
        let latestStartTomorrow = closingTime(on: tomorrow, calendar: calendar)
            .addingTimeInterval(-defaultMinGap)
        let start = min(max(preferredTomorrow, earliestStartTomorrow), latestStartTomorrow)

        return DateSelection(
            selectedDate: start,
            startTime: start,
            endTime: adjustedEndTime(for: start, preferredDuration: duration, calendar: calendar)
        )
    }

    private static func timeOnDay(from source: Date, day: Date, calendar: Calendar) -> Date {
        calendar.date(
            bySettingHour: calendar.component(.hour, from: source),
            minute: calendar.component(.minute, from: source),
            second: 0,
            of: day
        ) ?? day
    }

    private static func initialStartDate(from now: Date, calendar: Calendar) -> Date {
        let roundedNow = roundUpToQuarterHour(now, calendar: calendar)
        let openToday = openingTime(on: now, calendar: calendar)
        let closeToday = closingTime(on: now, calendar: calendar)
        let latestStartToday = closeToday.addingTimeInterval(-defaultMinGap)

        if roundedNow < openToday {
            return openToday
        }
        if roundedNow <= latestStartToday {
            return roundedNow
        }

        let tomorrow = calendar.date(byAdding: .day, value: 1, to: now)!
        return openingTime(on: tomorrow, calendar: calendar)
    }

    private static func roundUpToQuarterHour(_ date: Date, calendar: Calendar) -> Date {
        let minute = calendar.component(.minute, from: date)
        let remainder = minute % 15
        if remainder == 0 {
            return calendar.date(bySetting: .second, value: 0, of: date) ?? date
        }
        let delta = 15 - remainder
        let shifted = calendar.date(byAdding: .minute, value: delta, to: date) ?? date
        return calendar.date(bySetting: .second, value: 0, of: shifted) ?? shifted
    }

    private var committedDuration: TimeInterval {
        max(endTime.timeIntervalSince(startTime), Self.defaultMinGap)
    }

    private var temporaryDuration: TimeInterval {
        let debut = tempStartTime ?? startTime
        let fin = tempEndTime ?? endTime
        return max(fin.timeIntervalSince(debut), Self.defaultMinGap)
    }

    private func applyCommittedSelection(_ selection: DateSelection) {
        selectedDate = selection.selectedDate
        startTime = selection.startTime
        endTime = selection.endTime
    }

    private func applyTemporarySelection(_ selection: DateSelection) {
        tempSelectedDate = selection.selectedDate
        tempStartTime = selection.startTime
        tempEndTime = selection.endTime
    }

    func resetErrors() {
        titleError = nil
        participantsError = nil
        infrastructureError = nil
    }

    func resetOuterViewState() {
        interestSnapshot = nil
    }

    func validateRequiredFields() -> Bool {
        resetErrors()

        if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            titleError = "please_enter_a_title".localizedFirstCapitalized
        }
        if selectedInfrastructure == nil {
            infrastructureError = "please_select_a_location".localizedFirstCapitalized
        }
        if participantsCount == 0 {
            participantsError = "please_set_the_number".localizedFirstCapitalized
        }
        return titleError == nil && infrastructureError == nil && participantsError == nil
    }

    private func resolveUserCoordinate() async -> CLLocationCoordinate2D? {
        do {
            let loc = try await gestionnaireLocalisation.currentLocation
            return loc.coordinate
        } catch {
            return gestionnaireLocalisation.location?.coordinate
        }
    }

    func createActivity() async -> String? {
        // Créer l'intervalle de date
        let calendrier = Calendar.current
        let dateDebut = calendrier.date(bySettingHour: calendrier.component(.hour, from: startTime),
                                        minute: calendrier.component(.minute, from: startTime),
                                        second: 0,
                                        of: selectedDate) ?? selectedDate

        let dateFin = calendrier.date(bySettingHour: calendrier.component(.hour, from: endTime),
                                      minute: calendrier.component(.minute, from: endTime),
                                      second: 0,
                                      of: selectedDate) ?? dateDebut.addingTimeInterval(3600)
        let interval = DateInterval(start: dateDebut, end: dateFin)
        guard let infra = selectedInfrastructure else {
            print("Aucune infrastructure sélectionnée")
            return nil
        }

        // Créer l’activité
        let park = parks.first(where: { $0.id == selectedParkId })
        let location = LocationSnapshot(
            infrastructureId: String(infra.id),
            parkId: String(infra.park_id),
            parkName: park?.name ?? "",
            latitude: infra.center.value.coordinates.latitude,
            longitude: infra.center.value.coordinates.longitude,
            sport: infra.sport
        )

        do {
            let utilisateur = try AuthenticationManager.shared.getAuthenticatedUserResult()

            let activity = Activity(
                title: title,
                organizerId: utilisateur.uid.toUserID,
                location: location,
                sport: selectedSport,
                date: interval,
                numberOfPlayers: participantsCount,
                players: [],
                description: description,
                status: .open,
                areInvitationsOpen: {
                    if let count = interestSnapshot?.participants.count {
                        return count < participantsCount
                    } else {
                        return allowInvitations
                    }
                }()
            )

            let activityId = try activityService.saveActivityAsync(activity: activity)

            // delete interest && send notification
            if var interestSnapshot {
                FirestoreActivityInterestRepository.shared.delete(interestSnapshot.interestId)

                for i in 0..<interestSnapshot.participants.count {
                    if (interestSnapshot.participants[i].id == utilisateur.uid) {
                        interestSnapshot.participants.remove(at: i)
                    }
                }

                try await FirestoreActivityInterestRepository.shared.createNotification(
                    for: interestSnapshot.participants.map(\.id),
                    activityId: activityId
                )
            }

            return activityId

        } catch {
            print("Erreur lors de l'enregistrement de l'activité : \(error)")
            return nil
        }
    }

    func activitiesAlreadyExist() async -> Bool {
        guard let infraId = selectedInfrastructure?.id else { return false }
        let activitesConverties = await activityService.fetchActivitiesByInfrastructure(infraId: String(infraId))

        let calendrier = Calendar.current
        let intervalFiltre = DateInterval(start: startTime, end: endTime)

        let activitesFiltrees = activitesConverties
            .filter { calendrier.isDate($0.date.start, inSameDayAs: startTime) }
            .filter { activite in
                let intervalAct = DateInterval(start: activite.date.start, end: activite.date.end)
                return intervalAct.intersects(intervalFiltre)
            }

        if activitesFiltrees.isEmpty {
            return false
        }
        return true
    }

    func distanceFromUser(for infra: SupabaseInfrastructure?) -> String {
        guard
            let userLoc = gestionnaireLocalisation.location?.coordinate,
            let infraCoords = infra?.center.value.coordinates
        else { return "" }

        let dist = distanceBetweenCoordinates(
            position1: userLoc,
            position2: infraCoords
        )
        return formatDistance(dist)
    }

    func injectSelection(park: SupabasePark, infrastructure: SupabaseInfrastructure) {
        infrastructureError = nil
        mapState.injectSelection(park: park, infrastructure: infrastructure)
    }

    func selectInfrastructure(_ infrastructure: SupabaseInfrastructure) {
        infrastructureError = nil
        selectedInfrastructure = infrastructure
        selectedParkId = infrastructure.park_id
    }

    func fetchInfrastructures(for parkId: Int32) async {
        await mapState.fetchInfrastructures(
            for: parkId,
            infrastructureMatches: infrastructureMatchesSelectedSports
        )
    }

    func fetchParksOnFirstMapLoadIfNeeded(currentLocation: CLLocation) async {
        await mapState.fetchParksOnFirstMapLoadIfNeeded(
            currentLocation: currentLocation,
            selectedSports: selectedSport.backendQueryAliases,
            parkMatches: parkMatchesSelectedSports
        )
    }

    func parkMatchesSelectedSports(_ park: SupabasePark) -> Bool {
        park.sports.contains { Sport.resolved(from: $0) == selectedSport }
    }

    func infrastructureMatchesSelectedSports(_ infrastructure: SupabaseInfrastructure) -> Bool {
        Sport.resolved(from: infrastructure.sport) == selectedSport
    }

    func refreshPreview(colorScheme: ColorScheme) async {
        previewGenerationRequestId += 1
        let requestId = previewGenerationRequestId
        isGeneratedPreview = true

        let mapStyle = MapStyle.standard(
            lightPreset: colorScheme == .light ? .day : .dusk,
            showPointOfInterestLabels: false
        )

        let image: UIImage?
        if let infrastructure = selectedInfrastructure {
            let infrastructurePoint = CLLocationCoordinate2D(
                latitude: infrastructure.center.value.coordinates.latitude,
                longitude: infrastructure.center.value.coordinates.longitude
            )
            image = await MapSnapshotGenerator.generateSnapshot(
                infrastructurePoint: infrastructurePoint,
                mapStyle: mapStyle
            )
        } else {
            image = await MapSnapshotGenerator.generateDefaultSnapshot(mapStyle: mapStyle)
        }

        if previewGenerationRequestId != requestId { return }

        if let image {
            previewImage = image
        }
        isGeneratedPreview = false
    }

    // MARK: - Helpers
    var selectedDateString: String {
        let f = DateFormatter(); f.dateStyle = .medium; return f.string(from: selectedDate)
    }

    var startTimeString: String {
        let f = DateFormatter(); f.timeStyle = .short; return f.string(from: startTime)
    }

    var endTimeString: String {
        let f = DateFormatter(); f.timeStyle = .short; return f.string(from: endTime)
    }

    var participantsText: String {
        let nb = participantsCount
        if nb > 0 {
            return String(format: NSLocalizedString("participants_count_format", comment: ""), nb)
        } else {
            return "number_of_participants".localizedFirstCapitalized
        }
    }

    var invitationsText: String {
        return allowInvitations
            ? "open_to_guests_invitations".localizedFirstCapitalized
            : "close_to_guests_invitations".localizedFirstCapitalized
    }
}

extension CreateActivityVM {

    func clearSelectedParkDetails() { mapState.clearSelectedParkDetails() }

    func markParkCameraRequestHandled(_ id: Int) { mapState.markParkCameraRequestHandled(id) }

    func centerCameraOnInfrastructurePin(_ coordinates: LocationCoordinate2D) { mapState.centerCameraOnInfrastructurePin(coordinates) }

    func prepareInjectedSelectionIfNeeded() async -> Bool { await mapState.prepareSelectedParkIfNeeded(infrastructureMatches: infrastructureMatchesSelectedSports) }

    func fetchParksOnSearch(bounds: CoordinateBounds?) async { await mapState.fetchParksOnSearch(bounds: bounds, selectedSports: selectedSport.backendQueryAliases, parkMatches: parkMatchesSelectedSports) }

    func cacheIdleCameraState(_ cameraState: CameraState) { mapState.cacheIdleCameraState(cameraState) }

    func checkIfSelectedParkCanBeDeselected(currentBounds: CoordinateBounds?) -> Bool { mapState.checkIfSelectedParkCanBeDeselected(currentBounds: currentBounds) }

    func clearSelectedPark() { mapState.clearSelectedPark() }

    func setActivityInterestSnapshot(_ snapshot: ActivityInterestSnapshot) {
        interestSnapshot = snapshot
    }
}
