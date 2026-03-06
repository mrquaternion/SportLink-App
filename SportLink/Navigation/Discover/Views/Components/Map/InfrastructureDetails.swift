//
//  sheetVue.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-25.
//

import SwiftUI
import MapKit

struct InfrastructureDetails: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var appVM: AppVM
    @EnvironmentObject var createActivityVM: CreateActivityVM
    @EnvironmentObject var vm: DiscoverMapVM
    
    @State var isLoading = true
    @State private var showMapOpeningConfirmation = false
    @State private var mapItem: MKMapItem?
    
    var infrastructure: Infrastructure
    var parentPark: Park
    @Binding var selectedStartDate: Date
    @Binding var selectedEndDate: Date?
    let onOpenActivity: (Activity) -> Void
    
    init(
        infra: Infrastructure,
        parc: Park,
        selectedStartDate: Binding<Date>,
        selectedEndDate: Binding<Date?>,
        onOpenActivity: @escaping (Activity) -> Void
    ) {
        self.infrastructure = infra
        self.parentPark = parc
        _selectedStartDate = selectedStartDate
        _selectedEndDate = selectedEndDate
        self.onOpenActivity = onOpenActivity
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                sectionEntete
                sectionActivites
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 30)
        }
        .background(.customBackgroundSecond)
        .task {
            isLoading = true
            await vm.fetchActivitiesByInfrastructureAndDate(id: infrastructure.id, startDate: selectedStartDate, endDate: selectedEndDate)
            isLoading = false
        }
        .onChange(of: selectedStartDate) { _, newStart in
            Task {
                isLoading = true
                await vm.fetchActivitiesByInfrastructureAndDate(id: infrastructure.id, startDate: newStart, endDate: selectedEndDate)
                isLoading = false
            }
        }
        .onChange(of: selectedEndDate) { _, newEnd in
            Task {
                isLoading = true
                await vm.fetchActivitiesByInfrastructureAndDate(id: infrastructure.id, startDate: selectedStartDate, endDate: newEnd)
                isLoading = false
            }
        }
    }
    
    // MARK: - Details Section
    private var sectionEntete: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("infrastructure_details".localizedFirstCapitalized)
                    .font(.headline)
                    .foregroundStyle(.primary)
                
                Spacer()
                
                OpenInMapsButton(
                    showConfirmation: $showMapOpeningConfirmation,
                    mapItem: $mapItem,
                    label: Label("see_the_park".localizedFirstCapitalized, systemImage: "arrow.up.right.square"),
                    style: .compact,
                    textAlert: "park",
                    fetchMapItem: { completion in
                        PoiSearchVM().openParkInMaps(for: parentPark) { item in
                            completion(item)
                        }
                    },
                    launchOptions: nil
                )
            }
            
            Divider()
            
            VStack(alignment: .leading, spacing: 12) {
                // Sport type
                detailsRangee(icon: "sportscourt", title: "sport_type".localizedFirstCapitalized, value: infrastructure.sports[0].rawValue.capitalized)
                
                // Location
                detailsRangee(icon: "mappin.circle.fill", title: "location".localizedFirstCapitalized, value: parentPark.name ?? "unknown".localizedFirstCapitalized, iconColor: .red)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.customBackgroundComponent)
                .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
        )
    }
    
    private var sectionActivites: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("activities".localizedFirstCapitalized)
                    .font(.headline)
                Spacer()
                
                Button {
                    dismiss()
                    createActivityVM.selectedInfrastructure = infrastructure
                    createActivityVM.selectedSport = infrastructure.sports[0] // the first, too bad if football
                    appVM.selectedTab = .create
                } label: {
                    Label("create_activity".localizedFirstCapitalized, systemImage: "plus.square")
                        .font(.system(size: 14))
                }
            }
            
            if isLoading {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("loading_activities".localizedFirstCapitalized)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else if vm.activitiesForInfrastructure(id: infrastructure.id).isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("no_activity_has_been_2".localizedFirstCapitalized)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("try_another_date_range".localizedFirstCapitalized)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.gray.opacity(0.08))
                )
            } else {
                ForEach(vm.activitiesForInfrastructure(id: infrastructure.id), id: \.id) { activite in
                    ActivityRowMap(activity: activite) {
                        onOpenActivity(activite)
                    }
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.customBackgroundComponent)
                .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
        )
    }
    
    // MARK: - Helper Views
    private func detailsRangee(icon: String, title: String, value: String, iconColor: Color = .blue) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(iconColor)
                .frame(width: 20)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                Text(value)
                    .font(.subheadline)
                    .foregroundStyle(.primary)
            }
            
            Spacer()
        }
    }
    
}

struct ActivityRowMap: View {
    let activity: Activity
    let onTap: () -> Void
    
    var body: some View {
        let (heureDebut, heureFin) = activity.formattedTimeWindow()
        let spotsLeft = max(activity.numberOfPlayers - activity.players.count, 0)
        
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: Sport.fromJSONName(activity.sport).icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background(
                        Circle()
                            .fill(Color.defaultColourPrimary)
                    )
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(activity.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                    
                    Text("\(heureDebut) - \(heureFin)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                statusBadge(for: activity.status)
            }
            
            HStack(spacing: 8) {
                Label(String(format: NSLocalizedString("spots_left_format", comment: ""), spotsLeft), systemImage: "person.2.fill")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                
                Spacer()
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.customBackgroundSecond.opacity(0.55))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.gray.opacity(0.2), lineWidth: 0.8)
                )
        )
        .contentShape(Rectangle())
        .onTapGesture { onTap() }
    }
    
    private func statusBadge(for status: ActivityState) -> some View {
        Text(status.strVal.capitalized)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(Color(status.color))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                Capsule()
                    .fill(Color(status.color).opacity(0.14))
            )
    }
}

#Preview {
    // Create mock data for preview
    let mockInfra = Infrastructure(
        id: "1",
        parkIndex: "2",
        coordinates: CLLocationCoordinate2D(latitude: 2, longitude: 2),
        sports: [.soccer]
    )
    let mockParc = Park(
        index: "2",
        name: "Central Park",
        polygon: [CLLocationCoordinate2D(latitude: 2, longitude: 2)],
        infrastructuresIDs: ["1"]
    )
    
    InfrastructureDetails(
        infra: mockInfra,
        parc: mockParc,
        selectedStartDate: .constant(Date()),
        selectedEndDate: .constant(nil),
        onOpenActivity: { _ in }
    )
    .withPreviewDependencies([.activityService])
    .environmentObject(AppVM())
    .environmentObject(DiscoverMapVM(
        locationService: PreviewDependencies.locationService,
        activityService: PreviewDependencies.activityService
    ))
}
