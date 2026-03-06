//
//  BookingsSegmentedViewRepresentable.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-26.
//

import SwiftUI

struct BookingsSegmentedViewRepresentable: UIViewControllerRepresentable {
    @Binding var selectedTab: BookingsTab
    
    func makeUIViewController(context: Context) -> BookingsSegmentedViewController {
        let controller = BookingsSegmentedViewController(initialIndex: index(for: selectedTab))
        controller.onIndexChanged = { index in
            let tab = tab(for: index)
            if tab != selectedTab {
                selectedTab = tab
            }
        }
        return controller
    }

    func updateUIViewController(_ uiViewController: BookingsSegmentedViewController, context: Context) {
        let desiredIndex = index(for: selectedTab)
        if uiViewController.selectedIndex != desiredIndex {
            uiViewController.setSelectedIndex(desiredIndex)
        }
    }
    
    private func index(for tab: BookingsTab) -> Int {
        BookingsTab.allCases.firstIndex(of: tab) ?? 0
    }
    
    private func tab(for index: Int) -> BookingsTab {
        let tabs = BookingsTab.allCases
        guard index >= 0 && index < tabs.count else { return .hosting }
        return tabs[index]
    }
}
