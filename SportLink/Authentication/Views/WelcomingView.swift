//
//  SigninView2.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-07.
//

import SwiftUI
import FirebaseAuth

struct WelcomingView: View {
    @EnvironmentObject var signinVM: SigninVM
    @EnvironmentObject var signupVM: SignupVM
    
    @Binding var path: [AuthRoute]
    @Binding var showOnboarding: Bool
    @Binding var hasSeenWelcoming: Bool
    
    let onStateChange: (AuthenticationState) -> Void

    var body: some View {
        NavigationStack(path: $path) {
            VStack(alignment: .leading) {
                /// Background
                Image("tennis-illustration")
                    .resizable()
                    .scaledToFit()
                    .overlay {
                        Image("tennis-illustration-mask")
                            .resizable()
                            .scaledToFit()
                            .opacity(0.8)
                            .blendMode(.darken)
                    }
                    .offset(x: 40, y: 30)
                
                VStack(alignment: .leading, spacing: 0) {
                    /// Title
                    HStack(spacing: 0) {
                        Text("welcome_to".localizedFirstCapitalized)
                        Text("sportlink".localizedFirstCapitalized).foregroundStyle(.defaultColourPrimary)
                    }
                    .font(.title.weight(.bold))
                        
                    /// Subtitle
                    Text("discover_new_sports_together".localizedFirstCapitalized)
                        .foregroundColor(.secondary)
                        .padding(.top, 4)
                }
                .padding([.top, .leading], 48)
                
                Spacer()
                
                /// Sign in page
                HStack {
                    Spacer()
                    
                    
                    HStack(spacing: 12) {
                        Text("continue".localizedFirstCapitalized)
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .kerning(1)
                        
                        Image(systemName: "arrow.right")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 40, height: 40)
                            .background(
                                Circle()
                                    .fill(.defaultColourPrimary)
                                    .shadow(color: Color.black.opacity(0.15), radius: 4)
                            )
                    }
                    .onTapGesture { path.append(.signin) }
                    .padding(.trailing, 24)
                }
            }
            .ignoresSafeArea(edges: .top)
            .background(.customBackground)
            .navigationDestination(for: AuthRoute.self) { route in
                switch route {
                case .signin:
                    SigninView(path: $path, showOnboarding: $showOnboarding, onStateChange: onStateChange)
                        .environmentObject(signinVM)
                        .environmentObject(signupVM)
                case .signup:
                    SignupView(signupVM: signupVM, path: $path, onStateChange: onStateChange, onInscriptionComplete: {
                        showOnboarding = true
                        path.removeLast()
                    })
                    .onAppear {
                        hasSeenWelcoming = true
                    }
                }
            }
        }
    }
}

struct Welcoming_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            WelcomingView(
                path: .constant([]),
                showOnboarding: .constant(false),
                hasSeenWelcoming: .constant(false),
                onStateChange: { etat in print("État changé vers: \(etat)") }
            )
            .environmentObject(SigninVM())
            .environmentObject(SignupVM())
            .preferredColorScheme(.light)
            
            WelcomingView(
                path: .constant([]),
                showOnboarding: .constant(false),
                hasSeenWelcoming: .constant(false),
                onStateChange: { etat in print("État changé vers: \(etat)") }
            )
            .environmentObject(SigninVM())
            .environmentObject(SignupVM())
            .preferredColorScheme(.dark)
        }
    }
}
