import Foundation

// 位置情報共有 (準備中): who + how long, expiry,
// stop, emergency-stop gate. No delivery anywhere.

var cal = Calendar(identifier: .gregorian)
cal.timeZone = TimeZone(identifier: "Asia/Tokyo")!
let start = cal.date(from: DateComponents(
    year: 2026, month: 12, day: 25,
    hour: 21, minute: 50))!

expectEqual(
    AureaLocationShare.Duration.minutes15
        .expiry(from: start, calendar: cal)
        .timeIntervalSince(start), 15 * 60)
expectEqual(
    AureaLocationShare.Duration.hour1
        .expiry(from: start, calendar: cal)
        .timeIntervalSince(start), 60 * 60)
let todayEnd = AureaLocationShare.Duration.today
    .expiry(from: start, calendar: cal)
expectEqual(
    cal.component(.day, from: todayEnd), 26)
expectEqual(
    cal.component(.hour, from: todayEnd), 0)

expectEqual(
    AureaLocationShare.startGate(
        recipientName: "  ",
        emergencyStopped: false),
    .blockedNoRecipient)
expectEqual(
    AureaLocationShare.startGate(
        recipientName: "友達",
        emergencyStopped: true),
    .blockedEmergencyStop)
expectEqual(
    AureaLocationShare.startGate(
        recipientName: "友達",
        emergencyStopped: false),
    .readyPreparing)
expect(AureaLocationShare.gateNotice(
    .readyPreparing)
    .contains("まだ送られていません"))

let session = AureaLocationShare.makeSession(
    audience: .agent, recipientName: " 相手のAI ",
    duration: .minutes15, now: start, calendar: cal)
expectEqual(session.recipientName, "相手のAI")
expect(session.isActive(
    at: start.addingTimeInterval(14 * 60)))
expect(!session.isActive(
    at: start.addingTimeInterval(15 * 60)))
expectEqual(
    session.remainingMinutes(at: start), 15)
expect(session.statusLine(at: start)
    .contains("共有中（準備中"))
expect(session.statusLine(
    at: start.addingTimeInterval(16 * 60))
    .contains("終わっています"))

let stored = AureaLocationShare.encode(session)
expectEqual(
    AureaLocationShare.liveSession(
        stored: stored, now: start), session)
expectEqual(
    AureaLocationShare.liveSession(
        stored: stored,
        now: start.addingTimeInterval(16 * 60)),
    nil)
expectEqual(
    AureaLocationShare.liveSession(
        stored: "", now: start), nil)
expect(AureaLocationShare.peerEmptyNote
    .contains("まだ届いていません"))
expectEqual(
    AureaMenuLabels.table["locationShare"]?.count,
    16)
