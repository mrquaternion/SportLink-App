//
//  Array.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-22.
//

import Foundation

extension Array {
    subscript(safe index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
