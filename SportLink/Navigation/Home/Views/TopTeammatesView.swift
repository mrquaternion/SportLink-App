//
//  TopTeammates.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-23.
//

import SwiftUI

struct TeammateInfo: Identifiable {
    let id: String
    let numberOfPlayedGames: Int
    let name: String
    let image: UIImage?
    let lastPlayedSport: Sport
    let trend: [String]
}

struct TeammateProfileData {
    let id: String
    let firstName: String
    let lastName: String
    let image: UIImage?
    let city: String?
    let bio: String?
    let favouriteSports: [Sport]
    let playedTogetherCount: Int
    let lastSportPlayed: Sport
    let trend: [String]
}

struct ColumnLayout {
    let number: CGFloat
    let player: CGFloat
    let sport: CGFloat
    let trend: CGFloat
    let chevron: CGFloat
}

struct TopTeammatesView: View {
    @Environment(\.colorScheme) var colourScheme
    
    @Binding var teammatesInfo: [TeammateProfileData]

    let rowsPerPage = 5
    private let rowHeight: CGFloat = 60
    private let dividerHeight: CGFloat = 1
    private let columnLayout = ColumnLayout(
        number: 0.10,
        player: 0.33,
        sport: 0.27,
        trend: 0.22,
        chevron: 0.08
    )
    
    @State private var page = 0
    @State private var showPopover = false
    
    var pagesTotales: Int {
        (teammatesInfo.count + rowsPerPage - 1) / rowsPerPage
    }
    
    private var carouselHeight: CGFloat {
        let rows = teammatesInfo.count > rowsPerPage
            ? rowsPerPage
            : max(teammatesInfo.count, 1)
        let dividerCount = rows + 1
        return (CGFloat(rows) * rowHeight) + (CGFloat(dividerCount) * dividerHeight)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            titre
                .padding(.horizontal, 16)
            //cardDivider
                //.padding(.horizontal, 16)
            VStack(spacing: 10) {
                VStack(spacing: 0) {
                    enTeteBoite
                        //.padding(.horizontal)
                        
                    carousel
                        //.padding(.horizontal)
                }

                // Pager buttons
                carouselButton
            }
        }
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.customBackgroundComponent)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.12), radius: 2)
    }
    
    @ViewBuilder
    private var titre: some View {
        HStack {
            Text("most_recent_teammates".localizedFirstCapitalized)
                .font(.title2.weight(.semibold))
            Spacer()
            Button {
                self.showPopover = true
            } label: {
                Image(systemName: "info.circle")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 18, height: 18)
                    .padding(.trailing, 4)
            }
            .foregroundStyle(.secondary)
            .popover(isPresented: $showPopover,
                     attachmentAnchor: .point(.bottom),
                     arrowEdge: .top) {
                VStack(alignment: .leading, spacing: 12) {
                    infoRow(
                        title: "#",
                        description: "number of times you played with this player"
                    )

                    infoRow(
                        title: "last_sport".localizedFirstCapitalized,
                        description: "last sport played by this player"
                    )

                    infoRow(
                        title: "trend_2".localizedFirstCapitalized,
                        description: "last 4 games result of this player for the last sport played"
                    )
                }
                .frame(width: 320)
                .padding(16)
                .presentationCompactAdaptation(.popover)
            }
        }
    }
    
    private var cardDivider: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.08))
            .frame(height: 1)
    }
    
    @ViewBuilder
    func infoRow(title: String, description: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.callout.weight(.semibold))

            Text(description)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
    
    @ViewBuilder
    private var enTeteBoite: some View {
        /// Categories
        GeometryReader { geo in
            HStack(spacing: 0) {
                Text("#")
                    .frame(width: geo.size.width * columnLayout.number, alignment: .leading)
                Text("player".localizedFirstCapitalized)
                    .frame(width: geo.size.width * columnLayout.player)
                Text("last_sport_2".localizedFirstCapitalized)
                    .frame(width: geo.size.width * columnLayout.sport)
                Text("trend_3".localizedFirstCapitalized)
                    .frame(width: geo.size.width * columnLayout.trend, alignment: .trailing)
                Text("")
                    .frame(width: geo.size.width * columnLayout.chevron)
            }
            .font(.caption)
            .foregroundStyle(colourScheme == .light ? .gray : .white)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(height: 36)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading)
        .padding(.trailing, 8)
        .background(
            colourScheme == .light ? .customBackgroundSecond : .clear
        )
    }
    
    @ViewBuilder
    private var carousel: some View {
        let totalPages = pagesTotales
        let indices: [Int] = Array(0..<totalPages)

        CarouselView(
            pageCount: totalPages,
            currentIndex: $page
        ) {
            ForEach(indices, id: \.self) { pageIndex in
                pageView(pageIndex: pageIndex)
            }
        }
        .frame(height: carouselHeight)
    }

    // MARK: - Page Content extracted to help the type-checker
    @ViewBuilder
    private func pageView(pageIndex: Int) -> some View {
        VStack(spacing: 0) {
            let start = pageIndex * rowsPerPage
            let endExclusive = min((pageIndex + 1) * rowsPerPage, teammatesInfo.count)
            let itemRange = start..<endExclusive

            ForEach(Array(itemRange), id: \.self) { i in
                TeammateRow(info: teammatesInfo[i], columnLayout: columnLayout, rowHeight: rowHeight)
            }

            // fill empty lines only if more than one page
            if teammatesInfo.count > rowsPerPage {
                let filled = min(rowsPerPage, teammatesInfo.count - pageIndex * rowsPerPage)
                let empties = max(0, rowsPerPage - filled)
                ForEach(0..<empties, id: \.self) { _ in
                    EmptyTeammateRow(columnLayout: columnLayout, rowHeight: rowHeight)
                }
            }
        }
        .background(.customBackgroundComponent)
    }
    
    @ViewBuilder
    private var carouselButton: some View {
        HStack(spacing: 22) {
            Button {
                page = max(page - 1, 0)
            } label: {
                Image(systemName: "chevron.left")
            }
            .disabled(page == 0)
            
            Text("\(page + 1) / \(pagesTotales)")
                .font(.headline)
            
            Button {
                page = min(page + 1, pagesTotales - 1)
            } label: {
                Image(systemName: "chevron.right")
            }
            .disabled(page == pagesTotales - 1)
        }
        .font(.title3)
        .padding(.horizontal, 14)
        .tint(.defaultColourPrimary)
    }
}

#Preview {
    let teammates = [
        TeammateProfileData(
            id: "1",
            firstName: "Mathias",
            lastName: "",
            image: nil,
            city: nil,
            bio: nil,
            favouriteSports: [.soccer],
            playedTogetherCount: 2,
            lastSportPlayed: .soccer,
            trend: ["WIN", "WIN", "WIN", "DRAW"]
        ),
        TeammateProfileData(
            id: "2",
            firstName: "John",
            lastName: "",
            image: nil,
            city: nil,
            bio: nil,
            favouriteSports: [.soccer],
            playedTogetherCount: 2,
            lastSportPlayed: .soccer,
            trend: ["DRAW"]
        ),
        TeammateProfileData(
            id: "3",
            firstName: "Mark",
            lastName: "",
            image: nil,
            city: nil,
            bio: nil,
            favouriteSports: [.soccer],
            playedTogetherCount: 2,
            lastSportPlayed: .soccer,
            trend: ["WIN"]
        ),
        TeammateProfileData(
            id: "4",
            firstName: "Mohammed",
            lastName: "",
            image: nil,
            city: nil,
            bio: nil,
            favouriteSports: [.soccer],
            playedTogetherCount: 2,
            lastSportPlayed: .soccer,
            trend: ["WIN"]
        ),
        TeammateProfileData(
            id: "5",
            firstName: "Josh",
            lastName: "",
            image: nil,
            city: nil,
            bio: nil,
            favouriteSports: [.soccer],
            playedTogetherCount: 2,
            lastSportPlayed: .soccer,
            trend: ["WIN", "LOST", "DRAW"]
        ),
        TeammateProfileData(
            id: "6",
            firstName: "Elizabeth",
            lastName: "",
            image: nil,
            city: nil,
            bio: nil,
            favouriteSports: [.soccer],
            playedTogetherCount: 2,
            lastSportPlayed: .soccer,
            trend: ["WIN"]
        )
    ]
    
    TopTeammatesView(teammatesInfo: .constant(teammates))
        .withPreviewDependencies([.activityDetailsVM])
        .padding(.horizontal)
}
