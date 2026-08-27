//
//  ActivitiesVM.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-17.
//

import Foundation
import MapKit
import SwiftUI
import Combine

@MainActor
class ActivityDetailsVM: ObservableObject {
    private let locationManager = LocalizationManager.shared
    private let userService = UserService.shared
    
    private let session: UserSession
    private let activityService: ActivityService
    
    private var cancellables: Set<AnyCancellable> = []
    
    @Published private(set) var favorites: Set<String> = []
    @Published var snapshotImage: UIImage?
    private var infrastructureImagesCache: [String: [InfrastructureImageAsset]] = [:]
    private var participantInfoCache: [String: ParticipantInfo] = [:]
    
    init(
        session: UserSession,
        activityService: ActivityService
    ) {
        self.session = session
        self.activityService = activityService
        self.favorites = Set(session.user?.bookmarkedActivities.map(\.value) ?? [])
        
        session.$user
            .map { Set($0?.bookmarkedActivities.map(\.value) ?? []) }
            .removeDuplicates()
            .sink { [weak self] ids in
                self?.favorites = ids
            }
            .store(in: &cancellables)
    }
    
    func fetchUserInfo(for id: String, forceRefresh: Bool = false) async -> ParticipantInfo? {
        if !forceRefresh, let cached = participantInfoCache[id] {
            return cached
        }

        let fetched = await userService.fetchUserAsParticipant(for: id)
        if let fetched {
            participantInfoCache[id] = fetched
        }
        return fetched
    }
    
    func updateStatusAndSpots(activityId: String) async {
        await activityService.updateStatusAndSpots(activityId: activityId)
    }
    
    func deleteActivity(_ activity: Activity) async {
        await activityService.deleteActivity(activity)
    }
    
    func removePlayerFromActivity(activityId: String?, playerId: String) async -> Result<Void, Error> {
        guard let activityId else { return .failure(URLError(.cannotDecodeRawData)) }
        
        do {
            // critical operation
            try await activityService.updateParticipants(for: activityId, with: playerId, remove: true)
        } catch {
            return .failure(error)
        }
        
        // Non-critical operation
        Task {
            try? await NotificationRepository.shared.sendParticipantRemovalFromActivity(to: playerId, activityId: activityId)
        }
        
        return .success(())
    }

    func isFavorite(_ a: Activity) -> Bool {
        guard let aid = a.id else { return false }
        return favorites.contains(aid) // favorites is a @Published Set<String> in the VM
    }

    func toggleFavorite(for activity: Activity, newState: Bool) async {
        guard let aid = activity.id else { return }
    
        do {
            try await session.setFavoriteActivity(activityId: aid, isFavorite: newState)
            let uid = session.user?.id ?? (try? AuthenticationManager.shared.getAuthenticatedUserResult().uid)
            if let uid {
                do {
                    try await activityService.updateBookmarkedBy(
                        activityId: aid,
                        userId: uid,
                        isBookmarked: newState
                    )
                } catch {
                    print("Error updating bookmarkedBy: \(error)")
                }
            }
            
            if newState {
                favorites.insert(aid)
                if var user = session.user {
                    user.bookmarkedActivities.append(ActivityID(value: aid))
                    session.user = user
                }
            } else {
                favorites.remove(aid)
                if var user = session.user {
                    user.bookmarkedActivities.removeAll { $0.value == aid }
                    session.user = user
                }
            }
        } catch {
            print("Erreur lors de la récupération des données utilisateur : \(error)")
        }
    }
    
    func distanceFromUser(for activity: Activity) -> String {
        guard let userLoc = locationManager.location?.coordinate else { return "" }
        
        let infraCoords = CLLocationCoordinate2D(latitude: activity.location.latitude, longitude: activity.location.longitude)
        let dist = distanceBetweenCoordinates(
            position1: userLoc,
            position2: infraCoords
        )
        return formatDistance(dist)
    }
    
    func infrastructureRegion(for infraLocation: CLLocationCoordinate2D) async -> MKCoordinateRegion {
        guard let userLocation = await resolveUserCoordinate() else { return MKCoordinateRegion() }
        
        let coords: [CLLocationCoordinate2D] = [
            userLocation,
            infraLocation
        ].compactMap { $0 }
        
        
        if let region = computedBoundingRegion(coords, facteur: 2.0) {
            return region
        } else {
            return MKCoordinateRegion(
                center: userLocation,
                span: MKCoordinateSpan(latitudeDelta: 0.025, longitudeDelta: 0.025)
            )
        }
    }
    
    func loadInfrastructureImages(for activity: Activity) async -> [InfrastructureImageAsset] {
        let infraID = activity.location.infrastructureId
        let sport = Sport.fromJSONName(activity.sport)
        if let cached = infrastructureImagesCache[infraID] {
            return cached
        }
        
        let result: [InfrastructureImageAsset]
        do {
            let idsAndImages = try await FirestoreStorageInfrastructureRepository.shared.fetchInfrastructurePhotos(for: infraID)
            
            if idsAndImages.isEmpty {
                result = [.placeholder(sport: sport)]
            } else {
                result = idsAndImages.map {
                    .remote(id: $0.0, image: $0.1)
                }
            }
        } catch {
            result = [.placeholder(sport: sport)]
        }

        infrastructureImagesCache[infraID] = result
        return result
    }
    
    func generatePreview(coordinates: CLLocationCoordinate2D) async {
        let uiImage = await MapSnapshotGenerator.generateSnapshot(infrastructurePoint: coordinates)
        self.snapshotImage = uiImage
    }
    
    private func resolveUserCoordinate() async -> CLLocationCoordinate2D? {
        do {
            let loc = try await locationManager.currentLocation
            return loc.coordinate
        } catch {
            return locationManager.location?.coordinate
        }
    }
    
    func participantImagesAndNames(participantIds: [UserID], forceRefresh: Bool = false) async -> [ParticipantInfo] {
        if forceRefresh == false {
            let allCached = participantIds.allSatisfy { participantInfoCache[$0.value] != nil }
            if allCached {
                return participantIds.compactMap { participantInfoCache[$0.value] }
            }
        }

        let missingIds: [UserID]
        if forceRefresh {
            missingIds = participantIds
        } else {
            missingIds = participantIds.filter { participantInfoCache[$0.value] == nil }
        }

        if !missingIds.isEmpty {
            let fetched = await userService.fetchParticipants(participantIds: missingIds)
            for participant in fetched {
                participantInfoCache[participant.id] = participant
            }
        }

        return participantIds.compactMap { participantInfoCache[$0.value] }
    }
    
    func teammatesImagesAndNames(teammates: [String: Int]) async -> [ShortUserProfileDescription] {
        return await userService.fetchTeammates(teammateIds: teammates)
    }
}
