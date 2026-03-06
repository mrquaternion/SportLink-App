import SwiftUI

struct DatePickerOverlay: View {
    @Environment(\.colorScheme) var colourScheme
    
    @Binding var temporaryDate: Date
    let currentDate: Date
    let range: ClosedRange<Date>
    let currentStart: Date
    let currentEnd: Date
    let minGap: TimeInterval
    let onClose: () -> Void
    let onConfirm: (_ newDate: Date, _ startOnNewDate: Date, _ endOnNewDate: Date) -> Void
    
    var body: some View {
        VStack(spacing: 8) {
            Text("select_a_date".localizedFirstCapitalized)
                .font(.title2)
                .fontWeight(.semibold)
                .padding(.top, 24)
            
            DatePicker(
                "",
                selection: $temporaryDate,
                in: range,
                displayedComponents: .date
            )
            .datePickerStyle(.graphical)
            .labelsHidden()
            .accentColor((colourScheme == .light ? .defaultColourPrimary : .defaultColourSecondary))
            .scaleEffect(0.9)
        }
        
        ModalActionBar(
            onClose: {
                // reset to committed date
                temporaryDate = currentDate
                onClose()
            },
            onOK: {
                let cal = Calendar.current
                let newDate = temporaryDate
                
                // Recompose hours/minutes onto the new date
                let startHour = cal.component(.hour,   from: currentStart)
                let startMinute = cal.component(.minute, from: currentStart)
                let endHour = cal.component(.hour,   from: currentEnd)
                let endMinute = cal.component(.minute, from: currentEnd)
                
                let startOnNewDate = cal.date(bySettingHour: startHour, minute: startMinute, second: 0, of: newDate)!
                var endOnNewDate   = cal.date(bySettingHour: endHour,   minute: endMinute,   second: 0, of: newDate)!
                
                // Enforce min gap
                if endOnNewDate < startOnNewDate.addingTimeInterval(minGap) {
                    endOnNewDate = startOnNewDate.addingTimeInterval(minGap)
                }
                
                onConfirm(newDate, startOnNewDate, endOnNewDate)
            },
            unconstrained: true
        )
    }
}

#Preview {
    @Previewable @State var tempDate = Calendar.current.startOfDay(for: .now)
    
    let cal = Calendar.current
    let baseToday = cal.startOfDay(for: .now)
    let min = baseToday
    let max = cal.date(byAdding: .day, value: 30, to: baseToday)!
    
    return DatePickerOverlay(
        temporaryDate: $tempDate,
        currentDate: baseToday,
        range: min...max,
        currentStart: cal.date(byAdding: .hour, value: 10, to: baseToday)!,
        currentEnd: cal.date(byAdding: .hour, value: 11, to: baseToday)!,
        minGap: 15 * 60,
        onClose: {},
        onConfirm: { _,_,_ in }
    )
}
