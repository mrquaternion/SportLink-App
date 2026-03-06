//
//  CreerActiviteVueModele.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-06.
//

import Foundation
import SwiftUI
import MapKit

@MainActor
class CreateActivityVM: ObservableObject {
    private static let defaultMinGap: TimeInterval = 15 * 60
    private static let openingHour = 6
    private static let closingHour = 22

    private let activityService: ActivityService
    private let gestionnaireLocalisation: LocalizationManager = LocalizationManager.shared
    
    @Published var previewImage: UIImage?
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
    @Published var selectedInfrastructure: Infrastructure? = nil
    @Published var minDate: Date
    @Published var maxDate: Date
    
    // MARK: - Erreurs de création (inline)
    @Published var titleError: String? = nil
    @Published var participantsError: String? = nil
    @Published var infrastructureError: String? = nil
   
    private let locParDefaut = CLLocationCoordinate2D(latitude: 45.4215, longitude: -75.6972) // Ottawa fallback
    
    init(activityService: ActivityService) {
        let maintenant = Date.now
        let calendrier = Calendar.current
        let valeurDeBase = Self.initialStartDate(from: maintenant, calendar: calendrier)
        let borneMax = Self.closingTime(on: valeurDeBase, calendar: calendrier)
        let finParDefaut = min(
            calendrier.date(byAdding: .hour, value: 1, to: valeurDeBase)!,
            borneMax
        )

        self.selectedDate = valeurDeBase
        self.tempSelectedDate = valeurDeBase
        self.minDate = maintenant
        self.startTime = valeurDeBase
        self.tempStartTime = valeurDeBase
        self.endTime = finParDefaut
        self.tempEndTime = finParDefaut
        self.maxDate = calendrier.date(byAdding: .weekOfYear, value: 4, to: valeurDeBase)!
        
        self.activityService = activityService
    }

    func enforceTimeWindow(minGap: TimeInterval = 15 * 60) {
        let calendrier = Calendar.current
        let dateSelectionnee = selectedDate
        let borneMin = Self.openingTime(on: dateSelectionnee, calendar: calendrier)
        let borneMax = Self.closingTime(on: dateSelectionnee, calendar: calendrier)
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
    
    func resetErrors() {
        titleError = nil
        participantsError = nil
        infrastructureError = nil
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

    @MainActor
    func generatePreview() async {
        let options = MKMapSnapshotter.Options()
        
        /* Il y a quatre possibilités :
                1. un centre qui contient la localisation utilisateur et l'infra choisie
                2. un centre qui est seulement la localisation utilisateur
                3. un centre qui est seulement l'infra choisie
                4. un centre par défaut
         */
        
        let utilisateurCoord = await resolveUserCoordinate()
        let infraCoord = selectedInfrastructure?.coordinates
        let defautCoord = locParDefaut
        
        let coords: [CLLocationCoordinate2D] = [
            utilisateurCoord,
            infraCoord
        ].compactMap { $0 }
        
        if let region = computedBoundingRegion(coords, facteur: 3.0) {
            options.region = region
        } else {
            let centre = utilisateurCoord ?? infraCoord ?? defautCoord
            options.region = MKCoordinateRegion(
                center: centre,
                span: MKCoordinateSpan(latitudeDelta: 0.0125, longitudeDelta: 0.0125)
            )
        }
        
        options.size = CGSize(width: 300, height: 150)
        options.scale = UIScreen.main.scale
        options.preferredConfiguration = MKStandardMapConfiguration(emphasisStyle: .muted)
        options.pointOfInterestFilter = .excludingAll
        
        MKMapSnapshotter(options: options).start { capture, erreur in
            guard let capture = capture, erreur == nil else { return }
            let image = capture.image
            
            UIGraphicsBeginImageContextWithOptions(image.size, true, image.scale)
            
            image.draw(at: .zero)
            
            if let infrastructure = self.selectedInfrastructure { // MERCI CHAT 😍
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
                
                // Draw a default SF Symbol inside the marker to avoid dependency on Sport.icone
                let configurationIcone = UIImage.SymbolConfiguration(pointSize: 14, weight: .medium)
                let icone = UIImage(systemName: infrastructure.sports.first!.icon, withConfiguration: configurationIcone)?.withTintColor(.white, renderingMode: .alwaysOriginal)
                if let icone = icone {
                    let positionIcone = CGPoint(
                        x: centreMarqueur.x - icone.size.width / 2,
                        y: centreMarqueur.y - icone.size.height / 2
                    )
                    icone.draw(at: positionIcone)
                }
            }
            
            if let utilisateur = self.gestionnaireLocalisation.location { // MERCI CHAT😍
                let pointUtilisateur = capture.point(for: utilisateur.coordinate)
                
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
            
            Task {
                self.previewImage = imageFinale
            }
        }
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
        do {
            let utilisateur = try AuthenticationManager.shared.getAuthenticatedUserResult()
            let nvActivite = Activity(
                title: title,
                organizerId: utilisateur.uid.toUserID, // remplace par le bon ID utilisateur
                infrastructureId: infra.id, // unwrappable a cause de la logiuque dans la vue
                sport: selectedSport,
                date: interval,
                numberOfPlayers: participantsCount, // unwrappable a cause de la logique dans la vue
                players: [],
                description: description,
                status: .open,
                areInvitationsOpen: allowInvitations // unwrappable a cause de la logiuque dans la vue
            )
            
            return activityService.saveActivityAsync(activity: nvActivite)
        } catch {
            print("Erreur lors de l'enregistrement de l'activité : \(error)")
            return nil
        }
    }
    
    func activitiesAlreadyExist() async -> Bool {
        guard let infraId = selectedInfrastructure?.id else { return false }
        let activitesConverties = await activityService.fetchActivitiesByInfrastructure(infraId: infraId)
        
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
    
    func distanceFromUser(for infra: Infrastructure?) -> String {
        guard
            let userLoc = gestionnaireLocalisation.location?.coordinate,
            let infraCoords = infra?.coordinates
        else { return "" }
        
        let dist = distanceBetweenCoordinates(
            position1: userLoc,
            position2: infraCoords
        )
        return formatDistance(dist)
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
