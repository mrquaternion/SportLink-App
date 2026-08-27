//
//  PreviewDependencies.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-21.
//

import SwiftUI

enum PreviewDependencies {
    @MainActor static let activityService = ActivityService()
    @MainActor static let userSession = {
        let service = UserSession()
        service.user = User.mockSamples[0]
        let teammateID = UUID().uuidString
        service.user?.recentTeammates = [teammateID: 1]
        service.teammatesInfo = [
            .init(
                id: teammateID,
                firstName: "Diego",
                lastName: "Maradonna",
                image: nil,
                city: nil,
                bio: nil,
                favouriteSports: [.soccer],
                playedTogetherCount: 1,
                lastSportPlayed: .soccer,
                trend: ["won"]
            )
        ]
        service.activities = Activity.mockSamples
        return service
    }()
    @MainActor static let activityDetailsVM = ActivityDetailsVM(
        session: userSession,
        activityService: activityService
    )
}

struct PreviewInjectionOptions: OptionSet {
    let rawValue: Int
    static let activityService = PreviewInjectionOptions(rawValue: 1 << 0)
    static let userSession = PreviewInjectionOptions(rawValue: 1 << 1)
    static let activityDetailsVM = PreviewInjectionOptions(rawValue: 1 << 2)
    
    static let full: PreviewInjectionOptions = [.activityService, .userSession, .activityDetailsVM]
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
                photoURL: "https://picsum.photos/160",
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
                location: LocationSnapshot.mockSample,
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
                location: LocationSnapshot.mockSample,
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

extension LocationSnapshot {
    static var mockSample: LocationSnapshot {
        LocationSnapshot(
            infrastructureId: "1",
            parkId: "1",
            parkName: "Central Park",
            latitude: 45,
            longitude: -75,
            sport: "soccer"
        )
    }
}
