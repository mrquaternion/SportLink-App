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
        VStack {
            TimeBar(selectedStartDate: $viewModel.selectedStartDate, selectedEndDate: $viewModel.selectedEndDate)
            searchAndFilterControls(onSearchThisArea: onSearchThisArea)
            Spacer()
            mapActionButtons
        }
        .padding(.horizontal)
    }
    
    private func searchAndFilterControls(onSearchThisArea: @escaping () -> Void) -> some View {
        ZStack {
            SearchThisAreaButton(
                isLoading: $viewModel.isLoadingParks,
                height: switchButtonHeight,
                action: onSearchThisArea
            )
            .offset(y: toggleSportFilterButton ? 60 : 0)

            SportFilterButton(
                isPressed: $toggleSportFilterButton,
                selectedSports: $viewModel.selectedSports,
                height: switchButtonHeight
            )
            .padding(.leading, -16)
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }

    private var mapActionButtons: some View {
        HStack {
            Spacer()
            VStack {
                ChangeMapStyleButton(isPressed: $toggleMapStyleSheet, height: switchButtonHeight)
                LocateMeButton(viewport: $viewModel.viewport, height: switchButtonHeight)
            }
        }
        .padding(.bottom, bottomMargin - 4)
    }
}

