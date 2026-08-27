//
//  ActivitiesInterests.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-08-15.
//

import SwiftUI

struct ActivityInterestsView: View {
    
    @State private var showPopover = false
    
    var activityInterests: [ActivityInterest]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 10) {
                title
                cardDivider
            }
            .padding(.horizontal, 20)
            
            VStack(spacing: 14) {
                if activityInterests.isEmpty {
                    NoActivityMessage(
                        symbol: "paperplane.fill",
                        text: "no_activity_interests_nearby",
                        buttonText: "share_your_interest",
                        subText: "be_first_to_share_activity_interest",
                        tabToGo: .create,
                        creationModeToGo: .interest,
                        style: .homeCard
                    )
                } else {
                    ScrollView(.horizontal) {
                        LazyHStack(spacing: 20) {
                            ForEach(Array(activityInterests).enumerated(), id: \.offset) { idx, interest in
                                ActivityInterestCard(interest: interest)
                                    .frame(width: UIScreen.main.bounds.width * 0.9)
                                    .padding(.leading, idx == 0 ? 20 : 0)
                            }
                        }
                        .padding(.bottom, 4)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .scrollBounceBehavior(.basedOnSize)
                    .scrollIndicators(.hidden)
                }
            }
        }
    }
    
    @ViewBuilder
    private var title: some View {
        HStack {
            Text("activity_interests".localizedFirstCapitalized)
                .font(.title2.weight(.semibold))
            
            Spacer()
            
            Button {
                self.showPopover = true
            } label: {
                Image(systemName: "info.circle")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 18, height: 18)
                    .padding(.trailing, 4)
            }
            .foregroundStyle(.secondary)
            .popover(isPresented: $showPopover,
                     attachmentAnchor: .point(.bottom),
                     arrowEdge: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("how_interests_work".localizedFirstCapitalized)
                        .font(.callout.weight(.semibold))

                    Text("activity_interests_are".localizedFirstCapitalized)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .frame(width: 300)
                .padding(16)
                .presentationCompactAdaptation(.popover)
            }
        }
    }
    
    private var cardDivider: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.08))
            .frame(height: 1)
    }
}

#Preview {
    ActivityInterestsView(activityInterests: .mock)
}
