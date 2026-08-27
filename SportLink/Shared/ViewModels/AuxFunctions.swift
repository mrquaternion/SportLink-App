//
//  AuxFunctions.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-07-10.
//

import Foundation
import MapKit

func distanceBetweenCoordinates(position1: CLLocationCoordinate2D, position2: CLLocationCoordinate2D) -> Double {
    // In KM
    let distance_in_meters = MKMapPoint(position1).distance(to: MKMapPoint(position2))
    return distance_in_meters / 1_000.0
}

func formatDistance(_ distanceInKilometers: Double) -> String {
    switch UserDefaults.standard.distanceUnit {
    case .kilometers:
        return String(format: "%.1f km", distanceInKilometers)
    case .miles:
        return String(format: "%.1f mi", distanceInKilometers * 0.621371)
    }
}

enum DateFormatStyle {
    case full
    case withoutDayOfMonth
}

private func relativeDayLabel(for date: Date, calendar: Calendar) -> String? {
    if calendar.isDateInToday(date) { return "today".localizedFirstCapitalized }
    if calendar.isDateInTomorrow(date) { return "tomorrow".localizedFirstCapitalized }
    if calendar.isDateInYesterday(date) { return "yesterday".localizedFirstCapitalized }
    return nil
}

func formattedDate(_ date: Date, style: DateFormatStyle) -> String {
    let calendar = Calendar.current
    
    if let relative = relativeDayLabel(for: date, calendar: calendar) {
        return relative
    }
    
    switch style {
    case .full:
        return "\(DateFormatter.weekday.string(from: date)), \(DateFormatter.monthDay.string(from: date))"
        
    case .withoutDayOfMonth:
        return DateFormatter.monthDayShort.string(from: date)
    }
}

func formattedDateExtended(_ date: Date, style: DateFormatStyle) -> String {
    let time = date.formatted(
        .dateTime
            .hour(.defaultDigits(amPM: .abbreviated))
            .minute(.twoDigits)
    )
    
    return formattedDate(date, style: style) + " at \(time)"
}

private extension DateFormatter {
    static var appLocale: Locale {
        Locale(identifier: Locale.preferredLanguages.first ?? Locale.current.identifier)
    }
    
    static let weekday: DateFormatter = {
        let f = DateFormatter()
        f.locale = appLocale
        f.dateFormat = "EEEE"
        return f
    }()
    
    static let weekdayShort: DateFormatter = {
        let f = DateFormatter()
        f.locale = appLocale
        f.dateFormat = "EEE"
        return f
    }()
    
    static let monthDay: DateFormatter = {
        let f = DateFormatter()
        f.locale = appLocale
        f.dateFormat = "MMMM d"
        return f
    }()
    
    static let monthDayShort: DateFormatter = {
        let f = DateFormatter()
        f.locale = appLocale
        f.dateFormat = "MMM d"
        return f
    }()
}
