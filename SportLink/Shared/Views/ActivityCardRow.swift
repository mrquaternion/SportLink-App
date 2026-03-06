//
//  ActiviteRangeeVue.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-02.
//

import SwiftUI
import MapKit

struct ActivityCardRow: View {
    @Environment(\.hideJoinButton) private var cacherBoutonJoin
    @Environment(\.extendedDate) private var dateEtendue
    @Environment(\.activitySource) private var source
    
    // MARK: Variables et propriétés calculées
    @EnvironmentObject var vm: DiscoverListVM
    @EnvironmentObject var activitesVM: ActivityDetailsVM
    @EnvironmentObject var appVM: AppVM
 
    @StateObject private var serviceActivites = ActivityService()
    @State private var isFavorites = false
    @State private var infrastructureAssets = [InfrastructureImageAsset]()
    
    let activite: Activity

    private var nomDuParc: String {
        let (_, parcOpt) = activitesVM.infrastructureAndPark(for: activite.infrastructureID)
        guard let parc = parcOpt else { return "" }
        
        return parc.name ?? ""
    }
    
    private var statutAffiche: ActivityState {
        if activite.status == .cancelled { return .cancelled }
        let remaining = activite.numberOfPlayers - activite.players.count
        return remaining <= 0 ? .full : .open
    }

    private var nbPlacesRestantes: String {
        let remaining = max(activite.numberOfPlayers - activite.players.count, 0)
        return remaining == 0 ? "No spot left"
                              : "\(remaining) \(remaining == 1 ? "spot" : "spots") left"
    }

    private var estNonRejoignable: Bool {
        activite.status == .full ||
                  activite.numberOfPlayers - activite.players.count <= 0
    }
    
    private var composantesDate: String {
        let (date, tempsDebut, tempsFin) = activite.date.displayFormat
        let temps = "\(tempsDebut) - \(tempsFin)"
        return dateEtendue ? "\(date), " + temps : temps
    }

    private var currentInfrastructureAsset: InfrastructureImageAsset {
        infrastructureAssets.first ?? .placeholder(sport: Sport.fromJSONName(activite.sport))
    }
    
    var body: some View {
        VStack {
            VStack {
                ZStack {
                    Group {
                        switch currentInfrastructureAsset {
                        case .remote(_, let image):
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                        case .placeholder:
                            Image(uiImage: currentInfrastructureAsset.image)
                                .resizable()
                                .scaledToFill()
                                .blur(radius: 3)
                        }
                    }
                }
                .frame(height: 150)
                .clipShape(UnevenRoundedRectangle(cornerRadii: .init(topLeading: 20, topTrailing: 20), style: .continuous))
                .overlay(alignment: .topTrailing) {
                    Label(String(format: NSLocalizedString("distance_away_format", comment: ""), activitesVM.distanceFromUser(for: activite)), systemImage: "mappin.and.ellipse")
                        .font(.caption)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(.defaultColourPrimary.opacity(0.9))
                        )
                        .padding([.trailing, .top], 10)
                }
                .overlay(alignment: .bottomTrailing) {
                    // MARK: Bouton favoris
                    if !cacherBoutonJoin {
                        Image(systemName: isFavorites ? "bookmark.fill" : "bookmark")
                            .font(.system(size: 19))
                            .foregroundStyle(isFavorites ? .defaultColourPrimary : .white)
                            .padding(8)
                            .background(.ultraThinMaterial)
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.3), radius: 3, x: 0, y: 2)
                            .padding([.bottom, .trailing], 8)
                            .onAppear { isFavorites = activitesVM.isFavorite(activite) }
                            .onChange(of: activitesVM.isFavorite(activite)) { _, nvValeur in
                                if nvValeur == false {
                                    isFavorites = false
                                }
                            }
                            .onTapGesture {
                                bookmarkToggle()
                            }
                    }
                }
               
                /// Rest of card content
                VStack(alignment: .trailing, spacing: 6) {
                    HStack(spacing: 6) {
                        Circle()
                            .frame(width: 7, height: 7)
                        Text("\(nbPlacesRestantes)")
                            .font(.system(size: 16))
                            .fontWeight(.light)
                    }
                    .foregroundStyle(Color(uiColor: statutAffiche.color))

                    HStack(alignment: .top) {
                        /// Sport icon
                        Image(systemName: Sport.fromJSONName(activite.sport).icon)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 28)
                            .padding(.trailing, 4)
                            .padding(.top, 10)
                        
                        HStack(alignment: .center) {
                            VStack(alignment: .leading) {
                                Text(activite.title)
                                    .font(.title3)
                                    .fontWeight(.semibold)
                                
                                VStack(alignment: .leading, spacing: 12) {
                                    Text(nomDuParc)
                                        .lineLimit(1)
                                        .font(.callout)
                                        .fontWeight(.light)
                                        .foregroundStyle(.secondary)
                                    
                                    Text(composantesDate)
                                        .fontWeight(.medium)
                                }
                            }
                            
                            Spacer()
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.top, 4)
            }
            .padding(.bottom, 10)
            
            VStack(spacing: 0) {
                Divider()
                
                HStack(spacing: 0) {
                    NavigationLink(value: ActivityNavigation(activity: activite, role: source)) {
                        Text("see_more".localizedFirstCapitalized)
                            .frame(maxWidth: .infinity)
                            .foregroundColor(.primary)
                    }
                   
                    if !cacherBoutonJoin && !estNonRejoignable {
                        Divider()
                            .frame(width: 1, height: 50)
                        
                        Button {
                            Task {
                                do {
                                    let utilisateur = try AuthenticationManager.shared.getAuthenticatedUserResult()
                                    guard let aid = activite.id else {
                                        print("Missing activity id; cannot join.")
                                        return
                                    }

                                    try await serviceActivites.updateParticipants(
                                        for: aid,
                                        with: utilisateur.uid,
                                        remove: true
                                    )
                                    
                                    if let binding = vm.bindingActivite(id: aid) {
                                        var updatedActivity = binding.wrappedValue
                                        let joinedUser = utilisateur.uid.toUserID
                                        if !updatedActivity.players.contains(joinedUser) {
                                            updatedActivity.players.append(joinedUser)
                                        }
                                        binding.wrappedValue = updatedActivity
                                    }
                                    
                                    await activitesVM.updateStatusAndSpots(activityId: aid)
                                    
                                    Task {
                                        if isFavorites {
                                            isFavorites = false
                                            await activitesVM.toggleFavorite(for: activite, newState: isFavorites)
                                        }
                                    }
                                } catch {
                                    print("Erreur lors de la mise à jour \(error)")
                                }
                            }
                        } label: {
                            Text("join".localizedFirstCapitalized)
                                .frame(maxWidth: .infinity)
                                .foregroundColor(.defaultColourPrimary)
                                .fontWeight(.semibold)
                        }
                    }
                }
                .frame(height: 50)
            }
            
        }
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(.customBackgroundComponent)
                .shadow(color: Color.black.opacity(0.15), radius: 2, x: 0, y: 2)
        )
        .contentShape(Rectangle())
        .task {
            self.infrastructureAssets = await activitesVM.loadInfrastructureImages(for: activite.infrastructureID)
        }
    }
    
    private func bookmarkToggle() {
        Task {
            isFavorites.toggle()
            await activitesVM.toggleFavorite(for: activite, newState: isFavorites)
        }
    }
}

struct ActivityCardRow_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            previewCard()
                .preferredColorScheme(.light)
            
            previewCard()
                .preferredColorScheme(.dark)
        }
    }
    
    private static func previewCard() -> some View {
        ActivityCardRow(activite: Activity.mockSamples[0])
            .withPreviewDependencies([.activityDetailsVM])
            .environment(\.activitySource, .hosting)
            .environmentObject(AppVM())
            .environmentObject(
                DiscoverListVM(
                    serviceEmplacements: PreviewDependencies.locationService,
                    serviceActivites: PreviewDependencies.activityService
                )
            )
    }
}
