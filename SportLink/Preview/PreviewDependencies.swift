//
//  PreviewDependencies.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-21.
//

import SwiftUI

enum PreviewDependencies {
    @MainActor static let locationService = {
        let service = LocationService()
        service.loadData()
        return service
    }()
    @MainActor static let activityService = ActivityService()
    @MainActor static let userSession = {
        let service = UserSession(locationsService: locationService)
        service.user = User.mockSamples[0]
        service.activities = Activity.mockSamples
        return service
    }()
    @MainActor static let activityDetailsVM = ActivityDetailsVM(
        locationsService: locationService,
        session: userSession,
        activityService: activityService
    )
}

struct PreviewInjectionOptions: OptionSet {
    let rawValue: Int
    static let locationService = PreviewInjectionOptions(rawValue: 1 << 0)
    static let activityService = PreviewInjectionOptions(rawValue: 1 << 1)
    static let userSession = PreviewInjectionOptions(rawValue: 1 << 2)
    static let activityDetailsVM = PreviewInjectionOptions(rawValue: 1 << 3)
    
    static let full: PreviewInjectionOptions = [.locationService, .activityService, .userSession, .activityDetailsVM]
}

extension View {
    @ViewBuilder
    func applyIf<T: View>(_ condition: Bool, transform: (Self) -> T) -> some View {
        if condition {
            transform(self)
        } else {
            self
        }
    }
    
    @MainActor
    func withPreviewDependencies(_ options: PreviewInjectionOptions = .full) -> some View {
        self
            .applyIf(options.contains(.locationService)) { $0.environmentObject(PreviewDependencies.locationService) }
            .applyIf(options.contains(.activityService)) { $0.environmentObject(PreviewDependencies.activityService) }
            .applyIf(options.contains(.userSession)) { $0.environmentObject(PreviewDependencies.userSession) }
            .applyIf(options.contains(.activityDetailsVM)) { $0.environmentObject(PreviewDependencies.activityDetailsVM) }
    }
}

extension User {
    static var mockSamples: [User] {
        (1...16).map { index in
            User(
                id: UUID().uuidString,
                firstname: "User\(index)",
                lastname: "Preview",
                email: "preview\(index)@sportlink.app",
                photoURL: "",
                city: nil,
                bio: nil,
                availabilities: [
                    1: ["13:00-15:00", "18:00-20:00"],
                    2: ["6:00-22:00"]
                ],
                favouriteSports: [.soccer, .basketball],
                bookmarkedActivities: [],
                recentTeammates: [:],
                statistics: UserStatistics.mockeSamples,
                isOnboardingCompleted: index % 2 == 0,
                hasSignedUpWithEmail: true
            )
        }
    }
}

extension UserStatistics {
    static var mockeSamples: [UserStatistics] {
        return [
            UserStatistics(
                sport: .soccer,
                totalScore: 100,
                totalGames: 4,
                won: 2,
                lost: 1,
                trend: ["LOST", "WIN", "WIN", "DRAW"]
            ),
            UserStatistics(
                sport: .basketball,
                totalScore: 100,
                totalGames: 4,
                won: 2,
                lost: 2,
                trend: ["LOST", "WIN", "LOST", "WIN"]
            )
        ]
    }
}

extension Activity {
    static var mockSamples: [Activity] {
        var activities = [
            Activity(
                title: "Soccer for amateurs",
                organizerId: UserID(value: "demo"),
                infrastructureId: "081-0090",
                sport: .soccer,
                date: DateInterval(start: .now, duration: 3600),
                numberOfPlayers: 4,
                players: User.mockSamples.map { UserID(value: $0.id!) },
                description: "Rejoignez-nous pour un match de soccer amical dans une ambiance conviviale et sportive. Parfait pour tous les niveaux, venez jouer et vous amuser en équipe sur le terrain.",
                status: .open,
                areInvitationsOpen: true
            ),
            Activity(
                title: "Petanque",
                organizerId: UserID(value: "demo"),
                infrastructureId: "081-0090",
                sport: .petanque,
                date: DateInterval(start: .now, duration: 3600),
                numberOfPlayers: 4,
                players: [],
                description: "Venez ma bande de sudiste.",
                status: .open,
                areInvitationsOpen: true
            )
        ]
        activities[0].id = UUID().uuidString
        activities[1].id = UUID().uuidString
        return activities
    }
}
