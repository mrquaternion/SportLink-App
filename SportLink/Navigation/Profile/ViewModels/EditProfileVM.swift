//
//  ProfileVM.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-17.
//

import Foundation
import SwiftUI
import Combine

@MainActor
class EditProfileVM: ObservableObject {
    private let userSession: UserSession
    private var originalSnapshot: Snapshot?
    private var cancellables = Set<AnyCancellable>()
    
    struct Snapshot {
        let firstname: String
        let lastname: String
        let profilePicture: UIImage?
        let city: String?
        let bio: String?
        let availabilities: [DayOfWeek: [TimeSlot]]
        let favouriteSports: [String]
    }
    
    @Published var tempUserFirstname: String = ""
    @Published var tempUserLastname: String = ""
    @Published var tempUserProfilePicture: UIImage? = nil
    @Published var tempUserCity: String? = nil
    @Published var tempUserBio: String? = nil
    @Published var tempUserAvailabilities: [DayOfWeek: [TimeSlot]] = Dictionary(uniqueKeysWithValues: DayOfWeek.allCases.map { ($0, []) })
    @Published var tempUserFavouriteSports: [String] = []
    
    init(userSession: UserSession) {
        self.userSession = userSession
    }
    
    func startEdition() {
        originalSnapshot = Snapshot(
            firstname: userSession.user?.firstname ?? "Unknown",
            lastname: userSession.user?.lastname ?? "User",
            profilePicture: userSession.avatar,
            city: userSession.user?.city,
            bio: userSession.user?.bio,
            availabilities: Dictionary(uniqueKeysWithValues: DayOfWeek.allCases.map { ($0, []) })
                .merging(getAvailabilitiesInTSFormat(userSession.user?.availabilities ?? [:])) { _, new in new },
            favouriteSports: (userSession.user?.favouriteSports ?? []).map { $0.id }
        )
        
        resetEdition()
    }
    
    func resetEdition() {
        guard let originalSnapshot else { return }
        
        tempUserFirstname = originalSnapshot.firstname
        tempUserLastname = originalSnapshot.lastname
        tempUserProfilePicture = originalSnapshot.profilePicture
        tempUserCity = originalSnapshot.city
        tempUserBio = originalSnapshot.bio
        tempUserFavouriteSports = originalSnapshot.favouriteSports
        tempUserAvailabilities = originalSnapshot.availabilities
    }
    
    func toggleSelection(_ isSelected: Bool, for sport: Sport) {
        if isSelected {
            tempUserFavouriteSports.removeAll { $0 == sport.id }
        } else {
            tempUserFavouriteSports.append(sport.id)
        }
    }
    
    func getAvailabilitiesInTSFormat(_ availabilities: [Int: [String]]) -> [DayOfWeek: [TimeSlot]] {
        let daysOfWeek = Dictionary(
            uniqueKeysWithValues: DayOfWeek.allCases.map { ($0.weekIndex, $0) }
        )
        
        func dateFromMinutes(_ minutes: Int) -> Date {
            let calendar = Calendar.current
            let today = calendar.startOfDay(for: Date())
            return calendar.date(byAdding: .minute, value: minutes, to: today)!
        }
        
        let parsedAvailabilities: [DayOfWeek: [TimeSlot]] = Dictionary(
            uniqueKeysWithValues:
                availabilities
                    .filter { !$0.value.isEmpty }
                    .map { (idx, ranges) -> (DayOfWeek, [TimeSlot]) in
                        let dayOfWeek = daysOfWeek[idx] ?? .monday

                        let rangesFormatted: [TimeSlot] = ranges.compactMap { range in
                            guard let (s, e) = range.parseTimeSlot() else { return nil }
                            return TimeSlot(
                                start: dateFromMinutes(s),
                                end: dateFromMinutes(e)
                            )
                        }

                        return (dayOfWeek, rangesFormatted)
                    }
        )

        return parsedAvailabilities
    }
    
    func saveEdition() async -> Result<Void, Error> {
        let filteredAvailabilities = tempUserAvailabilities.filter { !$0.value.isEmpty }
        
        do {
            try verifyEmptyContent(filteredAvailabilities)
        } catch {
            return .failure(error)
        }
        
        // map the format [DayOfWeek: [TimeSlot]] to [Int: [String]] for availabilities
        let mappedAvailabilities = Dictionary(
            uniqueKeysWithValues:
                filteredAvailabilities.filter { !$0.value.isEmpty }.map { day, slots in
                    (day.rawValue,slots.map { ($0.start, $0.end) })
                }
        )
        
        do {
            try await AuthenticationManager.shared.updateProfile(
                for: userSession.user,
                firstname: tempUserFirstname,
                lastname: tempUserLastname,
                profilePicture: tempUserProfilePicture,
                city: tempUserCity,
                bio: tempUserBio,
                favouriteSports: tempUserFavouriteSports,
                availabilities: timeWindowstoString(for: mappedAvailabilities)
            )
            return .success(())
        } catch {
            return .failure(error)
        }
    }
    
    private func verifyEmptyContent(_ filteredAvailabilities: [DayOfWeek: [TimeSlot]]) throws {
        if tempUserFirstname.isEmpty {
            throw ProfileValidationError.emptyFirstName
        }
        if tempUserLastname.isEmpty {
            throw ProfileValidationError.emptyLastName
        }
        if tempUserFavouriteSports.isEmpty {
            throw ProfileValidationError.emptyFavouriteSports
        }
        if filteredAvailabilities.isEmpty {
            throw ProfileValidationError.emptyAvailabilities
        }
    }
}

enum ProfileValidationError: Error {
    case emptyFirstName
    case emptyLastName
    case emptyFavouriteSports
    case emptyAvailabilities
    
    var message: String {
        switch self {
        case .emptyFirstName:
            return "please enter a first name"
        case .emptyLastName:
            return "please enter a last name"
        case .emptyFavouriteSports:
            return "please select at least one favourite sport"
        case .emptyAvailabilities:
            return "please select at least one availability time window"
        }
    }
}

extension String {
    var nilIfEmpty: String? {
        trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : self
    }
}
