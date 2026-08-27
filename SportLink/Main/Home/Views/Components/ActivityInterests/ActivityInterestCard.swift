//
//  ActivityInterestCard.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-08-15.
//

import SwiftUI
import Fakery
import CoreLocation

struct ActivityInterestSnapshot {
    var interestId: String
    var center: CLLocationCoordinate2D
    var radius: Int
    var participants: [ParticipantInfo]
}

struct ActivityInterestCard: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.hasJoinedInterest) private var hasJoinedInterest
    
    @EnvironmentObject var appVM: AppData
    @EnvironmentObject var session: UserSession
    @EnvironmentObject var createActivityVM: CreateActivityVM

    @State private var isSnapshotLoading = true

    let interest: ActivityInterest
    
    private var snapshot: ActivityInterestSnapshot? {
        guard interest.id != nil else { return nil }
        return ActivityInterestSnapshot(
            interestId: interest.id!,
            center: interest.area.center.toCLLocationCoordinate(),
            radius: interest.area.radiusTag.rawValue,
            participants: interest.participants
        )
    }
    
    private var isCreator: Bool {
        guard let user = session.user else { return false }
        return user.id == interest.creator
    }
    
    var body: some View {
        VStack(spacing: .zero) {
            VStack(alignment: .leading, spacing: 8) {
                // people info
                peopleInfoSection()
                    .padding()
                
                // map region snapshot
                ZStack {
                    ActivityInterestSnapshotControllerRepresentable(
                        center: interest.area.center.toCLLocationCoordinate(),
                        edge: interest.area.destination.toCLLocationCoordinate(),
                        tag: interest.area.radiusTag,
                        onSnapshotLoaded: { isSnapshotLoading = false }
                    )
                    .id(colorScheme)

                    if isSnapshotLoading {
                        Rectangle()
                            .shimmer(.default(for: colorScheme, speed: 1.5))
                            .accessibilityHidden(true)
                            .allowsHitTesting(false)
                    }
                }
                .frame(height: 200)
                .onChange(of: colorScheme) { _, _ in
                    isSnapshotLoading = true
                }
            }
            
            // action button
            if hasJoinedInterest {
                if isCreator {
                    HStack(spacing: .zero) {
                        Button {
                            guard let id = interest.id else { return }
                            FirestoreActivityInterestRepository.shared.delete(id)
                        } label: {
                            Text("remove".localizedFirstCapitalized)
                                .padding(.vertical)
                                .frame(maxWidth: .infinity)
                                .contentShape(.rect)
                        }
                        .tint(.red)
                        
                        Divider()
                            .frame(width: 2)
                        
                        organizeButton
                    }
                } else {
                    organizeButton
                }
            } else {
                Button {
                    Task {
                        do {
                            try await session.joinActivityInterest(for: interest.id)
                        } catch {
                            print("Unable to join activity interest: \(error)")
                        }
                    }
                } label: {
                    Text("im_interested".localizedFirstCapitalized)
                        .fontWeight(.semibold)
                        .padding(.vertical)
                        .frame(maxWidth: .infinity)
                        .contentShape(.rect)
                }
                .tint(.defaultColourPrimary)
            }
        }
        .background(.customBackgroundComponent, in: .rect(cornerRadius: 20))
        .compositingGroup()
    }
    
    @ViewBuilder
    private func peopleInfoSection() -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading) {
                HStack {
                    Text(interest.sportOfInterest.displayName.localizedFirstCapitalized)
                    Text(interest.sportOfInterest.emoji)
                }
                .font(.title3)
                .fontWeight(.semibold)
                
                Text("^[\(interest.participants.count) person](inflect: true) ^[is](agreeWithArgument: 1) interested")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            
            OverlappingAvatars(items: interest.participants, backgroundColor: .customBackgroundComponent)
        }
    }
    
    private var organizeButton: some View {
        Button {
            // typical workflow: we dismiss the nav link, then do injection on the create activity view model
            // then show the create activity view
            guard let snapshot else { return }
            dismiss()
            createActivityVM.selectedSport = interest.sportOfInterest
            createActivityVM.setActivityInterestSnapshot(snapshot)
            appVM.creationMode = .activity
            appVM.selectedTab = .create
        } label: {
            Text("offer_to_organize".localizedFirstCapitalized)
                .fontWeight(.semibold)
                .padding(.vertical)
                .frame(maxWidth: .infinity)
                .contentShape(.rect)
        }
        .tint(.primary)
    }
}

#Preview("Fake Data") {
    ZStack {
        Color(.customBackgroundSecond)
            .ignoresSafeArea()
        
        ActivityInterestCard(interest: [ActivityInterest].mock[0])
            .withPreviewDependencies([.userSession])
            .padding(.horizontal)
    }
}

enum MockUserAssets {
    static let names = [
        "Alexandre", "Allison", "Jess",
        "Josh", "Matthew", "Sam"
    ]
}

extension UIImage {
    static let mockUsers = MockUserAssets
        .names
        .compactMap(UIImage.init(named:))
}

extension [ParticipantInfo] {
    static var mock: Self {
        let faker = Faker(locale: "fr-CA")
        let images = UIImage.mockUsers.shuffled()
        
        let data: [ParticipantInfo] = images.map { image in
                .init(
                    id: UUID().uuidString,
                    firstname: faker.name.firstName(),
                    lastname: faker.name.lastName(),
                    image: image,
                    imageURL: nil
                )
        }
        
        return data
    }
}
