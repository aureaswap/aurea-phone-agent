import Foundation

// Build 121: phone backend storage wiring (pure
// logic). No network, no real save here.

expectEqual(AureaPhoneBackend.Kind.allCases.count, 3)
expectEqual(AureaPhoneBackend.Kind.inbox.rawValue,
            "agent-inbox")
expectEqual(AureaPhoneBackend.Kind.notifications.rawValue,
            "agent-notifications")
expectEqual(AureaPhoneBackend.Kind.schedule.rawValue,
            "agent-schedule")
expectEqual(AureaPhoneBackend.Kind.inbox.states.first,
            "waiting_user")
expectEqual(AureaPhoneBackend.Kind.notifications.states,
            ["unread", "read"])
expectEqual(AureaPhoneBackend.Kind.schedule.states.first,
            "planned")
expectEqual(AureaPhoneBackend.stateLabel("waiting_user"),
            "あなたの入力待ち")
expectEqual(AureaPhoneBackend.stateLabel("unread"), "未読")
expectEqual(AureaPhoneBackend.stateLabel("planned"), "予定")
expect(AureaPhoneBackend.preparingNote.contains("準備中"))
expect(AureaPhoneBackend.preparingNote
    .contains("実行は始まりません"))

// Consent gate: no consent or empty title sends nothing.
expect(AureaPhoneBackend.saveBody(
    kind: .inbox, title: "確認して", body: "",
    consent: false) == nil)
expect(AureaPhoneBackend.saveBody(
    kind: .inbox, title: "  ", body: "",
    consent: true) == nil)
let saveBody = AureaPhoneBackend.saveBody(
    kind: .schedule, title: "毎朝の見張り",
    body: "価格を確認", consent: true)
expect(saveBody != nil)
expectEqual(saveBody?["consent"] as? Bool, true)
expectEqual(saveBody?["state"] as? String, "planned")
expectEqual(saveBody?["title"] as? String, "毎朝の見張り")

// List parsing drops malformed rows, invents nothing.
let parsed = AureaPhoneBackend.items(from: [
    "ok": true,
    "items": [
        ["created_at": "2026-12-28T00:00:00Z",
         "title": "入力待ち1", "body": "本文",
         "state": "waiting_user", "due_at": NSNull()],
        ["title": ""],
        ["body": "タイトルなし"],
    ] as [[String: Any]],
])
expectEqual(parsed.count, 1)
expectEqual(parsed.first?.title, "入力待ち1")
expectEqual(parsed.first?.state, "waiting_user")
expectEqual(AureaPhoneBackend.items(from: [:]).count, 0)

// Error mapping stays honest about sign-in.
expect(AureaPhoneBackend.errorLine(["ok": true]) == nil)
expectEqual(
    AureaPhoneBackend.errorLine(
        ["ok": false, "error": "not_signed_in"]),
    AureaPhoneBackend.signedOutLine)
expect(AureaPhoneBackend.errorLine(
    ["ok": false, "error": "network"]) != nil)

// Receipts round-trip on-device only.
let receipts = [AureaPhoneBackend.receiptKey(
    kind: .inbox, title: "入力待ち1"): "AUR-AI-TEST"]
expectEqual(
    AureaPhoneBackend.decodeReceipts(
        AureaPhoneBackend.encodeReceipts(receipts)),
    receipts)
expectEqual(
    AureaPhoneBackend.decodeReceipts(nil).count, 0)
expectEqual(
    AureaPhoneBackend.decodeReceipts(Data([0x00])).count, 0)
