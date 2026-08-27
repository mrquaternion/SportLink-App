//
//  InfrastructureSheetDetails.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-03-28.
//

import SwiftUI
import MapKit

struct InfrastructureSheetDetails: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var appVM: AppData
    @EnvironmentObject var createActivityVM: CreateActivityVM
    @EnvironmentObject var viewModel: SupabaseMapVM
    
    @State var isLoading = true
    @State private var showMapOpeningConfirmation = false
    @State private var mapItem: MKMapItem?
    
    var infrastructure: SupabaseInfrastructure
    var parentPark: SupabasePark
    @Binding var selectedStartDate: Date
    @Binding var selectedEndDate: Date?
    @Binding var didActivateActivityDetailsView: Bool
    let onOpenActivity: (Activity) -> Void
    
    init(infra: SupabaseInfrastructure, parc: SupabasePark, selectedStartDate: Binding<Date>, selectedEndDate: Binding<Date?>, didActivateActivityDetailsView: Binding<Bool>, onOpenActivity: @escaping (Activity) -> Void) {
        self.infrastructure = infra
        self.parentPark = parc
        _selectedStartDate = selectedStartDate
        _selectedEndDate = selectedEndDate
        _didActivateActivityDetailsView = didActivateActivityDetailsView
        self.onOpenActivity = onOpenActivity
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                headerSection
                activitiesSection
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 30)
        }
        .scrollIndicators(.hidden)
        .background(.customBackgroundSecond)
        .task {
            isLoading = true
            await viewModel.fetchActivitiesByInfrastructureAndDate(id: String(infrastructure.id), startDate: selectedStartDate, endDate: selectedEndDate)
            isLoading = false
        }
        .onChange(of: selectedStartDate) { _, newStart in
            Task {
                isLoading = true
                await viewModel.fetchActivitiesByInfrastructureAndDate(id: String(infrastructure.id), startDate: newStart, endDate: selectedEndDate)
                isLoading = false
            }
        }
        .onChange(of: selectedEndDate) { _, newEnd in
            Task {
                isLoading = true
                await viewModel.fetchActivitiesByInfrastructureAndDate(id: String(infrastructure.id), startDate: selectedStartDate, endDate: newEnd)
                isLoading = false
            }
        }
    }
    
    private var headerSection: some View {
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
                // sport type
                rowDetails(icon: "sportscourt", title: "sport_type".localizedFirstCapitalized, value: Sport.fromJSONName(infrastructure.sport).displayName.localizedCapitalized)
                
                // location
                rowDetails(icon: "mappin.circle.fill", title: "location".localizedFirstCapitalized, value: parentPark.name, iconColor: .red)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.customBackgroundComponent)
                .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
        )
    }
    
    private var activitiesSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("activities".localizedFirstCapitalized)
                    .font(.headline)
                
                Spacer()
                
                // create an activity directly from the infrastructure
                Button {
                    // typical workflow: we dismiss the sheet, then do injection on the create activity view model
                    // then show the create activity view
                    dismiss()
                    createActivityVM.selectedSport = Sport.fromJSONName(infrastructure.sport)
                    createActivityVM.injectSelection(park: parentPark, infrastructure: infrastructure)
                    appVM.creationMode = .activity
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
            } else if viewModel.activitiesForInfrastructure(id: String(infrastructure.id)).isEmpty {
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
                // show the organized activities to this infrastructure
                ForEach(viewModel.activitiesForInfrastructure(id: String(infrastructure.id)), id: \.id) { activite in
                    ActivityRowMap(activity: activite, didActivateActivityDetailsView: $didActivateActivityDetailsView) {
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
    
    private func rowDetails(icon: String, title: String, value: String, iconColor: Color = .blue) -> some View {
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
    @Binding var didActivateActivityDetailsView: Bool
    let onTap: () -> Void
    
    @State private var isPressed = false
    @State private var didReleaseInside = false
    
    var body: some View {
        let (heureDebut, heureFin) = activity.formattedTimeWindow()
        let spotsLeft = max(activity.numberOfPlayers - activity.players.count, 0)
        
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
                    onTap()
                }
            }
        ) {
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
            .onChange(of: didActivateActivityDetailsView) { _, newValue in
                if !newValue { isPressed = false }  // reset when you come back
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isPressed ? Color(.systemGray4) : .customBackgroundComponent)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.gray.opacity(0.2), lineWidth: 0.8)
                )
        )
        .contentShape(Rectangle())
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
    @Previewable @State var didActivateActivityDetailsView = false
    ActivityRowMap(activity: Activity.mockSamples[0], didActivateActivityDetailsView: $didActivateActivityDetailsView, onTap: {})
}
