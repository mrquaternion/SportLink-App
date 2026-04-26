//
//  NoActivityMessage.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-15.
//

import SwiftUI

struct NoActivityMessage: View {
    @EnvironmentObject var appVM: AppData
    
    var symbol: String
    let text: String
    let buttonText: String
    let subText: String
    let tabToGo: RootTab
    
    var body: some View {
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
