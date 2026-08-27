//
//  PastBookingsView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-08-22.
//

import SwiftUI

struct PastBookingsView: View {
    @Environment(\.dismiss) private var dismiss
    
    @EnvironmentObject var viewModel: PastBookingsVM
    
    var body: some View {
        Group {
            if !viewModel.activities.isEmpty {
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(Array(viewModel.activities).enumerated(), id: \.offset) { idx, activity in
                            PastActivityCard(activity: activity)
                                .padding(16)
                                .background(
                                    UnevenRoundedRectangle(
                                        topLeadingRadius: idx == 0 ? 18 : 0,
                                        bottomLeadingRadius: idx == viewModel.activities.count - 1 ? 18 : 0,
                                        bottomTrailingRadius: idx == viewModel.activities.count - 1 ? 18 : 0,
                                        topTrailingRadius: idx == 0 ? 18 : 0,
                                        style: .continuous
                                    )
                                    .fill(.customBackgroundComponent)
                                )
                        }
                    }
                    .padding(20)
                }
            } else {
                emptyView
            }
        }
        .scrollIndicators(.hidden)
        .navigationBarBackButtonHidden()
        .safeAreaBar(edge: .top) { customTopBar }
        .background(.customBackgroundSecond)
        .task { viewModel.startListening() }
        .refreshable { await viewModel.refresh() }
        .onDisappear { viewModel.stopListening() }
    }
    
    @ViewBuilder
    private var customTopBar: some View {
        ZStack {
            Text("bookings_history".localizedFirstCapitalized)
                .font(.headline)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: 200)
            
            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .regular))
                        .foregroundColor(.primary)
                        .frame(width: 44, height: 44)
                        .glassEffect(.clear.interactive(), in: .circle)
                }
                
                Spacer()
            }
        }
        .foregroundStyle(.primary)
        .frame(height: 44)
        .padding(.horizontal)
    }
    
    @ViewBuilder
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
         
                    Text("bookings_history_empty_desc".localizedFirstCapitalized)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            
            Spacer()
        }
        .frame(maxHeight: .infinity)
    }
}

#Preview {
    PastBookingsView()
        .environmentObject(PastBookingsVM(activityService: PreviewDependencies.activityService))
}
