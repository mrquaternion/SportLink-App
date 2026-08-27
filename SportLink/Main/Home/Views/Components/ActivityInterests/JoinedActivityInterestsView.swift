//
//  JoinedActivityInterestsView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-08-15.
//

import SwiftUI

struct JoinedActivityInterestsView: View {
    @Environment(\.dismiss) var dismiss
    
    var activityInterests: [ActivityInterest]
    
    var body: some View {
        Group {
            if !activityInterests.isEmpty {
                ScrollView {
                    LazyVStack(spacing: 20) {
                        ForEach(Array(activityInterests).enumerated(), id: \.offset) { idx, interest in
                            ActivityInterestCard(interest: interest)
                        }
                    }
                    .padding(20)
                }
            } else {
                emptyView
            }
        }
        .safeAreaBar(edge: .top) { customTopBar }
        .background(.customBackgroundSecond)
        .scrollIndicators(.hidden)
    }
    
    @ViewBuilder
    private var customTopBar: some View {
        ZStack {
            Text("your_interests".localizedFirstCapitalized)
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
         
                    Text("joined_interests_empty_desc".localizedFirstCapitalized)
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
    JoinedActivityInterestsView(activityInterests: .mock)
}
