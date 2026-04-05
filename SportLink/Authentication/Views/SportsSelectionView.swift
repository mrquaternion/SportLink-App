//
//  SportsSelectionView.swift
//  SportLink
//
//  Created by Michel Lamothe on 2025-07-24.
//

import SwiftUI
import Flow

struct SportsSelectionView: View {
    @Environment(\.dismiss) var dismiss
    
    @ObservedObject var vm: SignupVM
    @Binding var steps: [SignUpStep]
    let showsBackButton: Bool

    init(
        vm: SignupVM,
        steps: Binding<[SignUpStep]>,
        showsBackButton: Bool = true
    ) {
        self.vm = vm
        self._steps = steps
        self.showsBackButton = showsBackButton
    }

    var body: some View {
        VStack {
            VStack(spacing: 0) {
                /// Back button
                HStack {
                    if showsBackButton {
                        Button { dismiss() } label: {
                            Image(systemName: "arrow.left")
                                .font(.title2)
                                .tint(.primary)
                        }
                        .frame(height: 30)
                        .padding(.vertical)
                    }
                    
                    Spacer()
                }
                
                /// Title
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("your_favourites_sports".localizedFirstCapitalized)
                            .font(.title.weight(.bold))
                        
                        Rectangle()
                            .frame(width: 120, height: 2)
                            .foregroundStyle(.defaultColourPrimary)
                    }
                    
                    /// Message
                    Text("select_at_least_one_2".localizedFirstCapitalized)
                        .foregroundStyle(.secondary)
                        .font(.headline.weight(.medium))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical)
      
            HFlow(rowSpacing: 12) {
                ForEach(Sport.allCases, id: \.self) { sport in
                    TagSportVue(vm: vm, sport: sport)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            
            RoundedFilledButton(fill: .defaultColourPrimary, isTappable: !vm.favouriteSports.isEmpty) {
                guard !vm.favouriteSports.isEmpty else { return }
                steps.append(.availabilities)
            } label: {
                Text("continue".localizedFirstCapitalized)
            }
        }
        .padding(.horizontal)
        .navigationBarBackButtonHidden(true)
        .background(.customBackground)
    }
}

extension Array {
    mutating func deplacer(de source: Int, vers destination: Int) {
        guard source != destination,
              indices.contains(source),
              indices.contains(destination) else { return }
        
        let element = remove(at: source)
        insert(element, at: destination)
    }
    
    mutating func deplacer(_ element: Element, versIndex nouvelIndex: Int) where Element: Equatable {
        guard let indexActuel = firstIndex(of: element),
              indices.contains(nouvelIndex) else { return }
        
        deplacer(de: indexActuel, vers: nouvelIndex)
    }
}

// Vue représentant un tag pour un sport individuel
struct TagSportVue: View {
    @ObservedObject var vm: SignupVM
    let sport: Sport

    private var estSelectionne: Bool { vm.favouriteSports.contains(sport.rawValue) }

    var body: some View {
        Label {
            Text(sport.displayName.capitalized)
        } icon: {
            Image(systemName: sport.icon)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            Capsule()
                .fill(estSelectionne ? .defaultColourPrimary : Color.gray.opacity(0.3))
        )
        .foregroundColor(estSelectionne ? Color.white : Color.primary)
        .scaleEffect(estSelectionne ? 0.95 : 1.0)
        .animation(.spring(), value: vm.favouriteSports)
        .onTapGesture { basculerSelection() }
    }

    // Bascule la sélection du sport
    private func basculerSelection() {
        if estSelectionne {
            vm.favouriteSports.removeAll { $0 == sport.rawValue }
        } else {
            vm.favouriteSports.append(sport.rawValue)
        }
    }
}

struct SportsSelectionView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            SportsSelectionView(vm: SignupVM(), steps: .constant([.favouriteSports]))
                .preferredColorScheme(.light)
            
            SportsSelectionView(vm: SignupVM(), steps: .constant([.favouriteSports]))
                .preferredColorScheme(.dark)
        }
    }
}
