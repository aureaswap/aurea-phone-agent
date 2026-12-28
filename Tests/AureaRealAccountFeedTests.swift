// Tests for AureaRealAccountFeed (2026-12-27):
// real notification parsing, honest non-zero states,
// emergency-stop write gate, device-link lines.
import Foundation

typealias Feed = AureaRealAccountFeed

// not_signed_in reply (production shape, measured
// unauthenticated 2026-12-27) -> explicit state.
expectEqual(
    Feed.parseNotificationList([
        "code": "P0001", "message": "not_signed_in",
        "http_status": 400]),
    .notSignedIn)
// Failed / malformed replies never parse as 0件.
expect(Feed.parseNotificationList(
    ["http_status": 500]) == nil)
expect(Feed.parseNotificationList(
    ["http_status": 200]) == nil)
// Loaded reply: real items + real unread.
let loaded = Feed.parseNotificationList([
    "http_status": 200, "unread": 1,
    "items": [
        ["id": "a", "kind": "info", "title": "件名",
         "body": "本文", "link": "", "read": false,
         "created_at": "2026-12-27T00:00:00Z"],
        ["id": "b", "kind": "info", "title": "件名2",
         "body": "", "link": "", "read": true,
         "created_at": "2026-12-26T00:00:00Z"],
        ["id": "", "title": "idなしは落とす"],
    ]])
if case .loaded(let unread, let items)? = loaded {
    expectEqual(unread, 1)
    expectEqual(items.count, 2)
    expectEqual(items[0].title, "件名")
} else {
    expect(false)
}
// Lines never invent a zero.
expect(Feed.feedLine(.notLoaded)
    .contains("まだ読み込んでいません"))
expect(Feed.feedLine(.notSignedIn)
    .contains("件数は表示しません"))
expect(Feed.feedLine(.failed(500))
    .contains("件数は表示しません"))
// Writes need sign-in and no emergency stop.
expect(Feed.canWrite(signedIn: true,
                     emergencyStopped: false))
expect(!Feed.canWrite(signedIn: true,
                      emergencyStopped: true))
expect(!Feed.canWrite(signedIn: false,
                      emergencyStopped: false))
// Device link: production status shape.
let device = Feed.parseScreenShareStatus([
    "http_status": 200, "status": "preparing",
    "preparing": true,
    "server_reply": "receiver_connected",
    "receiver_configured": true])
expectEqual(device.screenShareReceiverConnected, true)
let withPlan = Feed.parseTaskPlanStatus(
    ["http_status": 200, "live": true,
     "status": "live"], base: device)
expectEqual(withPlan.crossDevicePlanLive, true)
expect(Feed.deviceLine(withPlan)
    .contains("受け皿：接続済み"))
expect(Feed.deviceLine(withPlan).contains("準備中"))
expect(Feed.deviceLine(nil)
    .contains("まだ確認していません"))
