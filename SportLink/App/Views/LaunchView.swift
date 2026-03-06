//
//  EcranDemarrage.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-09.
//

import SwiftUI


enum AuthenticationState {
    case loading
    case unauthenticated
    case authenticated
    case onboardingPending
}

struct LaunchView: View {
    @EnvironmentObject var locationsService: LocationService
    @EnvironmentObject var activityService: ActivityService
    
    @State private var authState: AuthenticationState = .loading
    @State private var path: [AuthRoute] = []
    @State private var showOnboarding = false
    
    @StateObject var signinVM = SigninVM()
    @StateObject var signupVM = SignupVM()
    
    @AppStorage("hasSeenWelcoming") private var hasSeenWelcoming: Bool = false

    var body: some View {
        Group {
            switch authState {
            case .loading:
                SplashScreen()
            case .unauthenticated:
                if hasSeenWelcoming {
                    WelcomingView(
                        path: $path,
                        showOnboarding: $showOnboarding,
                        hasSeenWelcoming: $hasSeenWelcoming
                    ) { nouvelEtat in
                        authState = nouvelEtat
                    }
                    .environmentObject(signinVM)
                    .environmentObject(signupVM)
                } else {
                    WelcomingView(
                        path: $path,
                        showOnboarding: $showOnboarding,
                        hasSeenWelcoming: $hasSeenWelcoming
                    ) { nouvelEtat in
                        authState = nouvelEtat
                    }
                    .environmentObject(signinVM)
                    .environmentObject(signupVM)
                }
            case .authenticated:
                MainView(
                    locationService: locationsService,
                    activityService: activityService,
                    onLogout: {
                        signinVM.resetFields()
                        signupVM.resetAll()
                        authState = .unauthenticated
                    }
                )
            case .onboardingPending:
                SigninView(
                    path: $path,
                    showOnboarding: $showOnboarding
                ) { nouvelEtat in
                    authState = nouvelEtat
                }
                .environmentObject(signinVM)
                .environmentObject(signupVM)
            }
        }
        .onAppear {
            checkAuthenticationOnLaunch()
        }
        .fullScreenCover(isPresented: $showOnboarding) {
            IdentificationView(vm: signupVM, onCancel: {
                showOnboarding = false
                signupVM.resetAll()
                authState = .unauthenticated
            }, onComplete: {
                showOnboarding = false
                signupVM.resetAll()
                authState = .authenticated
            })
        }
        .onChange(of: authState) { _, newState in
            switch newState {
            case .unauthenticated:
                showOnboarding = false
                path = hasSeenWelcoming ? [.signin] : []
            case .onboardingPending:
                showOnboarding = true
                path = [.signup]
            case .authenticated:
                showOnboarding = false
                path = []
            case .loading:
                break
            }
        }
    }
    
    private func checkAuthenticationOnLaunch() {
        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000) // 2 secs
            
            let nouvelEtat = await AuthenticationManager.shared.checkAuthenticationState()
            
            await MainActor.run {
                authState = nouvelEtat
            }
        }
    }
}

#Preview {
    LaunchView()
}
