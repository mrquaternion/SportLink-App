//
//  ActivityDetailsScrollContentView.swift
//  SportLink
//
//  Created by Mathias on 2026-03-03.
//

import SwiftUI
import PageView

struct ActivityDetailsScrollContentView: View {
    @Binding var headerOpacity: CGFloat
    @Binding var isFavourite: Bool
    @Binding var showInteractiveMapFullscreen: Bool
    @Binding var openAddAPhotoView: Bool
    @Binding var showParticipantsRemovalView: Bool
    @Binding var organizerInfo: ParticipantInfo?
    @Binding var participantsInfo: [ParticipantInfo]
    @Binding var isLoadingParticipantsInfo: Bool
    
    let isPlaceholderHeader: Bool
    let firstHeaderAsset: InfrastructureImageAsset
    let infrastructureAssets: [InfrastructureImageAsset]
    let activity: Activity
    let updateNotificationStatus: (() -> Void)?
    
    @State private var pageIndex = 0
    @Namespace var namespace
    
    var body: some View {
        ScrollView {
            if isPlaceholderHeader {
                PlaceholderParallaxHeaderView(
                    headerOpacity: $headerOpacity,
                    placeholderAsset: firstHeaderAsset
                )
                .blur(radius: 3)
                .overlay(alignment: .bottom) {
                    HStack(spacing: 8) {
                        Label("no_verified_photo".localizedFirstCapitalized, systemImage: "photo.badge.exclamationmark")
                            .font(.caption.weight(.semibold))

                        addPhotoButton
                    }
                    .padding(.leading, 10)
                    .padding(.vertical, 6)
                    .padding(.trailing, 4)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .padding(.bottom, 14)
                }
            } else {
                // source: https://github.com/JuniperPhoton/PageView.SwiftUI/blob/main/PageViewSample/PageViewSample/ContentView.swift#L107
                ZStack {
                    ParallaxPageHeaderView(headerOpacity: $headerOpacity) {
                        PageView(
                            items: infrastructureAssets,
                            pageIndex: $pageIndex,
                            disablePaging: .constant(false),
                            spacing: 0
                        ) { item in
                            Image(uiImage: item.image)
                                .resizable()
                                .scaledToFill()
                                .frame(width: UIScreen.main.bounds.width)
                                .clipped()
                        }
                    }
                    
                    indicatorView
                }
                .overlay(alignment: .bottomTrailing) {
                    addPhotoButton
                        .padding(12)
                }
            }
            
            ActivityDetailsContent(
                activity: activity,
                isFavourite: $isFavourite,
                showInteractiveMapFullscreen: $showInteractiveMapFullscreen,
                showParticipantsRemovalView: $showParticipantsRemovalView,
                organizerInfo: $organizerInfo,
                participantsInfo: $participantsInfo,
                isLoadingParticipantsInfo: $isLoadingParticipantsInfo,
                updateNotificationStatus: updateNotificationStatus
            )
        }
        .onChange(of: infrastructureAssets.count) { _, newCount in
            if newCount == 0 {
                pageIndex = 0
            } else {
                pageIndex = min(pageIndex, newCount - 1)
            }
        }
    }
    
    private var indicatorView: some View {
        HStack {
            ForEach(infrastructureAssets, id: \.id) { asset in
                Circle()
                    .fill(.white.opacity(0.3))
                    .frame(width: 10, height: 10)
                    .background {
                        if asset == infrastructureAssets[pageIndex] {
                            Circle()
                                .fill(.white)
                                .matchedGeometryEffect(id: "indicator", in: namespace)
                        }
                    }
                    .onTapGesture {
                        pageIndex = infrastructureAssets.firstIndex(of: asset)!
                    }
            }
        }
        .padding(8)
        .background(.thinMaterial, in: .capsule)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }

    private var addPhotoButton: some View {
        Button {
            openAddAPhotoView = true
        } label: {
            Image(systemName: "camera.fill")
                .font(.system(size: 16, weight: .semibold))
                .frame(width: 36, height: 36)
        }
        .foregroundStyle(.primary)
        .glassEffect(.clear, in: .circle)
        .accessibilityLabel("tap_to_add_a".localizedFirstCapitalized)
    }
}

#Preview {
    @Previewable @State var headerOpacity: CGFloat = 0
    @Previewable @State var isFavourite = false
    @Previewable @State var showInteractiveMapFullscreen = false
    @Previewable @State var isLoadingParticipantsInfo = false
    
    ActivityDetailsScrollContentView(
        headerOpacity: $headerOpacity,
        isFavourite: $isFavourite,
        showInteractiveMapFullscreen: $showInteractiveMapFullscreen,
        openAddAPhotoView: .constant(false),
        showParticipantsRemovalView: .constant(false),
        organizerInfo: .constant(ParticipantInfo.mockSamples[0]),
        participantsInfo: .constant([ParticipantInfo.mockSamples[1]]),
        isLoadingParticipantsInfo: $isLoadingParticipantsInfo,
        isPlaceholderHeader: false,
        firstHeaderAsset: .placeholder(sport: .soccer),
        infrastructureAssets: [
            .remote(id: "1", image: UIImage(named: "baseball-min")!),
            .remote(id: "2", image: UIImage(named: "basketball-min")!),
            .remote(id: "3", image: UIImage(named: "soccer-min")!)
        ],
        activity: Activity.mockSamples[0],
        updateNotificationStatus: nil
    )
    .withPreviewDependencies([.activityService, .activityDetailsVM])
    .environmentObject(AppData())
}
