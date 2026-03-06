//
//  StatisticsView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-23.
//

import SwiftUI

struct StatisticsView: View {
    @Environment(\.dismiss) var dismiss
    
    @StateObject var vm: StatisticsVM
    
    let topPaddingFromHeader: CGFloat = 36
    
    init(userSession: UserSession) {
        let stats = userSession.user?.statistics ?? []
        _vm = StateObject(wrappedValue: StatisticsVM(statistics: stats))
    }
    
    var body: some View {
        ZStack {
            VStack {
                customTopBar
                Spacer()
            }
            .zIndex(1)
            
            Group {
                if !vm.allStatistics.isEmpty {
                    ScrollView {
                        VStack(spacing: 24) {
                            progressMessage
                            statistics
                        }
                        .padding(.horizontal)
                    }
                } else {
                    VStack(spacing: 24) {
                        progressMessage
                        emptyView
                    }
                    .padding(.horizontal)
                }
            }
        }
        .navigationBarBackButtonHidden()
        .background(.customBackgroundSecond)
    }
    
    @ViewBuilder
    private var customTopBar: some View {
        HStack(alignment: .center) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.primary)
            }
            .frame(width: 20, height: 20)
            .frame(maxWidth: .infinity, alignment: .leading)
            
            /// Page title
            Text("my_progress".localizedFirstCapitalized)
                .font(.headline)
                .foregroundColor(.primary)
            
            HStack {}
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .foregroundStyle(.primary)
        .frame(height: 40)
        .padding(.horizontal)
        .background(
            Color.customBackgroundComponent
                .ignoresSafeArea()
                .shadow(color: .black.opacity(0.15), radius: 5)
        )
    }
    
    private var progressMessage: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("your_progress_for_each".localizedFirstCapitalized)
                .font(.subheadline)
            
            Text("points_are_calculated_using".localizedFirstCapitalized)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, topPaddingFromHeader + 24)
    }
    
    private var statistics: some View {
        VStack(alignment: .leading, spacing: 24) {
            ForEach(vm.allStatistics, id: \.sport) { statistic in
                VStack {
                    HStack {
                        VStack(alignment: .leading) {
                            Text("\(statistic.sport.displayName) \(statistic.sport.emoji)".localizedFirstCapitalized)
                                .font(.title2)
                                .fontWeight(.bold)
                            
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 24) {
                                    Text(String(format: NSLocalizedString("games_played_format", comment: ""), statistic.totalGames))
                                    Text(String(format: NSLocalizedString("won_count_format", comment: ""), statistic.won))
                                    Text(String(format: NSLocalizedString("lost_count_format", comment: ""), statistic.lost))
                                }
                                
                                trendSection(statistic.trend)
                            }
                            .font(.footnote)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        
                        /// Progress view
                        Gauge(value: nextLevelMinPoints(statistic)) {
                            Text(currentLevel(statistic))
                        }
                        .tint(Color.defaultColourPrimary.gradient)
                        .frame(width: 70)
                        .gaugeStyle(.accessoryCircularCapacity)
                    }
                    Divider()
                }
            }
        }
    }
    
    private var emptyView: some View {
        VStack {
            Spacer()
            
            VStack {
                Image("lost-illustration")
                    .resizable()
                    .scaledToFit()
                    .overlay {
                        Image("lost-illustration-mask")
                            .resizable()
                            .scaledToFit()
                            .opacity(0.5)
                            .blendMode(.darken)
                    }
                    .padding(30)
                
                VStack(spacing: 4) {
                    Text("oops_looks_like_there".localizedFirstCapitalized)
                        .font(.headline)
         
                    Text("play_your_first_game".localizedFirstCapitalized)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            
            Spacer()
        }
        .frame(maxHeight: .infinity)
    }
    
    @ViewBuilder
    private func trendSection(_ trend: [String]) -> some View {
        HStack(spacing: 4) {
            Text("trend".localizedFirstCapitalized)
            ForEach(Array(trend.enumerated()), id: \.offset) { _, result in
                let icon = trendIcon(for: result)
                Group {
                    Image(systemName: icon.name)
                }
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(icon.color)
            }
        }
    }

    private func trendIcon(for result: String) -> (name: String, color: Color) {
        switch result {
        case "WIN":
            return ("arrowshape.up.fill", .green)
        case "LOST":
            return ("arrowshape.down.fill", .red)
        case "DRAW":
            return ("minus", .gray)
        default:
            return ("questionmark", .secondary)
        }
    }
    
    private func nextLevelMinPoints(_ stat: UserStatistics) -> Double {
        guard let levels = vm.currentLevelAndNextLevelMinPoints[stat.sport.id] else {
            return 0
        }
        let minPoints = Double(levels.1)
        guard minPoints > 0 else { return 0 }
        return Double(stat.totalScore) / minPoints
    }
    
    private func currentLevel(_ stat: UserStatistics) -> String {
        guard let levels = vm.currentLevelAndNextLevelMinPoints[stat.sport.id] else {
            return "1"
        }
        let currentLevel = String(levels.0)
        return currentLevel
    }
}

#Preview("With") {
    StatisticsView(userSession: PreviewDependencies.userSession)
}

#Preview("Without") {
    StatisticsView(userSession: UserSession(locationsService: PreviewDependencies.locationService))
}
