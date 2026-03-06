//
//  MarqueurVueModele.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-24.
//

import Foundation
import SwiftUI

func imageForSports(_ sports: [Sport]) -> UIImage? {
    if sports.count == 1 {
        return UIImage(systemName: sports[0].icon)
    } else {
        let images = sports.compactMap { UIImage(systemName: $0.icon) }

        let size = CGSize(width: 55, height: 55)
        UIGraphicsBeginImageContextWithOptions(size, false, 0.0)

        for (index, image) in images.enumerated() {
            let offset = CGFloat(index * 24)
            image.draw(in: CGRect(x: offset, y: offset, width: 34, height: 34))
        }

        let combined = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return combined
    }
}
