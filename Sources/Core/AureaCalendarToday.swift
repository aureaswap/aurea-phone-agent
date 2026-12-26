// Today's calendar plans for the morning summary
// (2026-12-26, Android CalendarToday parity).
// Read-only, on-device only: titles and start times are
// rendered in the today summary and never uploaded.
// Returns nil while calendar access is not granted, so
// the morning line stays 準備中（未接続） instead of
// showing an invented or empty plan list. An empty
// array means access is granted and today really has
// no events. Access is requested only from the explicit
// connect button in AureaAllInOneView.
import Foundation

enum AureaCalendarToday {
    struct Event: Equatable {
        let title: String
        let begin: Date
        let allDay: Bool
    }

    /// "HH:mm タイトル" / "終日 タイトル", sorted, capped.
    static func formatEvents(_ events: [Event]) -> [String] {
        let sorted = events.sorted {
            if $0.allDay != $1.allDay { return $0.allDay }
            return $0.begin < $1.begin
        }
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "ja_JP")
        fmt.dateFormat = "HH:mm"
        return sorted.prefix(10).map { e in
            let title = e.title
                .split(whereSeparator: \.isWhitespace)
                .joined(separator: " ")
            let name = title.isEmpty
                ? "（タイトルなし）" : title
            return e.allDay
                ? "終日 \(name)"
                : "\(fmt.string(from: e.begin)) \(name)"
        }
    }
}
