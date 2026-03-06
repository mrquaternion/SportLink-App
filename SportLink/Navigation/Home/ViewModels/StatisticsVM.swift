//
//  StatisticsVM.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-04.
//

import Foundation

@MainActor
class StatisticsVM: ObservableObject {
    @Published var allStatistics: [UserStatistics] = []
    @Published var currentLevelAndNextLevelMinPoints: Dictionary<String, (Int, Int)> = Dictionary()
    
    init(statistics: [UserStatistics]) {
        self.prepareAllUserStatistics(statistics)
    }
    
    private func prepareAllUserStatistics(_ stats: [UserStatistics]) {
        do {
            let levelsRules = try JSONCustomEncoder.loadLevelsRules()

            // keep the raw stats
            self.allStatistics = stats

            // build next level min points per sport present in stats
            var next: [String: (Int, Int)] = [:]
            for stat in stats {
                // find the rules category for this sport
                guard let category = levelsRules.categories.first(where: { $0.sport == stat.sport.id }) else { continue }

                // compute current level using helper
                let currentLevel = (try? level(stat, rules: levelsRules)) ?? 1

                // sort rules by minPoints to ensure correct order
                let sortedRules = category.rules.sorted { $0.minPoints < $1.minPoints }

                // find index of current level within this category
                if let idx = sortedRules.firstIndex(where: { $0.level == currentLevel }), idx + 1 < sortedRules.count {
                    let nextRule = sortedRules[idx + 1]
                    next[category.sport] = (currentLevel, nextRule.minPoints)
                }
            }

            self.currentLevelAndNextLevelMinPoints = next
        } catch {
            print("Houston, we have a problem!", error)
        }
    }
    
    private func level(_ stat: UserStatistics, rules: LevelsRules) throws -> Int? {
        guard let category = rules.categories.first(
            where: { $0.sport == stat.sport.id }
        ) else {
            return nil
        }
    
        return category.rules
            .sorted { $0.minPoints < $1.minPoints }
            .last { stat.totalScore >= $0.minPoints }?
            .level ?? 1
    }
}

