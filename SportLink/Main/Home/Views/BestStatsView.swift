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
    
    private var isThereBestStatistics: Bool {
        session.bestStats != nil
    }
    
    var body: some View {
        VStack(spacing: isThereBestStatistics ? 12 : .zero) {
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
                            epaisseurBarreGrise: 5,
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
                    VStack(spacing: 4) {
                        Text("\("level".localizedFirstCapitalized) \(bestStats.level): \(bestStats.sport.displayName.localizedCapitalized)")
                            .font(.title3.weight(.bold))
                        
                        Text("\("this_is_your_most".localizedFirstCapitalized) \("click_on_the_image".localizedFirstCapitalized)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 200)
                    }
                } else {
                    VStack(spacing: 4) {
                        Text("no_stats_yet".localizedFirstCapitalized)
                            .font(.title3.weight(.bold))
                        Text("join_a_game_to_start".localizedFirstCapitalized)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 200)
                    }
                }
            }
        }
    }
}

#Preview {
    BestStatsView()
        .background(.customBackgroundSecond)
        //.withPreviewDependencies([.userSession])
        .environmentObject(UserSession())
}
