//
//  PastActivityCard.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-08-22.
//

import SwiftUI
import CoreLocation

/// A compact, read-only snapshot of a finished activity.
struct PastActivityCard: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss
    
    @EnvironmentObject var createActivityVM: CreateActivityVM
    @EnvironmentObject var appVM: AppData
    
    @State private var activityLocationPolygon: [CLLocationCoordinate2D] = []
    @State private var hasFinishedLoadingPolygon = false
    @State private var isSnapshotLoading = true
    
    let activity: Activity

    private var sport: Sport {
        Sport.fromJSONName(activity.sport)
    }

    private var timeRange: String {
        let start = Self.timeFormatter.string(from: activity.date.start)
        let end = Self.timeFormatter.string(from: activity.date.end)
        return "\(start) – \(end)"
    }

    private var participantCount: String {
        String(
            format: NSLocalizedString("participants_count_format", comment: ""),
            activity.players.count
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 16) {
                dateStamp

                VStack(alignment: .leading, spacing: 6) {
                    Text(activity.title)
                        .font(.headline)
                        .lineLimit(1)

                    VStack(alignment: .leading, spacing: 4) {
                        Label(activity.location.parkName, systemImage: "mappin")
                            .lineLimit(1)

                        Label(timeRange, systemImage: "clock")
                    }
                    .foregroundStyle(.secondary)
                    .font(.subheadline)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                
                Button {
                    Task {
                        await recreateActivity()
                    }
                  } label: {
                      VStack(spacing: .zero) {
                          Image(systemName: "calendar.badge.plus")
                              .font(.title3)

                          Text("recreate".localizedFirstCapitalized)
                              .font(.caption2.weight(.medium))
                      }
                      .frame(minWidth: 54, minHeight: 44)
                  }
                  .buttonStyle(.plain)
                  .tint(.primary)
            }

            if !activity.description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(activity.description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            
            HStack(spacing: 10) {
                metadataLabel(sport.displayName.localizedFirstCapitalized, systemImage: sport.icon)
                metadataLabel(participantCount, systemImage: "person.2.fill")
            }
            
            ZStack {
                if hasFinishedLoadingPolygon {
                    PastActivitySnapshotControllerRepresentable(
                        center: CLLocationCoordinate2D(
                            latitude: activity.location.latitude,
                            longitude: activity.location.longitude
                        ),
                        polygon: activityLocationPolygon,
                        onSnapshotLoaded: { isSnapshotLoading = false }
                    )
                    .id(colorScheme)
                }

                if isSnapshotLoading {
                    RoundedRectangle(cornerRadius: 12)
                        .shimmer(.default(for: colorScheme, speed: 1.5))
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                }
            }
            .frame(height: 200)
            .clipShape(.rect(cornerRadius: 12))
        }
        .accessibilityElement(children: .combine)
        .task(id: activity.id) {
            hasFinishedLoadingPolygon = false
            isSnapshotLoading = true
            activityLocationPolygon = await getParkPolygon()
            hasFinishedLoadingPolygon = true
        }
        .onChange(of: colorScheme) { _, _ in
            isSnapshotLoading = true
        }
    }

    private func metadataLabel(_ title: String, systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .font(.caption.weight(.medium))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(.primary.opacity(0.05), in: .capsule)
    }

    private var dateStamp: some View {
        VStack(spacing: 1) {
            Text(Self.monthFormatter.string(from: activity.date.start))
                .font(.caption2.weight(.bold))
                .textCase(.uppercase)
                .foregroundStyle(.defaultColourPrimary)

            Text(Self.dayFormatter.string(from: activity.date.start))
                .font(.title2.weight(.bold))
                .foregroundStyle(.primary)

            Text(Self.yearFormatter.string(from: activity.date.start))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(width: 54, height: 66)
        .background(.defaultColourPrimary.opacity(0.09), in: .rect(cornerRadius: 13))
    }

    private static let monthFormatter: DateFormatter = formatter("MMM")
    private static let dayFormatter: DateFormatter = formatter("d")
    private static let yearFormatter: DateFormatter = formatter("yyyy")

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter
    }()

    private static func formatter(_ format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.setLocalizedDateFormatFromTemplate(format)
        return formatter
    }
    
    private func getPark() async throws -> SupabasePark? {
        guard let parkId = Int(activity.location.parkId) else { return nil }
        return try await SupabaseService.shared.getPark(parkId: parkId)
    }
    
    private func getInfrastructure() async throws -> SupabaseInfrastructure? {
        guard let parkId = Int32(activity.location.parkId) else { return nil }
        let infrastructures = try await SupabaseService.shared.getInfrastructures(parkId: parkId)
        guard let correspondingInfra = (infrastructures.first { String($0.id) == activity.location.infrastructureId}) else { return nil }
        return correspondingInfra
    }
    
    private func getParkPolygon() async -> [CLLocationCoordinate2D] {
        do {
            let infrastructure = try await getInfrastructure()
            
            guard let polygon = infrastructure?
                .geom
                .value
                .asPolygonOrNull()?.coordinates[0]
            else { return [] }
            
            return polygon
            
        } catch {
            print(error)
            return []
        }
    }
    
    private func recreateActivity() async {
        // typical workflow: we dismiss the navigation link, then do injection on the create activity view model
        // then show the create activity view
        do {
            guard let park = try await getPark() else { return }
            guard let infrastructure = try await getInfrastructure() else { return }
            
            dismiss()
            createActivityVM.prepareForRecreatedActivity(activity)
            createActivityVM.injectSelection(park: park, infrastructure: infrastructure)
            appVM.creationMode = .activity
            appVM.selectedTab = .create
        } catch {
            print("Can't retrieve park and infrastructure object for the injection")
            return
        }
    }
}

#Preview {
    PastActivityCard(activity: Activity.mockSamples[0])
        .padding()
        .background(.customBackgroundSecond)
}
