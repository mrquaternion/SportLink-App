import SwiftUI

struct TimePickerOverlay: View {
    // Inputs
    let day: Date
    let minTime: Date
    let maxTime: Date
    let minGap: TimeInterval

    // Temporary selections (bindings provided by parent)
    @Binding var tempStart: Date
    @Binding var tempEnd: Date

    // Callbacks
    let onClose: () -> Void
    let onConfirm: (_ start: Date, _ end: Date) -> Void
    
    private var latestStartTime: Date {
        maxTime.addingTimeInterval(-minGap)
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Pickers with constraints
            VStack(spacing: 0) {
                VStack {
                    Text("start_time".localizedFirstCapitalized)
                        .font(.title3).fontWeight(.semibold)
                    
                    DatePicker(
                        "",
                        selection: Binding<Date>(
                            get: { tempStart },
                            set: { new in
                                tempStart = new
                                // Ensure end >= start + minGap
                                if tempEnd < new.addingTimeInterval(minGap) {
                                    tempEnd = new.addingTimeInterval(minGap)
                                }
                                if tempEnd > maxTime {
                                    tempEnd = maxTime
                                }
                            }
                        ),
                        in: minTime...latestStartTime,
                        displayedComponents: .hourAndMinute
                    )
                    .datePickerStyle(.wheel)
                }
                
                VStack(spacing: 0) {
                    Text("end_time_2".localizedFirstCapitalized)
                        .font(.title3).fontWeight(.semibold)
                    
                    DatePicker(
                        "",
                        selection: $tempEnd,
                        in: max(tempStart.addingTimeInterval(minGap), minTime)...maxTime,
                        displayedComponents: .hourAndMinute
                    )
                    .datePickerStyle(.wheel)
                }
            }
            .padding([.top, .leading, .trailing], 30)
            .padding(.bottom, 10)

            // Action bar (parent provides a compatible view)
            ModalActionBar(
                onClose: onClose,
                onOK: {
                    let start = tempStart
                    var end = tempEnd
                    // enforce minimum gap on confirm
                    end = max(end, start.addingTimeInterval(minGap))
                    end = min(end, maxTime)
                    onConfirm(start, end)
                }
            )
        }
        .frame(width: 300)
    }
}

#Preview {
    @Previewable @State var start = Calendar.current.date(bySettingHour: 10, minute: 0, second: 0, of: .now)!
    @Previewable @State var end = Calendar.current.date(bySettingHour: 11, minute: 0, second: 0, of: .now)!
    let day = Calendar.current.startOfDay(for: .now)
    let min = day
    let max = Calendar.current.date(byAdding: DateComponents(day: 1, minute: -1), to: day)!

    return TimePickerOverlay(
        day: day,
        minTime: min,
        maxTime: max,
        minGap: 15 * 60,
        tempStart: $start,
        tempEnd: $end,
        onClose: {},
        onConfirm: { _, _ in }
    )
}
