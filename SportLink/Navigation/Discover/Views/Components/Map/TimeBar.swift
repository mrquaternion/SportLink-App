//
//  TimeBar.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-26.
//

import SwiftUI

struct TimeBar: View {
    @Binding var selectedStartDate: Date
    @Binding var selectedEndDate: Date?
    private let selectedColour: Color = .defaultColourSecondary
    private let inbetweenColour: Color = .defaultColourSecondary
    private let dateMin: Date
    private let dateMax: Date
    @State private var selectedWeekStart: Date
    
    private var appLocale: Locale {
        Locale(identifier: Locale.preferredLanguages.first ?? Locale.current.identifier)
    }

    init(selectedStartDate: Binding<Date>, selectedEndDate: Binding<Date?>) {
        self._selectedStartDate = selectedStartDate
        self._selectedEndDate = selectedEndDate
        let today = Calendar.current.startOfDay(for: Date())
        self.dateMin = today
        self.dateMax = Calendar.current.date(byAdding: .weekOfYear, value: 4, to: today)!
        self._selectedWeekStart = State(initialValue: TimeBar.startOfWeek(for: selectedStartDate.wrappedValue))
    }

    var body: some View {
        HStack {
            VStack(spacing: 4) {
                Text(monthTitle(for: selectedWeekStart))
                
                Divider()
                    .overlay(.primary)

                TabView(selection: $selectedWeekStart) {
                    ForEach(weekStarts, id: \.self) { weekStart in
                        HStack {
                            ForEach(weekDays(for: weekStart), id: \.self) { jour in
                                VStack(spacing: 4) {
                                    VStack(spacing: 2) {
                                        Text("\(Calendar.current.component(.day, from: jour))")
                                            .font(.headline)
                                            .frame(width: 30, height: 30, alignment: .center)
                                            .foregroundStyle(getCouleurTexte(for: jour, couleurAlt1: .white, inverted: true))
                                            .background(backgroundColor(for: jour))
                                            .clipShape(Circle())
                                        
                                        Text(weekdayShort(for: jour))
                                            .font(.caption)
                                            .foregroundStyle(getCouleurTexte(for: jour, couleurAlt1: selectedColour, inverted: true))
                                    }
                                    
                                    let isSelected = isStartDate(jour) || isEndDate(jour)
                                    Circle()
                                        .fill(isSelected ? selectedColour : Color.clear)
                                        .frame(width: 5, height: 5, alignment: .center)
                                }
                                .frame(maxWidth: .infinity)
                                .onTapGesture {
                                    if !isOutOfRange(jour) {
                                        handleSelection(for: jour)
                                    }
                                }
                                .disabled(isOutOfRange(jour))
                            }
                        }
                        .tag(weekStart)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
            }
        }
        .onAppear {
            applyNormalizedRange(start: selectedStartDate, end: selectedEndDate)
        }
        .onChange(of: selectedStartDate) { _, newValue in
            applyNormalizedRange(start: newValue, end: selectedEndDate)
        }
    
        .padding(.horizontal, 24)
        .padding(.top, 8)
        .frame(height: 115)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.thinMaterial)
                .shadow(color: .black.opacity(0.4), radius: 2, x: 0, y: 2)
        )
    }
}

extension TimeBar {
    private static func startOfWeek(for date: Date) -> Date {
        Calendar.current.dateInterval(of: .weekOfYear, for: date)?.start ?? date
    }

    private var weekStarts: [Date] {
        var weeks: [Date] = []
        var current = TimeBar.startOfWeek(for: dateMin)
        let end = TimeBar.startOfWeek(for: dateMax)

        while current <= end {
            weeks.append(current)
            guard let next = Calendar.current.date(byAdding: .weekOfYear, value: 1, to: current) else { break }
            current = next
        }

        return weeks
    }

    private func weekDays(for weekStart: Date) -> [Date] {
        (0..<7).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: weekStart) }
    }

    private func handleSelection(for date: Date) {
        let day = Calendar.current.startOfDay(for: date)
        let startDay = Calendar.current.startOfDay(for: selectedStartDate)

        if selectedEndDate != nil {
            selectedStartDate = day
            selectedEndDate = nil
            return
        }

        if Calendar.current.isDate(day, inSameDayAs: startDay) {
            return
        }

        if day < startDay {
            selectedEndDate = startDay
            selectedStartDate = day
        } else {
            selectedEndDate = day
        }
    }

    private func applyNormalizedRange(start: Date, end: Date?) {
        let normalized = normalizedRange(start: start, end: end)

        if normalized.start != selectedStartDate {
            selectedStartDate = normalized.start
        }

        if normalized.end != selectedEndDate {
            selectedEndDate = normalized.end
        }

        let weekStart = clampedWeekStart(for: normalized.start)
        if weekStart != selectedWeekStart {
            selectedWeekStart = weekStart
        }
    }

    private func normalizedRange(start: Date, end: Date?) -> (start: Date, end: Date?) {
        let clampedStart = clampedDate(start)
        let clampedEnd = end.map(clampedDate)

        if let clampedEnd = clampedEnd, clampedEnd < clampedStart {
            return (clampedEnd, clampedStart)
        }

        return (clampedStart, clampedEnd)
    }

    private func clampedDate(_ date: Date) -> Date {
        if date < dateMin { return dateMin }
        if date > dateMax { return dateMax }
        return date
    }

    private func clampedWeekStart(for date: Date) -> Date {
        let weekStart = TimeBar.startOfWeek(for: date)
        guard let first = weekStarts.first, let last = weekStarts.last else { return weekStart }
        if weekStart < first { return first }
        if weekStart > last { return last }
        return weekStart
    }

    private func isOutOfRange(_ date: Date) -> Bool {
        let day = Calendar.current.startOfDay(for: date)
        let minDay = Calendar.current.startOfDay(for: dateMin)
        let maxDay = Calendar.current.startOfDay(for: dateMax)
        return day < minDay || day > maxDay
    }

    private func isStartDate(_ date: Date) -> Bool {
        Calendar.current.isDate(date, inSameDayAs: selectedStartDate)
    }

    private func monthTitle(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = appLocale
        formatter.setLocalizedDateFormatFromTemplate("MMMM")
        return formatter.string(from: date).localizedFirstCapitalized
    }

    private func weekdayShort(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = appLocale
        formatter.setLocalizedDateFormatFromTemplate("EEE")
        return formatter.string(from: date).localizedFirstCapitalized
    }

    private func isEndDate(_ date: Date) -> Bool {
        guard let selectedEndDate else { return false }
        return Calendar.current.isDate(date, inSameDayAs: selectedEndDate)
    }

    private func isInRange(_ date: Date) -> Bool {
        guard let selectedEndDate else { return false }
        let day = Calendar.current.startOfDay(for: date)
        let startDay = Calendar.current.startOfDay(for: selectedStartDate)
        let endDay = Calendar.current.startOfDay(for: selectedEndDate)
        return day > startDay && day < endDay
    }

    private func backgroundColor(for date: Date) -> Color {
        if isStartDate(date) || isEndDate(date) {
            return selectedColour
        }
        if isInRange(date) {
            return .clear
        }
        return .clear
    }

    func getCouleurTexte(for jour: Date, couleurAlt1: Color, inverted: Bool = false) -> Color {
        if isOutOfRange(jour) {
            return .gray
        } else if isStartDate(jour) || isEndDate(jour) {
            return couleurAlt1
        } else if isInRange(jour) {
            if inverted {
                return inbetweenColour
            }
            return .white
        } else {
            return .primary
        }
    }
}

#Preview {
    VStack {
        TimeBar(
            selectedStartDate: .constant(Date()),
            selectedEndDate: .constant(Date(timeIntervalSinceNow: 100000))
        )
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(.gray)
}
