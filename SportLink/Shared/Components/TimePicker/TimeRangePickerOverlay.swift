//
//  TimeRangePickerOverlay.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-27.
//

import SwiftUI

struct TimeRangePickerOverlay: View {
    @Binding var isPresented: Bool

    @Binding var start: Date
    @Binding var end: Date

    let minSlotGap: TimeInterval
    let minTime: Date
    let maxTime: Date
    let maxStart: Date

    var onConfirm: (_ start: Date, _ end: Date) -> Void

    var body: some View {
        ModalOverlayContainer(isPresented: Binding(
            get: { isPresented },
            set: { if !$0 { isPresented = false } }
        )) {
            VStack(spacing: 0) {

                // MARK: - Bindings with safety logic

                let startBinding = Binding<Date>(
                    get: { start },
                    set: { newVal in
                        let s = AvailabilityTimeHelper.clamp(newVal, to: minTime...maxStart)
                        start = s

                        let minEnd = s.addingTimeInterval(minSlotGap)
                        if end < minEnd { end = minEnd }
                        if end > maxTime { end = maxTime }

                        if end <= start {
                            start = maxStart
                            end = maxTime
                        }
                    }
                )

                let endBinding = Binding<Date>(
                    get: { end },
                    set: { end = $0 }
                )

                // MARK: - UI

                VStack(spacing: 20) {

                    VStack {
                        Text("start_time".localizedFirstCapitalized)
                            .font(.title3)
                            .fontWeight(.semibold)

                        DatePicker(
                            "",
                            selection: startBinding,
                            in: minTime...maxTime,
                            displayedComponents: .hourAndMinute
                        )
                        .datePickerStyle(.wheel)
                        .onAppear {
                            UIDatePicker.appearance().minuteInterval = 15
                        }
                        .labelsHidden()
                    }

                    VStack {
                        Text("end_time".localizedFirstCapitalized)
                            .font(.title3)
                            .fontWeight(.semibold)

                        DatePicker(
                            "",
                            selection: endBinding,
                            in: max(startBinding.wrappedValue.addingTimeInterval(minSlotGap), minTime)...maxTime,
                            displayedComponents: .hourAndMinute
                        )
                        .datePickerStyle(.wheel)
                        .labelsHidden()
                    }
                }
                .padding([.top, .leading, .trailing], 30)
                .padding(.bottom, 10)

                Divider()

                // MARK: - Buttons

                HStack(spacing: 0) {

                    Button("close".localizedFirstCapitalized) {
                        withAnimation(.none) { isPresented = false }
                    }
                    .frame(maxWidth: .infinity, maxHeight: 60)
                    .foregroundColor(.primary)
                    .fontWeight(.semibold)

                    Divider().frame(width: 1, height: 60)

                    Button("ok_2".localizedFirstCapitalized) {
                        var finalEnd = end
                        if finalEnd < start.addingTimeInterval(minSlotGap) {
                            finalEnd = start.addingTimeInterval(minSlotGap)
                        }

                        onConfirm(start, finalEnd)

                        withAnimation(.none) { isPresented = false }
                    }
                    .frame(maxWidth: .infinity, maxHeight: 60)
                    .foregroundColor(.defaultColourPrimary)
                    .fontWeight(.semibold)
                }
            }
            .frame(width: 300)
            .transition(.identity)
            .background(.customBackground)
        }
    }
}
