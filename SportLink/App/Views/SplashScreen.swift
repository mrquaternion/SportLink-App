//
//  SplashScreen.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-27.
//

import SwiftUI

struct SplashScreen: View {
    var body: some View {
        ZStack {
            Color.defaultColourPrimary.ignoresSafeArea(.all)
            
            VStack(spacing: 12) {
                Image("sportlink-app-logo")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 120)
                    .padding(.bottom, 5)
                
                Image("sportlink")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 250)
            }
        }
    }
}

#Preview {
    SplashScreen()
}
