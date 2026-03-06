//
//  ChoixDisponibilitesVue.swift
//  SportLink
//
//  Created by Michel Lamothe on 2025-07-24.
//

import SwiftUI

enum DayOfWeek: String, CaseIterable, Identifiable {
    case monday = "Monday",
         tuesday = "Tuesday",
         wednesday = "Wednesday",
         thursday = "Thursday",
         friday = "Friday",
         saturday = "Saturday",
         sunday = "Sunday"
    
    var id: String { rawValue }
    private var key: String { rawValue.lowercased() }
    var localizedName: String { key.localizedFirstCapitalized }
    
    var short: String {
        "\(key)_short".localizedFirstCapitalized
    }
    
    var weekIndex: Int {
        switch self {
        case .monday: return 1
        case .tuesday: return 2
        case .wednesday: return 3
        case .thursday: return 4
        case .friday: return 5
        case .saturday: return 6
        case .sunday: return 7
        }
    }
}

struct TimeSlot: Identifiable, Equatable {
    let id = UUID()
    var start: Date
    var end: Date
    
    func formatted() -> String {
        "\(start.formatted(date: .omitted, time: .shortened)) - \(end.formatted(date: .omitted, time: .shortened))"
    }
}

struct AvailabilitySelectionView: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var vm: SignupVM
    @Binding var steps: [SignUpStep]
    
    @State private var availabilities: [DayOfWeek: [TimeSlot]] = Dictionary(uniqueKeysWithValues: DayOfWeek.allCases.map { ($0, []) })
    @State private var isOverlayActive = false
    @State private var editingDay: DayOfWeek? = nil
    @State private var editingIndex: Int? = nil
    @State private var tempStart = Date()
    @State private var tempEnd = Date()
    
    private let minSlotGap: TimeInterval = 60
    
    var filled: [DayOfWeek: [TimeSlot]] {
        availabilities.filter { !$0.value.isEmpty }
    }
    
    var body: some View {
        VStack {
            header
                .padding(.bottom)
            
            ScrollView {
                AvailabilityDaysList(
                    availabilities: $availabilities,
                    isOverlayActive: $isOverlayActive,
                    editingDay: $editingDay,
                    editingIndex: $editingIndex,
                    tempStart: $tempStart,
                    tempEnd: $tempEnd,
                    minSlotGap: minSlotGap
                )
            }
            .scrollBounceBehavior(.basedOnSize)
            
            continueButton
        }
        .padding(.horizontal)
        .overlay(overlay)
        .navigationBarBackButtonHidden(true)
        .background(.customBackground)
    }
    
    @ViewBuilder
    private var header: some View {
        VStack {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "arrow.left")
                        .font(.title2)
                        .tint(.primary)
                }
                .frame(height: 30)
                .padding(.vertical)
                
                Spacer()
            }
            
            HStack {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("your_weekly_availabilities".localizedFirstCapitalized)
                            .font(.title.weight(.bold))
                        
                        Rectangle()
                            .frame(width: 130, height: 2)
                            .foregroundStyle(.defaultColourPrimary)
                    }
                    
                    Text("select_at_least_one".localizedFirstCapitalized)
                        .foregroundStyle(.secondary)
                        .font(.headline.weight(.medium))
                }
                
                Spacer()
            }
        }
    }
    
    private var overlay: some View {
        Group {
            if isOverlayActive, let jour = editingDay, let index = editingIndex {

                let (minT, maxT, maxStart) =
                    AvailabilityTimeHelper.dayBounds(minSlotGap: minSlotGap)

                TimeRangePickerOverlay(
                    isPresented: $isOverlayActive,
                    start: $tempStart,
                    end: $tempEnd,
                    minSlotGap: minSlotGap,
                    minTime: minT,
                    maxTime: maxT,
                    maxStart: maxStart
                ) { start, end in
                    var slot = availabilities[jour]![index]
                    slot.start = start
                    slot.end = end
                    availabilities[jour]![index] = slot
                }
            }
        }
    }
    
    @ViewBuilder
    private var continueButton: some View {
        RoundedFilledButton(fill: .defaultColourPrimary, isTappable: !filled.isEmpty) {
            // aucun créneau -> on ne fait rien
            guard !filled.isEmpty else { return }

            // 2) Construire le dictionnaire à donner à la VM
            let backendDict = Dictionary(
                uniqueKeysWithValues:
                    filled.map { day, slots in
                        (day.rawValue,slots.map { ($0.start, $0.end) })
                    }
            )

            vm.availabilities = backendDict
            steps.append(.profilePicture)
        } label: {
            Text("continue".localizedFirstCapitalized)
        }
    }
}

struct AvailabilitySelectionView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            AvailabilitySelectionView(vm: SignupVM(), steps: .constant([.availabilities]))
                .preferredColorScheme(.light)
            
            AvailabilitySelectionView(vm: SignupVM(), steps: .constant([.availabilities]))
                .preferredColorScheme(.dark)
        }
    }
}
