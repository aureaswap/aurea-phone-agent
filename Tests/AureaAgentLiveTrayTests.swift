// Tests for AureaAgentLiveTray (2026-12-27): real
// on-device tray counts/lines, work-log summary,
// browser-AI URL, quick-talk start gate line.
import Foundation

typealias Tray = AureaAgentLiveTray

// Empty tray is a real 0, said plainly.
expectEqual(Tray.waitingApprovalCount([]), 0)
expectEqual(Tray.unreadCount([]), 0)
expect(Tray.trayLine([]).contains("実トレイは0件"))
expect(!Tray.trayLine([]).contains("サンプル"))

let notices: [AureaNoticeInbox.Entry] = [
    AureaNoticeInbox.entry(
        kind: "approvalWaiting", at: 100)!,
    AureaNoticeInbox.entry(
        kind: "completed", at: 200, read: true)!,
    AureaNoticeInbox.entry(
        kind: "completed", at: 300)!,
]
expectEqual(Tray.waitingApprovalCount(notices), 1)
expectEqual(Tray.unreadCount(notices), 2)
let line = Tray.trayLine(notices)
expect(line.contains("実トレイ 3件"))
expect(line.contains("未読 2件"))
expect(line.contains("承認待ち（未読） 1件"))
expect(line.contains("実数"))
// Read approval-waiting no longer counts as waiting.
let readNotices = AureaNoticeInbox
    .markingAllRead(notices)
expectEqual(Tray.waitingApprovalCount(readNotices), 0)
expectEqual(Tray.unreadCount(readNotices), 0)
// Tray copy never claims it decides approvals.
expect(Tray.trayNote.contains("ここでは決めません"))
expect(Tray.trayNote.contains("外部へ送信しません"))

// Work log: empty real 0; latest + undo honesty.
expect(Tray.workLogLine([]).contains("実数0件"))
let wl = [
    AureaWorkLog.entry(
        kind: "pinSet", detail: "x", at: 1),
    AureaWorkLog.entry(
        kind: "memoryAdded", detail: "好物", at: 2),
]
let wlLine = Tray.workLogLine(wl)
expect(wlLine.contains("作業履歴 2件（実数）"))
expect(wlLine.contains("記憶を追加: 好物"))
expect(wlLine.contains("取り消せます"))
let wlPinOnly = [wl[0]]
expect(!Tray.workLogLine(wlPinOnly)
    .contains("取り消せます"))

// Browser AI opens the production AI page only.
expectEqual(Tray.browserAiURL,
            "https://aureaswap.com/ai")
expect(Tray.browserAiOpenLabel.contains("ブラウザ"))

// Quick talk: emergency stop blocks the start line.
expect(Tray.quickTalkStartLine(emergencyStopped: true)
    .contains("緊急停止中"))
expect(!Tray.quickTalkStartLine(emergencyStopped: false)
    .contains("緊急停止中"))
expectEqual(Tray.quickTalkStartLabel, "今すぐ話す")

finish("AureaAgentLiveTrayTests")
