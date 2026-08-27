//
//  Session.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-08-10.
//

import Foundation
import SwiftUI
import FirebaseFirestore
import CoreLocation

@MainActor
class UserBestStats: ObservableObject {
    @Published var level: Int
    @Published var points: Double
    @Published var levelThreshold: Double
    @Published var sport: Sport
    
    init(level: Int = 1, points: Double = 0, levelThreshold: Double = 100, sport: Sport = .soccer) {
        self.level = level
        self.points = points
        self.levelThreshold = levelThreshold
        self.sport = sport
    }
}

@MainActor
class UserSession: ObservableObject {
    private let locationManager = LocalizationManager.shared
    private let recommendedActivitiesCount = 3
    
    @Published var avatar: UIImage? = nil
    @Published var user: User? = nil
    @Published var activities: [Activity] = []
    @Published var bestStats: UserBestStats?
    @Published var teammatesInfo: [ShortUserProfileDescription] = []
    @Published var activityInterests: [ActivityInterest] = []
    @Published var joinedActivityInterests: [ActivityInterest] = []
    @Published private(set) var isReady: Bool = false
    
    private var activitiesListener: ListenerRegistration?
    private var userListener: ListenerRegistration?
    private var activityInterestsListener: ListenerRegistration?
    
    private let midnightTimestamp: Timestamp
    private var allActivities: [Activity] = []
    private var avatarCache: UIImage? = nil
    private var hasLoadedUser = false
    private var hasLoadedActivities = false
    private var hasStarted = false
    private let userService = UserService.shared

    init() {
        self.midnightTimestamp = UserSession.createMidnightTimestamp()
    }
    
    deinit {
        activitiesListener?.remove()
        userListener?.remove()
        activityInterestsListener?.remove()
    }
    
    func start() {
        guard !hasStarted else { return }
        hasStarted = true
        
        listenForUser()
        listenForActivities()
        listenForActivityInterests()
    }
    
    private static func createMidnightTimestamp() -> Timestamp {
        return Timestamp(date: Calendar.current.startOfDay(for: Date()))
    }
    
    func bindingActivity(id: String) -> Binding<Activity>? {
        guard let index = activities.firstIndex(where: { $0.id == id }) else { return nil }
        return Binding(
            get: { self.activities[index] },
            set: { self.activities[index] = $0 }
        )
    }
    
    private func listenForUser() {
        do {
            let authenticatedUser = try AuthenticationManager.shared.getAuthenticatedUserResult()
            
            let docRef = Firestore.firestore()
                .collection("users")
                .document(authenticatedUser.uid)
            
            userListener = docRef.addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }
                
                if let error {
                    print("User listener error: \(error)")
                    self.hasLoadedUser = true
                    self.updateIsReady()
                    return
                }
                
                guard let data = snapshot?.data() else {
                    self.hasLoadedUser = true
                    self.updateIsReady()
                    return
                }
                
                var (userObj, picture) = mapToUser(data, auth: authenticatedUser)
                
                userObj.id = authenticatedUser.uid
                self.user = userObj
                
                if userObj.recentTeammates.isEmpty {
                      teammatesInfo = []
                  } else {
                      Task { [weak self] in
                          guard let self else { return }
                          teammatesInfo = await userService.fetchTeammates(
                              teammateIds: userObj.recentTeammates
                          )
                      }
                  }
                
                // An empty URL means the profile photo was removed.
                if picture.isEmpty {
                    self.avatarCache = nil
                    self.avatar = nil
                } else {
                    Task { await self.loadAvatar(from: picture) }
                }
                
                // important: activities depend on user prefs
                self.applyFilters()
                
                self.hasLoadedUser = true
                self.updateIsReady()
            }
        } catch {
            print("Unable to start user listener: \(error)")
            hasLoadedUser = true
            updateIsReady()
        }
    }
    
    private func listenForActivities() {
        let docRef = Firestore.firestore()
            .collection("activities")
            .whereField("date.start", isGreaterThanOrEqualTo: midnightTimestamp) // avoid fetching past activities
        
        // Fetch activities and filter based on user preferences
        activitiesListener = docRef.addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }
                if let error {
                    print("Fetch activities error: \(error)")
                    self.hasLoadedActivities = true
                    self.updateIsReady()
                    return
                }
                
                guard let docs = snapshot?.documents else {
                    self.hasLoadedActivities = true
                    self.updateIsReady()
                    return
                }

                do {
                    let dtos = try docs.map { try $0.data(as: ActivityDTO.self) }
                    self.allActivities = dtos.map { $0.toActivity() }
                    self.applyFilters()
                    self.hasLoadedActivities = true
                    self.updateIsReady()
                } catch {
                    print("Map DTO -> Activite error: \(error)")
                    self.hasLoadedActivities = true
                    self.updateIsReady()
                }
            }
    }
    
    private func applyFilters() {
        let filtered = filterRecommendations(activities: allActivities)
        self.activities = Array(filtered.prefix(self.recommendedActivitiesCount))
    }
    
    private func updateIsReady() {
        isReady = hasLoadedUser && hasLoadedActivities
    }
    
    // Re-download the profile photo (useful after registration or a change).
    func reloadAvatar() async {
        if let photoURL = user?.photoURL, photoURL.isEmpty {
            self.avatarCache = nil
            self.avatar = nil
            return
        }

        // If we already have the avatar cached and the user still has a photo URL, reuse it.
        if let cached = avatarCache, let photoURL = user?.photoURL, !photoURL.isEmpty {
            self.avatar = cached
            return
        }
        
        if let photoURL = user?.photoURL, !photoURL.isEmpty {
            await loadAvatar(from: photoURL)
            return
        }
        
        if let avatarUIImage = try? await AuthenticationManager.shared.downloadPhoto() {
            self.avatarCache = avatarUIImage
            self.avatar = avatarUIImage
        }
    }
    
    private func filterRecommendations(activities: [Activity]) -> [Activity] {
        var result = activities
        
        // Filter by involvement (participant or organizer)
        do {
            let utilisateur = try AuthenticationManager.shared.getAuthenticatedUserResult()
            let uid = utilisateur.uid.toUserID
            result = result.filter {
                $0.organizerID != uid && !$0.players.contains(uid)
            }
        } catch {
            print("Unable to filter by current user: \(error)")
        }
        
        // Filter by sports
        if let u = user, !u.favouriteSports.isEmpty {
            let favorites = Set(u.favouriteSports.map { $0.jsonDecodingName })
            result = result.filter({ favorites.contains($0.sport) })
        }
        
        // Filter by availabilities
        if let u = user, !u.availabilities.isEmpty {
            result = result.filter { a in
                let day = weekdayIndex(from: a.date.start) // 1=monday…7=sunday
                guard let slots = u.availabilities[day], !slots.isEmpty else {
                    return false // not available that day
                }

                // Activity time range in minutes
                let act = (minutesSinceMidnight(a.date.start), minutesSinceMidnight(a.date.end))

                // At least one available slot overlaps activity time range
                for s in slots {
                    if let slot = s.parseTimeSlot() {
                        if overlaps(act, (slot.start, slot.end)) { return true }
                    }
                }
                return false
            }
        }
        
        // Sort by distance
        var withDistances: [(activity: Activity, distance: Double)] = result.map { a in
            let d = distanceFromUser(for: a) ?? Double.infinity
            return (a, d)
        }

        withDistances.sort { $0.distance < $1.distance }

        return withDistances.map { $0.activity }
    }
    
    func setFavoriteActivity(activityId: String, isFavorite: Bool) async throws {
        let utilisateurData = try AuthenticationManager.shared.getAuthenticatedUserResult()
        let ref = Firestore.firestore()
            .collection("users")
            .document(utilisateurData.uid)

        if isFavorite {
            try await ref.updateData(["bookmarkedActivities": FieldValue.arrayUnion([activityId])])
        } else {
            try await ref.updateData(["bookmarkedActivities": FieldValue.arrayRemove([activityId])])
        }
    }
    
    func distanceFromUser(for activity: Activity) -> Double? {
        guard let userLoc = locationManager.location?.coordinate else { return nil }
        let infraCoords = CLLocationCoordinate2D(latitude: activity.location.latitude, longitude: activity.location.longitude)
        return distanceBetweenCoordinates(position1: userLoc, position2: infraCoords) // in meters
    }
    
    private func weekdayIndex(from date: Date) -> Int {
        // Swift: .weekday (1=sunday … 7=saturday). Remap to 1=monday … 7=sunday.
        let w = Calendar.current.component(.weekday, from: date) // 1..7
        return (w == 1) ? 7 : (w - 1) // 1..7 with 1=monday
    }

    private func minutesSinceMidnight(_ date: Date) -> Int {
        let comps = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (comps.hour ?? 0) * 60 + (comps.minute ?? 0)
    }

    private func overlaps(_ a: (Int, Int), _ b: (Int, Int)) -> Bool {
        // [a0,a1) overlap [b0,b1) — allow b1==1440 at end of day
        return max(a.0, b.0) < min(a.1, b.1)
    }
    
    private func loadAvatar(from urlString: String) async {
        guard let url = URL(string: urlString) else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            guard let avatarUIImage = UIImage(data: data) else { return }
            self.avatarCache = avatarUIImage
            self.avatar = avatarUIImage
        } catch {
            print("Erreur téléchargement avatar: \(error)")
        }
    }
    
    private static func dayStringToInt(_ jour: String) -> Int {
        switch jour.lowercased() {
            case "monday", "mon": return 1
            case "tuesday", "tue": return 2
            case "wednesday", "wed": return 3
            case "thursday", "thu": return 4
            case "friday", "fri": return 5
            case "saturday", "sat": return 6
            case "sunday", "sun": return 7
            default: return 0
        }
    }
}

extension UserSession {
    private func mapToUser(_ data: [String: Any], auth: AuthDataResultModel) -> (User, String) {
        let firstname = data["firstName"] as? String ?? ""
        let lastname = data["lastName"] as? String ?? ""
        
        let email = auth.email ?? ""
        let photoProfile = data["photoUrl"] as? String ?? ""
        
        // load other textual user info
        let city: String? = {
            guard let raw = data["city"] as? String else { return nil }
            return raw
        }()
        let bio: String? = {
            guard let raw = data["bio"] as? String else { return nil }
            return raw
        }()

        // load user availabilities
        let availabilitiesData = data["availabilities"] as? [String: [String]] ?? [:]
        let availabilitiesParsed = Dictionary(uniqueKeysWithValues: availabilitiesData.map { key, value in
            let intKey = Self.dayStringToInt(key)
            return (intKey, value)
        })

        // load user favourite sports
        let favouriteSports = (data["favouriteSports"] as? [String] ?? []).compactMap { Sport(rawValue: $0) }
        
        // load user bookmarked activities
        let bookmarkedActivities = data["bookmarkedActivities"] as? [String] ?? []
        let bookmarkedActivitiesIds = bookmarkedActivities.compactMap { id in
            ActivityID(value: id)
        }
        
        // load user most recent teammates (uid -> games played together)
        let mostRecentTeammates = data["recentTeammates"] as? [String: Int] ?? [:]
        
        // load user statistics
        let statisticsArray = data["statistics"] as? [[String: Any]] ?? []
        let statistics = statisticsArray.compactMap { UserStatistics(from: $0) }
        
        if !statistics.isEmpty {
            self.bestStats = UserBestStats()
            self.populateUserBestStatistics(statistics)
        }
        
        // load last played sport by user
        let lastSportPlayed: Sport? = {
            guard let raw = data["lastSportPlayed"] as? String else {
                return nil
            }
            return Sport(rawValue: raw)
        }()
        
        // load auth flags
        let isOnboardingCompleted = data["isOnboardingCompleted"] as? Bool ?? true
        let hasSignedUpWithEmail = data["hasSignedUpWithEmail"] as? Bool ?? false
        
        let userObj = User(
            firstname: firstname,
            lastname: lastname,
            email: email,
            photoURL: photoProfile,
            city: city,
            bio: bio,
            availabilities: availabilitiesParsed,
            favouriteSports: favouriteSports,
            bookmarkedActivities: bookmarkedActivitiesIds,
            recentTeammates: mostRecentTeammates,
            statistics: statistics,
            lastSportPlayed: lastSportPlayed,
            isOnboardingCompleted: isOnboardingCompleted,
            hasSignedUpWithEmail: hasSignedUpWithEmail
        )

        return (userObj, photoProfile)
    }
    
    private func populateUserBestStatistics(_ statistics: [UserStatistics]) {
        guard let bestStats = self.bestStats else { return }
        
        do {
            let levelsRules = try JSONCustomEncoder.loadLevelsRules()
            
            guard let best = statistics.max(by: { $0.totalScore < $1.totalScore }) else {
                return
            }
            
            bestStats.points = Double(best.totalScore)
            bestStats.sport = best.sport
            
            guard
                let category = levelsRules.categories.first(
                    where: { $0.sport == best.sport.id }
                )
            else {
                return
            }
            
            let points = best.totalScore
            let level = category.rules
                .sorted { $0.minPoints < $1.minPoints }
                .last { points >= $0.minPoints }?
                .level ?? 1
            
            guard
                let index = category.rules.firstIndex(where: { $0.level == level }),
                index + 1 < category.rules.count
            else {
                return
            }
            
            let nextRule = category.rules[index + 1]
            bestStats.levelThreshold = Double(nextRule.minPoints)
            
            bestStats.level = level
            
        } catch {
            print("Could not load the associated JSON for sport levels rules.")
            return
        }
    }
}

// MARK: Functions for everything related to Activity Interests
extension UserSession {
    func joinActivityInterest(for interestId: String?) async throws {
        guard let interestId else { return }
        
        let uid = try AuthenticationManager.shared
              .getAuthenticatedUserResult()
              .uid
            
        try await Firestore.firestore()
            .collection("activity_interests")
            .document(interestId)
            .updateData([
                "participants": FieldValue.arrayUnion([uid])
            ])
    }
    
    private func listenForActivityInterests() {
        do {
            let authenticatedUser = try AuthenticationManager.shared.getAuthenticatedUserResult()
            let uid = authenticatedUser.uid
            
            activityInterestsListener?.remove()
            
            activityInterestsListener = Firestore.firestore()
                .collection("activity_interests")
                .addSnapshotListener { [weak self] snapshot, error in
                    guard let self = self else { return }
                    
                    if let error {
                        print("Activity interests listener error: \(error)")
                        return
                    }
                    
                    let dtos: [ActivityInterestDTO] = snapshot?.documents.compactMap { document in
                        do {
                            return try document.data(as: ActivityInterestDTO.self)
                        } catch {
                            print("Unable to decode \(document.documentID): \(error)")
                            return nil
                        }
                    } ?? []
                    
                    // prepare user data, cleaned as ParticipantInfo
                    Task { [weak self] in
                        guard let self else { return }
                        
                        var interests: [ActivityInterest] = []
                        
                        for dto in dtos {
                            var participantsInfo: [ParticipantInfo] = []
                            
                            for participantId in dto.participants {
                                if let participantInfo = await userService.fetchUserAsParticipant(for: participantId) {
                                    participantsInfo.append(participantInfo)
                                }
                            }
                            
                            interests.append(
                                ActivityInterest(
                                    id: dto.id,
                                    sportOfInterest: dto.sportOfInterest,
                                    participants: participantsInfo,
                                    creator: dto.creator,
                                    area: dto.area
                                )
                            )
                        }
                        
                        activityInterests = interests.filter { !$0.participants.map(\.id).contains(uid) }
                        print("Interests: \(activityInterests)")
                        joinedActivityInterests = interests.filter { $0.participants.map(\.id).contains(uid) }
                    }
                }
        } catch {
            print("Unable to start activity interests listener: \(error)")
            activityInterests = []
        }
    }
}
