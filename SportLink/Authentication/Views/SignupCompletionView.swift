//
//  SignUpCompletionView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-26.
//

import SwiftUI

struct SignupCompletionView: View {
    @ObservedObject var vm: SignupVM
    @Binding var steps: [SignUpStep]
    let onComplete: () -> Void
    
    var name: String {
        vm.firstname.isEmpty ? "Unknown" : vm.firstname
    }
    
    var body: some View {
        VStack {
            Text("registration_complete".localizedFirstCapitalized)
                .font(.system(size: 32).bold())
                .padding(.top, 36)
                .padding(.bottom, 6)
            
            (
                Text("welcome_to".localizedFirstCapitalized)
                +
                Text(" SportLink, \(name)!")
            )
            .font(.title3)
            .foregroundStyle(.secondary)
            
            Spacer()
            
            Image("soccer-illustration")
                .resizable()
                .scaledToFit()
                .overlay {
                    Image("soccer-illustration-mask")
                        .resizable()
                        .scaledToFit()
                        .opacity(0.5)
                        .blendMode(.darken)
                }
                .padding(30)
            
            Spacer()
            
            RoundedFilledButton(fill: .defaultColourPrimary) {
                // Save final data, then complete the flow
                Task {
                    await vm.saveProfile()
                    onComplete()
                }
            } label: {
                Text("get_started".localizedFirstCapitalized)
            }
            .padding(.horizontal)
        }
        .navigationBarBackButtonHidden(true)
        .background(.customBackground)
    }
}

struct SignupCompletionView_Previes: PreviewProvider {
    static var previews: some View {
        Group {
            SignupCompletionView(vm: SignupVM(), steps: .constant([.completion]), onComplete: {})
                .preferredColorScheme(.light)
            
            SignupCompletionView(vm: SignupVM(), steps: .constant([.completion]), onComplete: {})
                .preferredColorScheme(.dark)
        }
    }
}
