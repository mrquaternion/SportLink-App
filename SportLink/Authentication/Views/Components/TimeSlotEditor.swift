//
//  TimeSlotEditor.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-11-13.
//

import SwiftUI

struct TimeSlotEditor: View {
    let day: DayOfWeek
    @Binding var slot: TimeSlot
    let onSave: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Text("set time for \(day.localizedName)".localizedFirstCapitalized).font(.headline)
            DatePicker("start".localizedFirstCapitalized, selection: $slot.start, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel)
            DatePicker("end".localizedFirstCapitalized, selection: $slot.end, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel)
            Divider()
            HStack {
                Button("cancel".localizedFirstCapitalized) { onSave() }
                    .frame(maxWidth: .infinity)
                Divider()
                Button("ok_2".localizedFirstCapitalized) { onSave() }
                    .frame(maxWidth: .infinity)
            }
            .padding(.vertical)
        }
    }
}

