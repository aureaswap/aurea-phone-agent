// EventKit access for AureaCalendarToday (2026-12-26).
// Kept in Device/ so Core stays macOS-buildable for
// Scripts/test.sh. Read-only; titles never leave the
// iPhone. Access is requested only from the explicit
// connect button in AureaAllInOneView.
import Foundation
#if canImport(EventKit)
import EventKit
#endif

extension AureaCalendarToday {
    #if canImport(EventKit)
    static var hasAccess: Bool {
        let status = EKEventStore
            .authorizationStatus(for: .event)
        if #available(iOS 17.0, *) {
            return status == .fullAccess
        }
        return status == .authorized
    }

    /// Ask once from the connect button; completion on
    /// the main queue with the granted result.
    static func requestAccess(
        completion: @escaping (Bool) -> Void
    ) {
        let store = EKEventStore()
        let done: (Bool, Error?) -> Void = { granted, _ in
            DispatchQueue.main.async {
                completion(granted)
            }
        }
        if #available(iOS 17.0, *) {
            store.requestFullAccessToEvents(
                completion: done)
        } else {
            store.requestAccess(to: .event,
                                completion: done)
        }
    }

    /// Today's plans, or nil when unconnected.
    static func todayPlans(now: Date = Date())
        -> [String]? {
        guard hasAccess else { return nil }
        let store = EKEventStore()
        let cal = Calendar.current
        let start = cal.startOfDay(for: now)
        guard let end = cal.date(
            byAdding: .day, value: 1, to: start)
        else { return nil }
        let predicate = store.predicateForEvents(
            withStart: start, end: end, calendars: nil)
        let events = store.events(matching: predicate)
            .map {
                Event(title: $0.title ?? "",
                      begin: $0.startDate,
                      allDay: $0.isAllDay)
            }
        return formatEvents(events)
    }
    #else
    static var hasAccess: Bool { false }
    static func requestAccess(
        completion: @escaping (Bool) -> Void
    ) { completion(false) }
    static func todayPlans(now: Date = Date())
        -> [String]? { nil }
    #endif
}
