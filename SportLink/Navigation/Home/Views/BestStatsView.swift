//
//  BestStatsView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-03-08.
//

import SwiftUI

struct BestStatsView: View {
    @EnvironmentObject var session: UserSession
    
    private var firstName: String {
        return session.user?.firstname ?? "John"
    }
    
    private var lastName: String {
        return session.user?.lastname ?? "Doe"
    }
    
    var body: some View {
        VStack {
            ZStack {
                NavigationLink {
                    StatisticsView(userSession: session)
                        .environmentObject(session)
                } label: {
                    ProfilePictureDisplay(image: session.avatar, size: 150, overlayContent: {
                        Text(profilePictureInitials(firstname: firstName, lastname: lastName))
                            .font(.system(size: 64))
                            .foregroundColor(.secondary)
                    })
                }
                .buttonStyle(.plain)
                
                let height: CGFloat = 200
                Group {
                    if let bestStats = session.bestStats {
                        ProgressBar(
                            points: bestStats.points,
                            levelProgress: bestStats.levelThreshold,
                            sport: bestStats.sport.toPBSportSymbol,
                            epaisseurBarreGrise: 6,
                            longueurDash: 2,
                            dashGap: 11,
                            hauteurRectangleOverlay: height + 32
                        )
                        
                    } else {
                        ProgressBar(
                            points: 0,
                            levelProgress: 100,
                            sport: .none,
                            epaisseurBarreGrise: 6,
                            longueurDash: 2,
                            dashGap: 11,
                            hauteurRectangleOverlay: height + 32
                        )
                    }
                }
                .frame(height: height)
            }
            .padding(.bottom)
            
            Group {
                if let bestStats = session.bestStats {
                    VStack(spacing: 6) {
                        (
                            Text("level".localizedFirstCapitalized)
                            +
                            Text(" \(bestStats.level): \(bestStats.sport.displayName.localizedCapitalized)")
                        )
                        .font(.title2.weight(.bold))
                        
                        (
                            Text("this_is_your_most".localizedFirstCapitalized) +
                            Text("click_on_the_image".localizedFirstCapitalized)
                        )
                        .font(.system(size: 15, weight: .light))
                        .multilineTextAlignment(.center)
                    }
                } else {
                    VStack(spacing: 6) {
                        Text("no_stats_yet".localizedFirstCapitalized)
                            .font(.title2.weight(.bold))
                        Text("join_a_game_to_start".localizedFirstCapitalized)
                            .font(.system(size: 15, weight: .light))
                            .multilineTextAlignment(.center)
                    }
                }
            }
            .frame(width: UIScreen.main.bounds.width * 0.7)
        }
    }
}

#Preview {
    BestStatsView()
        .background(.customBackgroundSecond)
        //.withPreviewDependencies([.userSession])
        .environmentObject(UserSession())
}
