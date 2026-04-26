//
//  CalendarManager.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-07.
//

import EventKit

final class CalendarManager {
    private let store = EKEventStore()
    
    func addToCalendar(for aid: String, title: String, startDate: Date, endDate: Date, location: LocationSnapshot) async {
        let parkAddress = await PoiSearchVM().parkLocalAddress(for: location.parkId)
        let fallbackAddress = location.parkName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "\(location.latitude), \(location.longitude)"
            : location.parkName
        let eventLocation = parkAddress ?? fallbackAddress

        if parkAddress == nil {
            print("Couldn't find the park address. Falling back to park name/coordinates.")
        }

        do {
            try await commitEvent(for: aid, title: title, startDate: startDate, endDate: endDate, location: eventLocation)
        } catch CalendarError.permissionDenied {
            print("Permission was denied; thus, no event could be added to the calendar.")
        } catch {
            print("Event couldn't be saved.")
        }
    }
    
    private func commitEvent(for aid: String, title: String, startDate: Date, endDate: Date, location: String) async throws {
        let granted = try await store.requestWriteOnlyAccessToEvents()
        guard granted else {
            throw CalendarError.permissionDenied
        }
        
        // create event
        let event = EKEvent(eventStore: store)
        event.calendar = store.defaultCalendarForNewEvents
        event.title = title
        event.startDate = startDate
        event.endDate = endDate
        event.timeZone = TimeZone(identifier: "America/Montreal")
        event.location = location
        event.url = URL(string: "sportlink://events/\(aid)")
        event.notes = "Open SportLink to view details / chat."
        event.addAlarm(EKAlarm(relativeOffset: -60 * 60))
        
        // save
        try store.save(event, span: .thisEvent, commit: true)
        
        // save the state
        let savedEventID = event.eventIdentifier
        UserDefaults.standard.set(savedEventID, forKey: aid)
    }
}

enum CalendarError: Error {
    case permissionDenied
}
