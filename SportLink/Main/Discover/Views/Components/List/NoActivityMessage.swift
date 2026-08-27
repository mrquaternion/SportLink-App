//
//  NoActivityMessage.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-15.
//

import SwiftUI

struct NoActivityMessage: View {
    enum Style {
        case standard
        case homeCard
    }

    @EnvironmentObject var appVM: AppData
    
    var symbol: String
    let text: String
    let buttonText: String
    let subText: String
    let tabToGo: RootTab
    var creationModeToGo: CreationMode = .activity
    var style: Style = .standard
    
    @ViewBuilder
    var body: some View {
        switch style {
        case .standard:
            standardContent
        case .homeCard:
            homeCardContent
        }
    }

    private var standardContent: some View {
        ContentUnavailableView {
            Label(text.localizedFirstCapitalized, systemImage: symbol)
                .font(.headline)
        } description: {
            Text(subText.localizedFirstCapitalized)
                .padding(.top, 4)
            
            Button {
                appVM.selectedTab = tabToGo
            } label: {
                Text(buttonText.localizedFirstCapitalized)
                    .foregroundStyle(.white)
                    .font(.callout)
                    .fontWeight(.medium)
                    .frame(height: 35)
                    .frame(maxWidth: 120)
                    .background(
                        RoundedRectangle(cornerRadius: 36)
                            .fill(.defaultColourPrimary)
                    )
            }
        }
    }

    private var homeCardContent: some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(.defaultColourPrimary)
                .frame(width: 44, height: 44)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(.defaultColourPrimary.opacity(0.1))
                )

            VStack(alignment: .leading, spacing: 3) {
                Text(text.localizedFirstCapitalized)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)

                Text(subText.localizedFirstCapitalized)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                appVM.selectedTab = tabToGo
                appVM.creationMode = creationModeToGo
            } label: {
                Text(buttonText.localizedFirstCapitalized)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .frame(height: 32)
                    .background(.defaultColourPrimary, in: .capsule)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(.customBackgroundComponent)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(.primary.opacity(0.06), lineWidth: 1)
        }
        .padding(.horizontal, 20)
    }
}

#Preview {
    NoActivityMessage(
        symbol: "figure.run",
        text: "no_activity_has_been",
        buttonText: "discover",
        subText: "browse activities and save the ones you like",
        tabToGo: .discover
    )
    .environmentObject(AppData())
}
