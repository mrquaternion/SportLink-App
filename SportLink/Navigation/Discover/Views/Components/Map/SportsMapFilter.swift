//
//  SportsMapFilter.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-28.
//

import SwiftUI

struct SportsMapFilter: View {
    @State var showFiltering: Bool = false
    @Binding var selectedFilters: Set<String>
    private let options: [(Sport?, String)] = [(nil, "all")] + Sport.allCases.map { ($0, $0.displayName) }
    let circleDim: CGFloat = 30
    
    var body: some View {
        ZStack(alignment: .trailing) {
            if showFiltering {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(options, id: \.1) { option in
                            let (sport, name) = option
                            
                            Button {
                                if name == "all" {
                                    if selectedFilters == ["all"] {
                                        return
                                    } else {
                                        selectedFilters = ["all"]
                                    }
                                } else {
                                    if selectedFilters.contains(name) {
                                        var tempSelectedSports = selectedFilters
                                        tempSelectedSports.remove(name)
                                        
                                        if tempSelectedSports.isEmpty {
                                            selectedFilters = ["all"]
                                        } else {
                                            selectedFilters = tempSelectedSports
                                        }
                                    } else {
                                        if selectedFilters.contains("all") {
                                            // atomic event
                                            selectedFilters = [name]
                                        } else {
                                            selectedFilters.insert(name)
                                        }
                                    }
                                }
                            } label: {
                                HStack {
                                    if let sport = sport {
                                        Image(systemName: sport.icon)
                                    }
                                    
                                    Text(name.localizedFirstCapitalized)
                                        .padding(.vertical, 8)
                                        .fontWeight(selectedFilters.contains(name) ? .medium : .light)
                                }
                                .padding(.horizontal, 12)
                                .background(selectedFilters.contains(name) ? AnyShapeStyle(.defaultColourSecondary) : AnyShapeStyle(.thinMaterial))
                                .foregroundColor(selectedFilters.contains(name) ? Color(red: 0.97, green: 0.97, blue: 0.97) : .primary)
                                .cornerRadius(14)
                                .shadow(color: .black.opacity(0.4), radius: 1.5, x: 0, y: 1)
                            }
                        }
                    }
                    .frame(height: 45)
                    .padding(.leading, 12)
                    .padding(.trailing, 45)
                    // Retirer le padding trailing d'ici
                }
                // Appliquer le masque et le padding au ScrollView
                .padding(.trailing, (circleDim / 2))
                .transition(
                    .from(position: CGPoint(x: 400, y: 0), maskPosition: (circleDim / 2))
                )
            }
            
            HStack {
                Spacer()
                // Bouton de filtrage des parcs/infras
                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 1)) {
                        showFiltering.toggle()
                    }
                } label: {
                    Image("filter_map")
                        .resizable()
                        .scaledToFit()
                        .frame(width: circleDim, height: circleDim)
                        .padding(10)
                        .background(.thinMaterial)
                        .foregroundStyle(.primary)
                        .clipShape(Circle())
                        .shadow(color: .black.opacity(0.4), radius: 1.5, x: 0, y: 1)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

extension AnyTransition {
    static func from(position: CGPoint, maskPosition: CGFloat = 0, horizontal: Bool = true) -> AnyTransition {
        switch horizontal {
        case true:
            return AnyTransition.modifier(
                active: OffsetAndMaskHorizontal(offset: CGSize(width: position.x, height: position.y), opacity: 0, maskPosition: maskPosition),
                identity: OffsetAndMaskHorizontal(offset: .zero, opacity: 1, maskPosition: maskPosition)
            )
        case false:
            return AnyTransition.modifier(
                active: OffsetAndMaskVertical(offset: CGSize(width: position.x, height: position.y), opacity: 0, maskPosition: maskPosition),
                identity: OffsetAndMaskVertical(offset: .zero, opacity: 1, maskPosition: maskPosition)
            )
        }
    }
    
    private struct OffsetAndMaskHorizontal: ViewModifier {
        let offset: CGSize
        let opacity: Double
        let maskPosition: CGFloat
        
        func body(content: Content) -> some View {
            content
                .offset(offset)
                .opacity(opacity)
                .mask(
                    HStack {
                        Rectangle()
                        if maskPosition > 0 {
                            Spacer()
                                .frame(width: maskPosition)
                        }
                    }
                )
        }
    }
    
    private struct OffsetAndMaskVertical: ViewModifier {
        let offset: CGSize
        let opacity: Double
        let maskPosition: CGFloat
        
        func body(content: Content) -> some View {
            content
                .offset(offset)
                .opacity(opacity)
                .mask(
                    VStack {
                        Rectangle()
                        if maskPosition > 0 {
                            Spacer()
                                .frame(height: maskPosition)
                        }
                    }
                )
        }
    }
}

#Preview {
    SportsMapFilter(selectedFilters: .constant(["all"]))
}
