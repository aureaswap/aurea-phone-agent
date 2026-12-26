// Tests for AureaCalendarToday (2026-12-26): pure
// formatting only; EventKit access itself is verified
// on a real device at the next build.
import Foundation

func calAt(_ hour: Int, _ minute: Int) -> Date {
    var c = DateComponents()
    c.year = 2026; c.month = 12; c.day = 26
    c.hour = hour; c.minute = minute
    return Calendar.current.date(from: c)!
}

expectEqual(
    AureaCalendarToday.formatEvents([
        .init(title: "会議", begin: calAt(10, 0),
              allDay: false),
        .init(title: "休み", begin: calAt(0, 0),
              allDay: true),
        .init(title: "朝会", begin: calAt(9, 30),
              allDay: false),
    ]),
    ["終日 休み", "09:30 朝会", "10:00 会議"])

expectEqual(
    AureaCalendarToday.formatEvents([]).count, 0)
expect(
    AureaCalendarToday.formatEvents([
        .init(title: "", begin: calAt(8, 0),
              allDay: false),
    ])[0].contains("タイトルなし"))

let withPlans = AureaMorningHelpers.localInput(
    noticesUnread: 3, approvalWaiting: 1,
    plans: ["10:00 会議"])
expectEqual(
    AureaMorningHelpers.connectedCount(withPlans), 3)
expect(
    AureaMorningHelpers.morningLines(withPlans)[0]
        .contains("10:00 会議"))
