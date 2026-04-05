//
//  MapButtons.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-03-25.
//

import SwiftUI
import MapboxMaps
import ActivityIndicatorView

struct SearchThisAreaButton: View {
    @Binding var isLoading: Bool
    let height: CGFloat
    let action: () -> Void
    
    var body: some View {
        Button {
            if !isLoading {
                action()
            }
        } label: {
            if isLoading {
                ActivityIndicatorView(isVisible: $isLoading, type: .arcs(count: 1, lineWidth: 3))
                    .frame(width: 24, height: 24)
                    .foregroundStyle(.primary)
            } else {
                Text("search_this_area".localizedFirstCapitalized)
                    .font(.system(size: 14))
            }
        }
        .buttonStyle(MapFloatingAdaptiveButtonStyle(height: height, isLoading: isLoading))
    }
}

struct SportFilterButton: View {
    @Binding var isPressed: Bool
    @Binding var selectedSports: Set<String>
    let height: CGFloat
    
    private let options: [(Sport?, String)] = [(nil, "all")] + Sport.allCases.map { ($0, $0.displayName) }
    private let circleSize: CGFloat = 40
    
    var body: some View {
        ZStack(alignment: .trailing) {
            ZStack {
                if isPressed {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(options, id: \.1) { option in
                                let (sport, name) = option
                                
                                Button {
                                    modifySelectedSportSet(sportName: name)
                                } label: {
                                    HStack {
                                        if let sport = sport {
                                            Image(systemName: sport.icon)
                                        }
                                        
                                        Text(name.localizedFirstCapitalized)
                                            .padding(.vertical, 8)
                                            .fontWeight(selectedSports.contains(name) ? .medium : .light)
                                    }
                                }
                                .buttonStyle(MapFloatingSportChipButtonStyle(isSelected: selectedSports.contains(name)))
                            }
                        }
                        .frame(height: 45)
                        .padding(.leading)
                        .padding(.trailing, 2 * circleSize - 10)
                    }
                    .transition(
                        .from(position: CGPoint(x: 400, y: 0), maskPosition: (circleSize / 2))
                    )
                }
            }
            .mask {
                Rectangle()
                    .overlay(alignment: .trailing) {
                        Button { } label: { Text("") }
                            .buttonStyle(MapFloatingCircularButtonStyle(height: height))
                        .blendMode(.destinationOut)
                    }
                    .compositingGroup()
            }
    
            HStack {
                Spacer()
                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 1)) {
                        isPressed.toggle()
                    }
                } label: {
                    Image(systemName: "line.3.horizontal.decrease")
                }
                .buttonStyle(MapFloatingCircularButtonStyle(height: height))
            }
        }
    }
    
    private func modifySelectedSportSet(sportName: String) {
        if sportName == "all" {
            if selectedSports == ["all"] {
                return
            } else {
                selectedSports = ["all"]
            }
        } else {
            if selectedSports.contains(sportName) {
                var tempSelectedSports = selectedSports
                tempSelectedSports.remove(sportName)
                
                if tempSelectedSports.isEmpty {
                    selectedSports = ["all"]
                } else {
                    selectedSports = tempSelectedSports
                }
            } else {
                if selectedSports.contains("all") {
                    // atomic event
                    selectedSports = [sportName]
                } else {
                    selectedSports.insert(sportName)
                }
            }
        }
    }
}

struct ChangeMapStyleButton: View {
    @Binding var isPressed: Bool
    let height: CGFloat
    
    var body: some View {
        Button {
            isPressed.toggle()
        } label: {
            Image(systemName: "square.2.layers.3d")
        }
        .buttonStyle(MapFloatingCircularButtonStyle(height: height))
    }
}

struct LocateMeButton: View {
    @Binding var viewport: Viewport
    let height: CGFloat
    
    var body: some View {
        Button {
            withViewportAnimation(.default(maxDuration: 1)) {
                if isFocusingUser {
                    viewport = .followPuck(zoom: 16.5, bearing: .heading)
                } else if isFollowingUser {
                    viewport = .idle
                } else {
                    viewport = .followPuck(zoom: 13, bearing: .constant(0))
                }
            }
        } label: {
            Image(systemName: imageName)
                .transition(.scale.animation(.easeOut))
        }
        .safeContentTransition()
        .buttonStyle(MapFloatingCircularButtonStyle(height: height))
    }
    
    private var isFocusingUser: Bool {
        return viewport.followPuck?.bearing == .constant(0)
    }
    
    private var isFollowingUser: Bool {
        return viewport.followPuck?.bearing == .heading
    }
    
    private var imageName: String {
        if isFocusingUser {
            return "location.fill"
        } else if isFollowingUser {
            return "location.north.line.fill"
        }
        return "location"
    }
}

struct MapFloatingCircularButtonStyle: ButtonStyle {
    let height: CGFloat
    
    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        let opacity = configuration.isPressed ? 0.8 : 1
        configuration.label
            .frame(width: height, height: height)
            .floating(Circle())
            .animation(.easeIn, value: opacity)
            .opacity(opacity)
    }
}

struct MapFloatingAdaptiveButtonStyle: ButtonStyle {
    let height: CGFloat
    var isLoading: Bool
    
    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        let opacity = configuration.isPressed ? 0.8 : 1
        if isLoading {
            configuration.label
                .frame(width: height, height: height)
                .floating(Circle())
                .animation(.easeIn, value: opacity)
                .opacity(opacity)
        } else {
            configuration.label
                .frame(height: height)
                .padding(.horizontal)
                .floating(Capsule())
                .animation(.easeIn, value: opacity)
                .opacity(opacity)
        }
    }
}

struct MapFloatingSportChipButtonStyle: ButtonStyle {
    @Environment(\.colorScheme) var colorScheme
    
    var isSelected: Bool
    
    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal)
            .padding(.vertical, 2)
            .foregroundColor(isSelected ? .white : .primary)
            .background(isSelected ? AnyShapeStyle(.defaultColourSecondary) : AnyShapeStyle(.regularMaterial))
            .clipShape(Capsule())
            .shadow(radius: 1.4, y: 0.7)
    }
}

struct FloatingStyle <S: Shape>: ViewModifier {
    var shape: S
    func body(content: Content) -> some View {
        content
            .regularMaterialBackground()
            .clipShape(shape)
            .shadow(radius: 1.4, y: 0.7)
            .padding(5)
    }
}

private extension View {
    func safeContentTransition() -> some View {
        if #available(iOS 17, *) {
            return self.contentTransition(.symbolEffect(.replace))
        }
        return self
    }
    
    @ViewBuilder
    func regularMaterialBackground() -> some View {
        self.background(.regularMaterial)
    }
    
    func floating<S>(_ shape: S) -> some View where S: Shape {
        modifier(FloatingStyle(shape: shape))
    }
}

#Preview {
    @Previewable @State var isPressed = true
    @Previewable @State var selectedSports: Set<String> = ["all"]
    
    ZStack{
        Color.blue
        SportFilterButton(isPressed: $isPressed, selectedSports: $selectedSports, height: 45)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
}
