//
//  FilterButton.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-13.
//

import SwiftUI

struct FilterBox: View {
    @EnvironmentObject var vm: DiscoverListVM
    
    private let options: [(Sport?, String)] = [(nil, "All")] + Sport.allCases.map { ($0, $0.displayName.capitalized) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("sports".localizedFirstCapitalized)
                .font(.headline)
                .foregroundStyle(.primary)
            
            Divider()
                .background(.primary)
            
            VStack(alignment: .leading, spacing: 12) {
                /// Sports
                ForEach(options, id: \.1) { option in
                    let (sport, name) = option
                    let displayName = sport == nil ? "all".localizedFirstCapitalized : name
                    HStack {
                        Button {
                            vm.updateSelectedSports(name)
                        } label: {
                            HStack {
                                if let sport = sport {
                                    Image(systemName: sport.icon)
                                }
                                Text(displayName)
                                Spacer()
                                Image(systemName: vm.selectedSports.contains(name) ? "checkmark.square.fill" : "square") // Checkbox
                            }
                        }
                    }
                    .foregroundColor(.primary)
                    
                    Divider()
                }
            }
            .frame(maxWidth: .infinity)
            
            /// Start date
            DatePicker(
                "start_date".localizedFirstCapitalized,
                selection: $vm.filteredStartDate,
                in: vm.dateMin...vm.filteredEndDate,
                displayedComponents: .date
            )
            .datePickerStyle(.compact)
            .tint(.defaultColourPrimary)
            .font(.headline)
            .padding(.top, 20)
            
            /// End date
            DatePicker(
                "end_date".localizedFirstCapitalized,
                selection: $vm.filteredEndDate,
                in: vm.filteredStartDate...vm.dateMax,
                displayedComponents: .date
            )
            .datePickerStyle(.compact)
            .tint(.defaultColourPrimary)
            .font(.headline)
        }
        .padding()
        .background(.customBackgroundComponent)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct FilterButton: View {
    @Binding var showFilterOverlay: Bool
    @Binding var filteredDate: Date
    let circleDim: CGFloat = 18
    
    var body: some View {
        Button {
            UIApplication.shared.terminerEditage()
            withAnimation(.linear(duration: 0.2)) { showFilterOverlay.toggle() }
        } label: {
            Image("filter_map")
                .resizable()
                .scaledToFit()
                .frame(width: circleDim, height: circleDim)
                .foregroundStyle(.primary)
                .padding(8)
                .background(
                    Circle()
                        .strokeBorder(Color(.systemGray4), lineWidth: 1)
                        .background(.customBackground)
                )
        }
        .opacity(showFilterOverlay ? 0.2 : 1.0)
        .buttonStyle(.plain)
    }
}

struct FilterBox_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            FilterBox()
                .environmentObject(DiscoverListVM(serviceEmplacements: LocationService(), serviceActivites: ActivityService()))
                .preferredColorScheme(.light)
            
            FilterBox()
                .environmentObject(DiscoverListVM(serviceEmplacements: LocationService(), serviceActivites: ActivityService()))
                .preferredColorScheme(.dark)
        }
    }
}

#Preview {
    FilterBox()
        .environmentObject(DiscoverListVM(serviceEmplacements: LocationService(), serviceActivites: ActivityService()))
}
