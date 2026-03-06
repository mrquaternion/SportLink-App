import SwiftUI

struct AvailabilityTimeHelper {
    static let startHour = 6
    static let startMinute = 0
    static let endHour = 22
    static let endMinute = 0

    static func dayBounds(minSlotGap: TimeInterval, base: Date = Date()) -> (minT: Date, maxT: Date, maxStart: Date) {
        let cal = Calendar.current
        let baseDay = cal.startOfDay(for: base)
        let minT = cal.date(bySettingHour: startHour, minute: startMinute, second: 0, of: baseDay)!
        let maxT = cal.date(bySettingHour: endHour, minute: endMinute, second: 0, of: baseDay)!
        let maxStart = maxT.addingTimeInterval(-minSlotGap)
        return (minT, maxT, maxStart)
    }

    static func clamp(_ d: Date, to range: ClosedRange<Date>) -> Date {
        min(max(d, range.lowerBound), range.upperBound)
    }

    static func defaultSlot(minSlotGap: TimeInterval, base: Date = Date()) -> TimeSlot {
        let cal = Calendar.current
        let baseDay = cal.startOfDay(for: base)
        let start = cal.date(bySettingHour: startHour, minute: startMinute, second: 0, of: baseDay)!
        var end = cal.date(bySettingHour: startHour + 1, minute: startMinute, second: 0, of: baseDay)!

        if end < start.addingTimeInterval(minSlotGap) {
            end = start.addingTimeInterval(minSlotGap)
        }

        return TimeSlot(start: start, end: end)
    }

    static func allDaySlot(base: Date = Date()) -> TimeSlot {
        let cal = Calendar.current
        let baseDay = cal.startOfDay(for: base)
        let start = cal.date(bySettingHour: startHour, minute: startMinute, second: 0, of: baseDay)!
        let end = cal.date(bySettingHour: endHour, minute: endMinute, second: 0, of: baseDay)!
        return TimeSlot(start: start, end: end)
    }

    static func isAllDay(_ slots: [TimeSlot]) -> Bool {
        guard slots.count == 1 else { return false }

        let cal = Calendar.current
        let s = slots[0].start
        let e = slots[0].end

        let sh = cal.component(.hour, from: s)
        let sm = cal.component(.minute, from: s)
        let eh = cal.component(.hour, from: e)
        let em = cal.component(.minute, from: e)

        return sh == startHour && sm == startMinute && eh == endHour && em == endMinute
    }
}

struct AvailabilityDaysList: View {
    @Binding var availabilities: [DayOfWeek: [TimeSlot]]
    @Binding var isOverlayActive: Bool
    @Binding var editingDay: DayOfWeek?
    @Binding var editingIndex: Int?
    @Binding var tempStart: Date
    @Binding var tempEnd: Date
    let minSlotGap: TimeInterval

    var body: some View {
        LazyVStack(spacing: 20) {
            ForEach(DayOfWeek.allCases) { jour in
                DailyAvailabilityRow(
                    jour: jour,
                    creneaux: availabilities[jour] ?? [],
                    toggle: { toggle(jour) },
                    ajouterCreneau: { addSlot(to: jour) },
                    editerCreneau: { index in
                        guard let slots = availabilities[jour], slots.indices.contains(index) else { return }
                        let slot = slots[index]
                        let (minT, maxT, maxStart) = AvailabilityTimeHelper.dayBounds(minSlotGap: minSlotGap)

                        var s = AvailabilityTimeHelper.clamp(slot.start, to: minT...maxStart)
                        var e = slot.end

                        // Ensure end is at least start + gap
                        let minEnd = s.addingTimeInterval(minSlotGap)
                        e = max(e, minEnd)

                        // Clamp end to maxT
                        if e > maxT { e = maxT }

                        // If still invalid, force last valid window
                        if e <= s {
                            s = maxStart
                            e = maxT
                        }

                        tempStart = s
                        tempEnd = e

                        editingDay = jour
                        editingIndex = index
                        withAnimation(.none) { isOverlayActive = true }
                    },
                    supprimerCreneau: { index in
                        deleteSlot(jour, index: index)
                    },
                    selectionnerJourneeComplete: {
                        selectAllDay(for: jour)
                    },
                    peutAjouterCreneau: !AvailabilityTimeHelper.isAllDay(availabilities[jour] ?? []),
                    nbDeSlots: availabilities[jour]?.count ?? 0
                )
            }
        }
    }

    private func toggle(_ jour: DayOfWeek) {
        if availabilities[jour]?.isEmpty ?? true {
            availabilities[jour] = [AvailabilityTimeHelper.defaultSlot(minSlotGap: minSlotGap)]
        } else {
            availabilities[jour] = []
        }
    }

    private func addSlot(to jour: DayOfWeek) {
        availabilities[jour, default: []].append(AvailabilityTimeHelper.defaultSlot(minSlotGap: minSlotGap))
    }

    private func selectAllDay(for jour: DayOfWeek) {
        availabilities[jour] = [AvailabilityTimeHelper.allDaySlot()]
    }

    private func deleteSlot(_ jour: DayOfWeek, index: Int) {
        guard var slots = availabilities[jour], slots.indices.contains(index) else { return }
        slots.remove(at: index)
        availabilities[jour] = slots
    }
}
