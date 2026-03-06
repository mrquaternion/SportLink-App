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
    private let locationService: LocationService
    private let activityService: ActivityService
    
    private var cancellables: Set<AnyCancellable> = []
    
    @Published private(set) var favorites: Set<String> = []
    @Published var snapshotImage: UIImage?
    private var infrastructureImagesCache: [String: [InfrastructureImageAsset]] = [:]
    private var participantInfoCache: [String: ParticipantInfo] = [:]
    
    init(
        locationsService: LocationService,
        session: UserSession,
        activityService: ActivityService
    ) {
        self.locationService = locationsService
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
        guard
            let userLoc = locationManager.location?.coordinate,
            let infraCoords = locationService.infrastructure(for: activity.infrastructureID)?.coordinates
        else {
            return ""
        }
        
        let dist = distanceBetweenCoordinates(
            position1: userLoc,
            position2: infraCoords
        )
        return formatDistance(dist)
    }
    
    func infrastructureAndPark(for infraId: String) -> (Infrastructure?, Park?) {
        let parkForActivity = locationService.park(for: infraId)
        let infrastructureForActivity = locationService.infrastructure(for: infraId)
        
        return (infrastructureForActivity, parkForActivity)
    }
    
    func infrastructureCoordinates(for infraID: String) -> CLLocationCoordinate2D {
        guard let infrastructure = locationService.infrastructure(for: infraID) else { return CLLocationCoordinate2D() }
        
        return CLLocationCoordinate2D(
            latitude: infrastructure.coordinates.latitude,
            longitude: infrastructure.coordinates.longitude
        )
    }
    
    func infrastructureRegion(for infraID: String) async -> MKCoordinateRegion {
        guard
            let infrastructure = locationService.infrastructure(for: infraID),
            let userLocation = await resolveUserCoordinate()
        else {
            return MKCoordinateRegion()
        }
        
        let coords: [CLLocationCoordinate2D] = [
            userLocation,
            infrastructure.coordinates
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
    
    func loadInfrastructureImages(for infraID: String) async -> [InfrastructureImageAsset] {
        if let cached = infrastructureImagesCache[infraID] {
            return cached
        }

        let (infra, _) = infrastructureAndPark(for: infraID)
        guard let infra else { return [] }
        
        let result: [InfrastructureImageAsset]
        do {
            let idsAndImages = try await FirestoreStorageInfrastructureRepository.shared.fetchInfrastructurePhotos(for: infraID)
            
            if idsAndImages.isEmpty {
                result = [.placeholder(sport: infra.sports.first)]
            } else {
                result = idsAndImages.map {
                    .remote(id: $0.0, image: $0.1)
                }
            }
        } catch {
            result = [.placeholder(sport: infra.sports.first)]
        }

        infrastructureImagesCache[infraID] = result
        return result
    }
    
    @discardableResult
    func generatePreview(for infraId: String) async -> Bool {
        let utilisateurCoord = await resolveUserCoordinate()
        
        return await withCheckedContinuation { continuation in
            let options = MKMapSnapshotter.Options()
            
            guard let infrastructure = locationService.infrastructure(for: infraId) else {
                continuation.resume(returning: false)
                return
            }
    
            let coords: [CLLocationCoordinate2D] = [
                utilisateurCoord,
                infrastructure.coordinates
            ].compactMap { $0 }
            
            if let region = computedBoundingRegion(coords, facteur: 2.0) {
                options.region = region
            } else {
                let centre = utilisateurCoord ?? infrastructure.coordinates
                options.region = MKCoordinateRegion(
                    center: centre,
                    span: MKCoordinateSpan(latitudeDelta: 0.025, longitudeDelta: 0.025)
                )
            }
            
            options.size = CGSize(width: UIScreen.main.bounds.width - 40, height: 240) // -40 est pour retirer 20px de chaque coté une fois dans la vue
            options.scale = UIScreen.main.scale
            options.preferredConfiguration = MKStandardMapConfiguration(emphasisStyle: .muted)
            options.pointOfInterestFilter = .excludingAll
            
            MKMapSnapshotter(options: options).start(with: .main) { capture, erreur in
                guard let capture = capture, erreur == nil else { return }
                let image = capture.image
                
                UIGraphicsBeginImageContextWithOptions(image.size, true, image.scale)
                
                image.draw(at: .zero)
                
                // MARK: INFRASTRUCTURE
                let pointInfra = capture.point(for: infrastructure.coordinates)
                
                // Dimensions du marqueur
                let largeurMarqueur: CGFloat = 40
                let hauteurMarqueur: CGFloat = 27
                let rayonCercle: CGFloat = 12
                
                let context = UIGraphicsGetCurrentContext()
                context?.setShadow(offset: CGSize(width: 0, height: 2), blur: 4, color: UIColor.black.withAlphaComponent(0.3).cgColor)
                
                // Position du marqueur (centré horizontalement, pointe vers le bas)
                let positionMarqueur = CGPoint(
                    x: pointInfra.x - largeurMarqueur / 2,
                    y: pointInfra.y - hauteurMarqueur
                )
                
                // Créer le chemin du marqueur
                let cheminMarqueur = UIBezierPath()
                let centreMarqueur = CGPoint(
                    x: positionMarqueur.x + largeurMarqueur / 2,
                    y: positionMarqueur.y + rayonCercle
                )
                
                // Cercle supérieur
                cheminMarqueur.addArc(
                    withCenter: centreMarqueur,
                    radius: rayonCercle,
                    startAngle: 0,
                    endAngle: .pi * 2,
                    clockwise: true
                )
                
                // Pointe vers le bas
                cheminMarqueur.move(to: CGPoint(x: centreMarqueur.x - 3, y: centreMarqueur.y + rayonCercle))
                cheminMarqueur.addLine(to: CGPoint(x: centreMarqueur.x, y: positionMarqueur.y + hauteurMarqueur))
                cheminMarqueur.addLine(to: CGPoint(x: centreMarqueur.x + 3, y: centreMarqueur.y + rayonCercle))
                cheminMarqueur.close()
                
                // Dessiner le marqueur
                UIColor.red.setFill()
                cheminMarqueur.fill()
                
                context?.setShadow(offset: .zero, blur: 0, color: nil)
                
                // Dessiner l'icône du sport à l'intérieur
                let configurationIcone = UIImage.SymbolConfiguration(pointSize: 14, weight: .medium)
                let iconeSport = UIImage(systemName: infrastructure.sports.first!.icon, withConfiguration: configurationIcone)?.withTintColor(.white, renderingMode: .alwaysOriginal)
                
                if let iconeSport = iconeSport {
                    let positionIcone = CGPoint(
                        x: centreMarqueur.x - iconeSport.size.width / 2,
                        y: centreMarqueur.y - iconeSport.size.height / 2
                    )
                    iconeSport.draw(at: positionIcone)
                }
                
                // MARK: UTILISATEUR
                if let utilisateurCoord { // MERCI CHAT😍
                    let pointUtilisateur = capture.point(for: utilisateurCoord)
                    
                    let rayonExterne: CGFloat = 10
                    let rayonInterne: CGFloat = 7
                    
                    let centreUtilisateur = CGPoint(x: pointUtilisateur.x, y: pointUtilisateur.y)
                    
                    let context = UIGraphicsGetCurrentContext()
                    context?.setShadow(offset: CGSize(width: 0, height: 2), blur: 4, color: UIColor.black.withAlphaComponent(0.3).cgColor)
                    
                    // Cercle externe blanc
                    let cercleExterne = CGRect(
                        x: centreUtilisateur.x - rayonExterne,
                        y: centreUtilisateur.y - rayonExterne,
                        width: rayonExterne * 2,
                        height: rayonExterne * 2
                    )
                    
                    // Cercle interne rouge
                    let cercleInterne = CGRect(
                        x: centreUtilisateur.x - rayonInterne,
                        y: centreUtilisateur.y - rayonInterne,
                        width: rayonInterne * 2,
                        height: rayonInterne * 2
                    )
                    
                    // Dessiner le cercle externe blanc
                    UIColor.white.setFill()
                    UIBezierPath(ovalIn: cercleExterne).fill()
                    
                    // Dessiner le cercle interne rouge
                    UIColor.red.setFill()
                    UIBezierPath(ovalIn: cercleInterne).fill()
                    
                    context?.setShadow(offset: .zero, blur: 0, color: nil)
                }
                
                // Récupérer l'image finale
                let imageFinale = UIGraphicsGetImageFromCurrentImageContext()
                UIGraphicsEndImageContext()
                
                Task { @MainActor in
                    self.snapshotImage = imageFinale
                    continuation.resume(returning: imageFinale != nil)
                }
            }
        }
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
    
    func teammatesImagesAndNames(teammates: [String: Int]) async -> [TeammateProfileData] {
        return await userService.fetchTeammates(teammateIds: teammates)
    }
}
