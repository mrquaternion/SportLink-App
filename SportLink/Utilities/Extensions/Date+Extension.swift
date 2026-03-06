//
//  Date+Extension.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-19.
//

import Foundation
import UIKit

extension DateComponents {
    static func time(hour: Int, minute: Int) -> DateComponents {
        var c = DateComponents()
        c.hour = hour
        c.minute = minute
        return c
    }
}

func timeWindowstoString(for availabilities: [String: [(Date, Date)]]) -> [String: [String]] {
    let dateFormatter = DateFormatter()
    dateFormatter.dateFormat = "HH:mm"
    
    return availabilities.mapValues { plages in
        plages.map { plage in
            "\(dateFormatter.string(from: plage.0))-\(dateFormatter.string(from: plage.1))"
        }
    }
}

func textWidth(_ text: String, font: UIFont) -> CGFloat {
    let attributes = [NSAttributedString.Key.font: font]
    let size = (text as NSString).size(withAttributes: attributes)
    return ceil(size.width)
}

