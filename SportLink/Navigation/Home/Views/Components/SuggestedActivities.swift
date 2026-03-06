//
//  SuggestedActivities.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-25.
//

import SwiftUI

struct SuggestedActivities: View {
    @EnvironmentObject var session: UserSession
    @EnvironmentObject var appVM: AppVM
    @EnvironmentObject var activitiesVM: ActivityDetailsVM
    @State private var showPopover = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            titre
            cardDivider
            VStack(spacing: 14) {
                if session.activities.isEmpty {
                    NoActivityMessage(
                        symbol: "binoculars.fill",
                        text: "no_recommendations_yet",
                        buttonText: "explore",
                        subText: "be_first_to_explore",
                        tabToGo: .discover
                    )
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 20)
                } else {
                    ForEach(session.activities, id: \.id) { activite in
                        ActivityRow(activite: activite)
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.customBackgroundComponent)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.12), radius: 2)
    }
    
    @ViewBuilder
    private var titre: some View {
        HStack {
            Text("recommanded_activites".localizedFirstCapitalized)
                .font(.title2.weight(.semibold))
            Spacer()
            Button {
                self.showPopover = true
            } label: {
                Image(systemName: "info.circle")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 18, height: 18)
                    .padding(.trailing, 4)
            }
            .foregroundStyle(.secondary)
            .popover(isPresented: $showPopover,
                     attachmentAnchor: .point(.bottom),
                     arrowEdge: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("how_recommendations_work".localizedFirstCapitalized)
                        .font(.callout.weight(.semibold))

                    Text(
                        "your_recommended_activities_are"
                            .localizedFirstCapitalized
                    )
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                }
                .frame(width: 300)
                .padding(16)
                .presentationCompactAdaptation(.popover)
            }

        }
    }
    
    private var cardDivider: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.08))
            .frame(height: 1)
    }
}

struct ActivityRow: View {
    @EnvironmentObject var session: UserSession // pour récupérer le binding
    @EnvironmentObject var appVM: AppVM // (si besoin dans Details)
    @EnvironmentObject var activitesVM: ActivityDetailsVM
    @EnvironmentObject var activityService: ActivityService
    
    let activite: Activity

    @State private var isFavorites = false
    @State private var estAppuyee = false
    @State private var allerAuxDetails = false // déclencheur de nav
    @State private var bloquerNav = false // pour ne pas naviguer quand on tape Favori

    private var nomDuParc: String {
        let (_, parcOpt) = activitesVM.infrastructureAndPark(for: activite.infrastructureID)
        return parcOpt?.name ?? ""
    }

    private var composantesDate: String {
        let (date, t1, t2) = activite.date.displayFormat
        return "\(date), \(t1) - \(t2)"
    }

    var body: some View {
        ZStack {
            // Rangée “tapable” enveloppée par BoutonGestureScrollView
            GestureButtonScrollView(
                actionAppui: { withAnimation { estAppuyee = true } },
                tempsAppuiLong: 0,
                actionAppuiLong: {},
                actionFin: { withAnimation { estAppuyee = false } },
                actionRelachement: {
                    // On ne navigue pas si l'utilisateur a tapé le bouton Favori
                    if bloquerNav {
                        bloquerNav = false
                        return
                    }
                    allerAuxDetails = true
                }
            ) {
                HStack(spacing: 12) {
                    Image(systemName: Sport.fromJSONName(activite.sport).icon)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 28)

                    VStack(spacing: 4) {
                        HStack {
                            VStack(alignment: .leading, spacing: 0) {
                                Text(activite.sport.capitalized)
                                    .font(.system(size: 18)).fontWeight(.bold)
                                Text(nomDuParc)
                                    .lineLimit(1).truncationMode(.tail)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            
                            Spacer()

                            // Bouton Favori séparé, n’ouvre pas la nav
                            Image(systemName: "bookmark")
                                .symbolVariant(isFavorites ? .fill : .none)
                                .font(.system(size: 17))
                                .foregroundStyle(isFavorites ? .red : .primary)
                                .padding(8)
                                .background(.ultraThickMaterial)
                                .clipShape(Circle())
                                .contentShape(Circle())
                                .onAppear { isFavorites = activitesVM.isFavorite(activite) }
                                .onChange(of: activitesVM.isFavorite(activite)) { _, nvValeur in
                                    if nvValeur == false {
                                        isFavorites = false
                                    }
                                }
                                .onTapGesture {
                                    bloquerNav = true    // empêche la nav sur ce tap
                                    Task {
                                        isFavorites.toggle()
                                        await activitesVM.toggleFavorite(for: activite, newState: isFavorites)
                                    }
                                }
                        }

                        HStack(alignment: .top) {
                            Text(activitesVM.distanceFromUser(for: activite))
                                .font(.caption2)
                            Spacer()
                            Text(composantesDate)
                                .font(.system(size: 11)).fontWeight(.semibold)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 13)
                        .fill(estAppuyee ? Color(.systemGray6) : .customBackgroundComponent)
                        .stroke(.secondary, lineWidth: 1)
                )
                .contentShape(Rectangle())
            }
        }
        .navigationDestination(isPresented: $allerAuxDetails) {
            if let id = activite.id,
               let binding = session.bindingActivity(id: id) {
                
                ActivityDetails(activity: binding)
                    .environmentObject(activitesVM)
                    .environmentObject(activityService)
                    .environmentObject(appVM)
                    .hideEditableButton()
            } else {
                EmptyView()
            }
        }
    }
}

#Preview {
    SuggestedActivities()
        .withPreviewDependencies([.activityService, .userSession, .activityDetailsVM])
        .environmentObject(NotificationService())
        .environmentObject(AppVM())
}
