//
//  TeammateCarouselRow.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-08.
//

import SwiftUI

struct TeammateRow: View {
    var info: ShortUserProfileDescription
    let columnLayout: ColumnLayout
    @State private var isPressed = false
    @State private var didReleaseInside = false
    @State private var showProfile = false
    
    let rowHeight: CGFloat
    
    private var lastSportPlayed: String {
        return info.lastSportPlayed.jsonDecodingName
    }
    
    var body: some View {
        GeometryReader { geo in
            GestureButtonScrollView(
                actionAppui: {
                    didReleaseInside = false
                    isPressed = true
                },
                tempsAppuiLong: 0,
                actionAppuiLong: {},
                actionFin: {
                    // If touch ended outside, clear pressed state.
                    if !didReleaseInside {
                        isPressed = false
                    }
                },
                actionRelachement: {
                    didReleaseInside = true
                    isPressed = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                        showProfile = true
                    }
                }
            ) {
                rowContent(geo)
                    .frame(height: rowHeight)
                    .contentShape(Rectangle())
            }
            .navigationDestination(isPresented: $showProfile) {
                TeammateProfileView(teammateID: info.id, profile: info)
            }
            .onChange(of: showProfile) { _, newValue in
                if !newValue { isPressed = false }  // reset when you come back
            }
        }
        .frame(height: rowHeight)
        .padding(.leading)
        .padding(.trailing, 8)
        .background(isPressed ? Color(.systemGray4) : .customBackgroundComponent)
    }
    
    private func rowContent(_ geo: GeometryProxy) -> some View {
        HStack(spacing: 0) {
            /// Number of played games with
            Text("\(info.playedTogetherCount)")
                .font(.footnote)
                .frame(width: geo.size.width * columnLayout.number, alignment: .leading)
            
            /// Profile image
            HStack(spacing: 6) {
                if let uiImage = info.image {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 30, height: 30)
                        .clipShape(.circle)
                } else {
                    Image(systemName: "person.crop.circle.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 30, height: 30)
                        .foregroundStyle(.secondary)
                }

                Text(info.firstName)
                    .font(.footnote.weight(.medium))
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .frame(width: geo.size.width * columnLayout.player, alignment: .leading)
            
            /// Last sport played
            Text(lastSportPlayed.capitalized)
                .font(.footnote)
                .frame(width: geo.size.width * columnLayout.sport)
            
            /// Last 4 games (trend)
            let trendItems = Array(info.trend.suffix(4))
            Group {
                if trendItems.count == 0 {
                    Text("–")
                        .font(.headline)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                } else {
                    HStack(spacing: 0) {
                        ForEach(0..<4, id: \.self) { index in
                            let reversedIndex = 3 - index
                            
                            Group {
                                if reversedIndex < trendItems.count {
                                    let result = trendItems[trendItems.count - 1 - reversedIndex]
                                    let icon = trendIcon(for: result)
                                    Group {
                                        Image(systemName: icon.name)
                                    }
                                    .font(.subheadline)
                                    .foregroundStyle(icon.color)
                                } else {
                                    Color.clear
                                }
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
            }
            .frame(width: geo.size.width * columnLayout.trend, alignment: .leading)
            
            /// Chevron
            Image(systemName: "chevron.right")
                .frame(width: geo.size.width * columnLayout.chevron, alignment: .trailing)
                .foregroundStyle(.tertiary)
                .font(.footnote)
        }
    }

    private func trendIcon(for result: String) -> (name: String, color: Color) {
        switch result {
        case "WIN":
            return ("arrowshape.up.fill", .green)
        case "LOST":
            return ("arrowshape.down.fill", .red)
        case "DRAW":
            return ("minus", .gray)
        default:
            return ("questionmark", .secondary)
        }
    }
}

struct EmptyTeammateRow: View {
    let columnLayout: ColumnLayout
    let rowHeight: CGFloat
    
    var body: some View {
        GeometryReader { geo in
            HStack(spacing: 0) {
                Color.clear
                    .frame(width: geo.size.width * columnLayout.number, height: rowHeight)
                Color.clear
                    .frame(width: geo.size.width * columnLayout.player, height: rowHeight)
                Color.clear
                    .frame(width: geo.size.width * columnLayout.sport, height: rowHeight)
                Color.clear
                    .frame(width: geo.size.width * columnLayout.trend, height: rowHeight)
                Color.clear
                    .frame(width: geo.size.width * columnLayout.chevron, height: rowHeight)
            }
        }
        .frame(height: rowHeight)
    }
}

#Preview {
    let teammate = ShortUserProfileDescription(
        id: "1",
        firstName: "Mathias",
        lastName: "",
        image: nil,
        city: nil,
        bio: nil,
        favouriteSports: [],
        playedTogetherCount: 1,
        lastSportPlayed: .soccer,
        trend: ["WIN", "DRAW"]
    )
    
    let columnLayout = ColumnLayout(
        number: 0.14,
        player: 0.31,
        sport: 0.24,
        trend: 0.20,
        chevron: 0.11
    )
    
    TeammateRow(info: teammate, columnLayout: columnLayout, rowHeight: 60)
}
