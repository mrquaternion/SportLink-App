//
//  ProgressBar.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-22.
//

import SwiftUI

struct ProgressBar: View {
    // MARK: Variables et propriétés calculées
    let points: Double
    let levelProgress: Double
    let sport: ProgressBarSportSymbol
    let epaisseurBarreGrise: CGFloat
    let longueurDash: CGFloat
    let dashGap: CGFloat
    let hauteurRectangleOverlay: CGFloat
    
    private var sportSymbol: String { sport.symbol }
    
    @State private var progress: Double = 0.0
    let basePhase: CGFloat = 1
    
    var body: some View {
        ZStack {
            Circle()
                .trim(from: 0.0, to: basePhase)
                .stroke(style: .init(lineWidth: epaisseurBarreGrise, lineCap: .round, lineJoin: .round, dash: [longueurDash, dashGap]))
                .fill(Color(.systemGray4))
                .rotationEffect(.degrees(-90))
            
            Circle()
                .trim(from: 0.0, to: progress)
                .stroke(style: .init(lineWidth: epaisseurBarreGrise * 2.2, lineCap: .round, lineJoin: .round))
                .fill(.defaultColourPrimary.gradient)
                .rotationEffect(.degrees(-90))
        }
        .overlay(
            Rectangle()
                .opacity(0)
                .frame(width: 20, height: hauteurRectangleOverlay)
                .overlay(alignment: .top) {
                    ZStack {
                        Circle()
                            .fill(.primary)
                            .frame(width: 50 * hauteurRectangleOverlay / 400,
                                   height: 50 * hauteurRectangleOverlay / 400)
                        
                        Image(systemName: sportSymbol)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 30 * hauteurRectangleOverlay / 400,
                                   height: 30 * hauteurRectangleOverlay / 400)
                            .foregroundStyle(.primary)
                            .colorInvert()
                    }
                    .rotationEffect(.degrees(sport == .none ? 0 : 90))
                }
                .rotationEffect(.degrees(progress * 360))
        )
        
        .onAppear {
            withAnimation(.smooth(duration: 1.5)) {
                progress = conversionPhase(baseDuNiveau: levelProgress, valeur: points)
            }
        }
    }
    
    private func conversionPhase(baseDuNiveau: Double, valeur: Double) -> CGFloat {
        return CGFloat(valeur * basePhase) / baseDuNiveau
    }
}

// MARK: Preview
#Preview {
    ProgressBar(
        points: 70.0,
        levelProgress: 100.0,
        sport: .none,
        epaisseurBarreGrise: 10,
        longueurDash: 4,
        dashGap: 18,
        hauteurRectangleOverlay: 400
    )
}

enum ProgressBarSportSymbol {
    case none
    case soccer, basketball, baseball, rugby, football, pingpong, tennis, petanque, volleyball
    
    var symbol: String {
        switch self {
        case .none: return "figure.run"
        case .soccer: return Sport.soccer.icon
        case .basketball: return Sport.basketball.icon
        case .baseball: return Sport.baseball.icon
        case .rugby: return Sport.rugby.icon
        case .football: return Sport.football.icon
        case .pingpong: return Sport.pingpong.icon
        case .tennis: return Sport.tennis.icon
        case .petanque: return Sport.petanque.icon
        case .volleyball: return Sport.volleyball.icon
        }
    }
}

extension Sport {
    var toPBSportSymbol: ProgressBarSportSymbol {
        switch self {
        case .soccer: return .soccer
        case .basketball: return .basketball
        case .baseball: return .baseball
        case .rugby: return .rugby
        case .football: return .football
        case .pingpong: return .pingpong
        case .tennis: return .tennis
        case .petanque: return .petanque
        case .volleyball: return .volleyball
        }
    }
}
