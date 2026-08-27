//
//  ProfileCalendar.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-19.
//

import SwiftUI

struct Availability {
    let id = UUID()
    var startTime: DateComponents
    var endTime: DateComponents
}

struct ProfileCalendarTemplate: View {
    let availabilities: [String: [Availability]]
    let widths: [String: CGFloat]
    let orderedDays: [String]
    
    let backgrounds: [Color]
    let showCard: Bool
    
    private let headerFont = UIFont.preferredFont(forTextStyle: .body)
    private let columnCount = DayOfWeek.allCases.count
    private let hourRangeHeight: CGFloat = 32
    private let firstColumnWidth: CGFloat = 35
    private let headerHeight: CGFloat = 80
    
    @State private var weekdayTab: DayOfWeek = .monday
    @Namespace private var weekdayNamespace
    
    init(
        availabilities: [Int: [String]],
        backgrounds: [Color] = Array(repeating: .customBackgroundComponent, count: 3),
        showCard: Bool = true
    ) {
        let daysOfWeek: [Int: DayOfWeek] =
            Dictionary(uniqueKeysWithValues: DayOfWeek.allCases.map { day in
                    (day.weekIndex, day)
                }
            )
        
        // parse the availabilities and format them as wanted
        self.availabilities = Dictionary(
            uniqueKeysWithValues: availabilities.compactMap { idx, ranges in
                let day = daysOfWeek[idx] ?? .monday
                
                let rangesFormatted: [Availability] = ranges.compactMap { range in
                    guard let (s, e) = range.parseTimeSlot() else {
                        return nil
                    }
                    
                    return Availability(
                        startTime: .time(hour: s / 60, minute: s % 60),
                        endTime: .time(hour: e / 60, minute: e % 60)
                    )
                }
                
                return (day.localizedName, rangesFormatted)
            }
        )
        
        // Store ordered days based on DayOfWeek.allCases order
        self.orderedDays = DayOfWeek.allCases.map { $0.localizedName }
        
        // calculate the width of every word (days of a week)
        var dict: [String: CGFloat] = [:]
        var max: CGFloat = 0

        for word in DayOfWeek.allCases.map({ $0.localizedName }) {
            let w = textWidth(word, font: headerFont)
            dict[word] = w
            max = Swift.max(max, w)
        }

        self.widths = dict
        
        self.backgrounds = backgrounds
        self.showCard = showCard
    }
    
    var body: some View {
        if showCard {
            calendarBody
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .shadow(color: .black.opacity(0.15), radius: 2)
        } else {
            calendarBody
        }
    }
    
    @ViewBuilder
    private var calendarBody: some View {
        VStack(spacing: 0) {
            // header with weekdays bubbles
            header
            
            HStack(spacing: 0) {
                // time column
                timeColumn
                
                // hourly separators and slots
                separatorsAndSlots
            }
            .frame(height: ((23 - 6) * hourRangeHeight) + 50)
        }
        .onChange(of: weekdayTab) { _, _ in
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }
    
    private var header: some View {
        VStack(spacing: 16) {
            ScrollViewReader { value in
                ScrollView(.horizontal) {
                    HStack(spacing: 10) {
                        ForEach(DayOfWeek.allCases) { day in
                            Button {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                                    self.weekdayTab = day
                                }
                            } label: {
                                let isOn = self.weekdayTab == day
                                weekdayLayout(day.short, isOn: isOn)
                                    .foregroundStyle(isOn ? .white : .primary)
                            }
                            .id(day)
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .scrollIndicators(.hidden)
                .onChange(of: weekdayTab) { _, newValue in
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                        value.scrollTo(newValue, anchor: .center)
                    }
                }
            }
            
            Rectangle()
                .fill(.tertiary)
                .frame(height: 2)
        }
        .frame(height: headerHeight)
    }
    
    private var timeColumn: some View {
        ZStack(alignment: .trailing) {
            Color(backgrounds[2])
            
            VStack(spacing: 0) {
                ForEach(6..<23) { hour in
                    Text("\(hour)")
                        .frame(height: hourRangeHeight)
                }
            }
            .font(.subheadline)
        }
        .frame(width: firstColumnWidth)
    }
    
    private var separatorsAndSlots: some View {
        ZStack {
            Color(backgrounds[1])
            
            TabView(selection: $weekdayTab) {
                ForEach(DayOfWeek.allCases) { day in
                    WeekdayTabView(
                        day: day,
                        hourRangeHeight: hourRangeHeight,
                        availabilities: availabilities,
                        widths: widths
                    )
                    .tag(day)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
        }
    }
    
    private func weekdayLayout(_ shortname: String, isOn: Bool) -> some View {
        ZStack {
            if isOn {
                Circle()
                    .fill(.defaultColourPrimary)
                    .matchedGeometryEffect(
                        id: "weekdaySelection",
                        in: weekdayNamespace
                    )
            }

            Text(shortname)
                .font(.headline)
                .foregroundStyle(isOn ? .white : .primary)
        }
        .frame(width: 48, height: 48)
    }
}

struct WeekdayTabView: View {
    let day: DayOfWeek
    let hourRangeHeight: CGFloat
    let availabilities: [String: [Availability]]
    let widths: [String: CGFloat]
    
    var body: some View {
        ZStack(alignment: .top) {
            VStack(spacing: 0) {
                ForEach(6..<23) { hour in
                    Color.gray
                        .frame(height: 1)
                        .frame(height: hourRangeHeight)
                }
            }
            
            ForEach(availabilities[day.localizedName] ?? [], id: \.id) { slot in
                slotCell(widths[day.localizedName] ?? 100, slot: slot)
            }
        }
        .padding(.leading, 12)
        .padding(.trailing, 20)
    }
    
    @ViewBuilder
    private func slotCell(_ dayWidth: CGFloat, slot: Availability) -> some View {
        if
            let startHour = slot.startTime.hour,
            let endHour = slot.endTime.hour,
            let startMinute = slot.startTime.minute,
            let endMinute = slot.endTime.minute
        {
            let startTime = Double(startHour) + Double(startMinute) / 60.0
            let endTime = Double(endHour) + Double(endMinute) / 60.0
            
            let duration = endTime - startTime
            let height = CGFloat(duration) * hourRangeHeight
            
            let topOffset = (CGFloat(startTime) - 5.5) * hourRangeHeight

            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.defaultColourPrimary.opacity(0.5))

                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.defaultColourPrimary, lineWidth: 1)

                Text(String(format: "%02d:%02d – %02d:%02d",
                            startHour, startMinute,
                            endHour, endMinute))
                    .font(.caption.weight(.medium))
                    .padding(6)
            }
            .frame(height: height)
            .offset(y: topOffset)
            .padding(.horizontal)
        } else {
            EmptyView()
        }
    }
}

struct ProfileCalendar_Previews: PreviewProvider {
    static var previews: some View {
        let mockAvailabilities = [
            1: ["12:00-14:00", "15:00-16:00"],
            2: ["12:00-14:00", "15:00-16:00"],
            3: ["12:00-14:00", "8:00-9:00"],
            4: ["12:00-14:00", "15:00-16:00"],
            5: ["12:00-14:00", "15:00-16:00"],
            6: ["12:00-14:00", "15:00-16:00"],
            7: ["12:00-14:00", "15:00-16:00"],
        ]
        
        Group {
            ProfileCalendarTemplate(
                availabilities: mockAvailabilities,
                backgrounds: [.blue, .red, .green, .yellow]
            )
            .padding(.horizontal)
            
            ProfileCalendarTemplate(availabilities: mockAvailabilities)
                .padding(.horizontal)
                .preferredColorScheme(.dark)
            
            ProfileCalendarTemplate(availabilities: mockAvailabilities)
                .padding(.horizontal)
                .preferredColorScheme(.light)
        }
    }
}
