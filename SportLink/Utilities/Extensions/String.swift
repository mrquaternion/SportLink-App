//
//  String.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-25.
//

import Foundation

extension String {
    var localizedFirstCapitalized: String {
        return NSLocalizedString(self, comment: "").localizedFirstCapitalizedProtocol
    }
}

extension StringProtocol {
    var localizedFirstCapitalizedProtocol: String {
        prefix(1).capitalized(with: .current) + dropFirst()
    }
}

extension String {
    func parseTimeSlot() -> (start: Int, end: Int)? {
        let trimme = self.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if trimme == "AM" { return (0, 12*60) }           // 00:00-12:00
        if trimme == "PM" { return (12*60, 24*60 - 1) }   // 12:00-23:59

        // Format "HH:mm-HH:mm"
        let parties = trimme.split(separator: "-").map { String($0) }
        guard parties.count == 2,
              let d = parseHHmm(parties[0]),
              let f = parseHHmm(parties[1])
        else { return nil }
        return (d, f)
    }

    private func parseHHmm(_ s: String) -> Int? {
        let comps = s.split(separator: ":")
        guard comps.count == 2,
              let h = Int(comps[0]), let m = Int(comps[1]),
              (0...23).contains(h), (0...59).contains(m)
        else { return nil }
        return h*60 + m
    }
}
