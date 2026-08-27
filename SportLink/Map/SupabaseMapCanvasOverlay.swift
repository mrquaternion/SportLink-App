//
//  SupabaseMapCanvasOverlay.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-03-28.
//

import SwiftUI

struct SupabaseMapCanvasOverlay: View {
    @ObservedObject var viewModel: SupabaseMapVM
    
    @Binding var toggleSportFilterButton: Bool
    @Binding var toggleMapStyleSheet: Bool
    
    let bottomMargin: CGFloat
    let switchButtonHeight: CGFloat
    let onSearchThisArea: () -> Void
    
    var body: some View {
        VStack(spacing: .zero) {
            TimeBar(selectedStartDate: $viewModel.selectedStartDate, selectedEndDate: $viewModel.selectedEndDate)
            searchAndFilterControls(onSearchThisArea: onSearchThisArea)
            Spacer()
        }
        .padding(.horizontal)
    }
    
    private func searchAndFilterControls(onSearchThisArea: @escaping () -> Void) -> some View {
        ZStack(alignment: .top) {
            SearchThisAreaButton(
                isLoading: $viewModel.isLoadingParks,
                height: switchButtonHeight,
                action: onSearchThisArea
            )
            .offset(y: toggleSportFilterButton ? 60 : 0)

            VStack(alignment: .trailing, spacing: .zero) {
                SportFilterButton(isPressed: $toggleSportFilterButton, selectedSports: $viewModel.selectedSports, height: switchButtonHeight)
                // ChangeMapStyleButton(isPressed: $toggleMapStyleSheet, height: switchButtonHeight)
                LocateMeButton(viewport: $viewModel.viewport, height: switchButtonHeight)
            }
            .padding(.leading, -16)
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }
}

#Preview {
    @Previewable @State var toggleSportFilterButton = false
    @Previewable @State var toggleMapStyleSheet = false
    
    SupabaseMapCanvasOverlay(
        viewModel: SupabaseMapVM(activityService: ActivityService()),
        toggleSportFilterButton: $toggleSportFilterButton,
        toggleMapStyleSheet: $toggleMapStyleSheet,
        bottomMargin: 70,
        switchButtonHeight: 50,
        onSearchThisArea: {}
    )
}
