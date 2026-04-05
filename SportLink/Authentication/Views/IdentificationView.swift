//
//  IdentificationView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-09.
//

import SwiftUI

enum Walkthrough: Hashable {
    case search
    case meet
    case play
}

enum SignUpStep: Hashable {
    case identification
    case favouriteSports
    case availabilities
    case profilePicture
    case completion
    case walkthrough(Walkthrough)
}

struct IdentificationView: View {
    @ObservedObject var vm: SignupVM
    let initialStep: SignUpStep

    let onCancel: () -> Void
    let onComplete: () -> Void

    @State private var steps: [SignUpStep] = []

    init(
        vm: SignupVM,
        initialStep: SignUpStep = .identification,
        onCancel: @escaping () -> Void,
        onComplete: @escaping () -> Void
    ) {
        self.vm = vm
        self.initialStep = initialStep
        self.onCancel = onCancel
        self.onComplete = onComplete
    }

    var body: some View {
        NavigationStack(path: $steps) {
            rootView
                .navigationDestination(for: SignUpStep.self) { step in
                    switch step {
                    case .identification:
                        IdentificationStepView(vm: vm, steps: $steps)
                    case .favouriteSports:
                        SportsSelectionView(vm: vm, steps: $steps)
                    case .availabilities:
                        AvailabilitySelectionView(vm: vm, steps: $steps)
                    case .profilePicture:
                        ProfilePictureView(vm: vm, steps: $steps)
                    case .completion:
                        SignupCompletionView(vm: vm, steps: $steps)
                    case .walkthrough(let w):
                        switch w {
                        case .search:
                            SearchWalkthroughScreen(steps: $steps)
                        case .meet:
                            MeetWalkthroughScreen(steps: $steps)
                        case .play:
                            PlayWalkthroughScreen(vm: vm, onComplete: onComplete)
                        }
                    }
                }
                .toolbar { closeToolbarContent }
                .background(.customBackground)
        }
    }

    @ViewBuilder
    private var rootView: some View {
        switch initialStep {
        case .identification:
            IdentificationStepView(vm: vm, steps: $steps)
        case .favouriteSports:
            SportsSelectionView(vm: vm, steps: $steps, showsBackButton: false)
        case .availabilities:
            AvailabilitySelectionView(vm: vm, steps: $steps)
        case .profilePicture:
            ProfilePictureView(vm: vm, steps: $steps)
        case .completion:
            SignupCompletionView(vm: vm, steps: $steps)
        case .walkthrough(let w):
            switch w {
            case .search:
                SearchWalkthroughScreen(steps: $steps)
            case .meet:
                MeetWalkthroughScreen(steps: $steps)
            case .play:
                PlayWalkthroughScreen(vm: vm, onComplete: onComplete)
            }
        }
    }

    @ToolbarContentBuilder
    private var closeToolbarContent: some ToolbarContent {
        ToolbarItem(placement: .navigationBarTrailing) {
            Button {
                Task {
                    let result = await vm.deleteUncompleteOnboardingUser()
                    switch result {
                    case .accountDeleted, .signedOutNeedsRecentLogin, .signedOutDeleteFailed:
                        onCancel()
                    }
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.subheadline)
            }
            .foregroundStyle(.primary)
        }
    }
}

private struct IdentificationStepView: View {
    @ObservedObject var vm: SignupVM
    @Binding var steps: [SignUpStep]

    var isTappable: Bool {
        !vm.firstname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !vm.lastname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        ZStack {
            Color.customBackground
                .ignoresSafeArea()

            VStack {
                VStack(spacing: 36) {
                    VStack {
                        HStack {
                            VStack(alignment: .leading, spacing: 16) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("what_s_your_name".localizedFirstCapitalized)
                                        .font(.title.weight(.bold))

                                    Rectangle()
                                        .frame(width: 120, height: 2)
                                        .foregroundStyle(.defaultColourPrimary)
                                }

                                Text("we_use_your_name".localizedFirstCapitalized)
                                    .foregroundStyle(.secondary)
                                    .font(.headline.weight(.medium))
                            }

                            Spacer()
                        }
                    }

                    VStack(spacing: 20) {
                        SimpleField(
                            text: $vm.firstname,
                            placeholder: "first_name".localizedFirstCapitalized,
                            error: .constant(nil)
                        )
                        .autocorrectionDisabled(true)

                        SimpleField(
                            text: $vm.lastname,
                            placeholder: "last_name".localizedFirstCapitalized,
                            error: .constant(nil)
                        )
                        .autocorrectionDisabled(true)
                    }
                    .onChange(of: vm.firstname) { _, newValue in
                        vm.firstname = newValue.localizedCapitalized
                    }
                    .onChange(of: vm.lastname) { _, newValue in
                        vm.lastname = newValue.localizedCapitalized
                    }
                }
                .frame(maxHeight: .infinity, alignment: .top)
            }
            .safeAreaInset(edge: .bottom) {
                RoundedFilledButton(
                    fill: .defaultColourPrimary,
                    isTappable: isTappable
                ) {
                    steps.append(.favouriteSports)
                } label: {
                    Text("continue".localizedFirstCapitalized)
                }
            }
            .padding(.horizontal)
        }
        .toolbar { keyboardToolbarContent }
        .navigationBarBackButtonHidden(true)
        .onTapGesture {
            hideKeyboard()
        }
    }

    @ToolbarContentBuilder
    private var keyboardToolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .keyboard) {
            Spacer()
            Button {
                UIApplication.shared.sendAction(
                    #selector(UIResponder.resignFirstResponder),
                    to: nil, from: nil, for: nil
                )
            } label: {
                Image(systemName: "keyboard.chevron.compact.down")
            }
        }
    }
}

struct FullnameView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            IdentificationView(vm: SignupVM(), onCancel: {}, onComplete: {})
                .preferredColorScheme(.light)

            IdentificationView(vm: SignupVM(), onCancel: {}, onComplete: {})
                .preferredColorScheme(.dark)
        }
    }
}
