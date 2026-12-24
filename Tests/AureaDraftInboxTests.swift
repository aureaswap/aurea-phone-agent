// Tests for AureaDraftInbox / AureaSpeechReading.
// Same expect style as Tests/AureaAgentNextTests.swift;
// run via Scripts/test.sh.
import Foundation

let inbox1 = AureaDraftInbox.add(
    items: [], kind: .sms, title: "返信",
    body: "了解しました", emergencyStopped: false,
    nowMs: 1000) ?? []
expectEqual(inbox1.count, 1)
expect(AureaDraftInbox.summary(inbox1).contains("承認待ち1件"))
expect(AureaDraftInbox.add(
    items: [], kind: .other, title: "x",
    body: "password: abc", emergencyStopped: false,
    nowMs: 1) == nil)
expect(AureaDraftInbox.add(
    items: [], kind: .other, title: "x",
    body: "hello", emergencyStopped: true,
    nowMs: 1) == nil)
expect(AureaDraftInbox.add(
    items: [], kind: .other, title: "x",
    body: "  ", emergencyStopped: false, nowMs: 1) == nil)

let approved = AureaDraftInbox.decide(
    items: inbox1, id: 1000, approve: true,
    emergencyStopped: false)
expectEqual(approved.first?.state, .approved)
expectEqual(AureaDraftInbox.decide(
    items: approved, id: 1000, approve: false,
    emergencyStopped: false).first?.state, .approved)
expectEqual(AureaDraftInbox.expire(
    items: inbox1,
    nowMs: AureaDraftInbox.expiryMs + 1001).first?.state,
    .expired)
expectEqual(AureaDraftInbox.expire(
    items: inbox1, nowMs: 2000).first?.state, .waiting)
expectEqual(
    AureaDraftInbox.decode(AureaDraftInbox.encode(inbox1)),
    inbox1)
expect(AureaDraftInbox.decode(nil).isEmpty)
expect(AureaDraftInbox.decode("garbage").isEmpty)
expect(AureaDraftInbox.lines([]).contains("まだありません"))
expectEqual(
    AureaDraftInbox.latestWaiting(inbox1)?.id, 1000)

expectEqual(AureaSpeechReading.normalize("AUREAです"),
            "オーリアです")
expectEqual(AureaSpeechReading.normalize("あうれあです"),
            "オーリアです")
expectEqual(AureaSpeechReading.normalize("VertとAUR"),
            "ヴェルトとエーユーアール")
expectEqual(AureaSpeechReading.normalize("ヴェルド"),
            "ヴェルト")
expectEqual(AureaSpeechReading.normalize("AIで50%"),
            "エーアイで50パーセント")
expect(!AureaSpeechReading.normalize(
    "見て https://example.com/x").contains("http"))
expect(!AureaSpeechReading.normalize(
    "電話 090-1234-5678").contains("090"))
expectEqual(AureaSpeechReading.normalize("## 見出し"),
            "見出し")

// Build 103: approved hand-off to the user's own app.
let handoffWaiting = AureaDraftInbox.add(
    items: [], kind: .sms, title: "返信",
    body: "了解しました & ありがとう",
    emergencyStopped: false, nowMs: 7000) ?? []
expect(!AureaDraftInbox.canHandoff(
    handoffWaiting[0], emergencyStopped: false))
let handoffApproved = AureaDraftInbox.decide(
    items: handoffWaiting, id: 7000, approve: true,
    emergencyStopped: false)
expect(AureaDraftInbox.canHandoff(
    handoffApproved[0], emergencyStopped: false))
expect(!AureaDraftInbox.canHandoff(
    handoffApproved[0], emergencyStopped: true))
expectEqual(AureaDraftInbox.handoff(handoffApproved[0]),
            .messagesComposer)
let smsURL = AureaDraftInbox.messagesURL(
    handoffApproved[0], emergencyStopped: false)
expect(smsURL != nil)
expect(smsURL?.absoluteString.hasPrefix("sms:&body=")
    ?? false)
expect(!(smsURL?.absoluteString.contains("& ありがとう")
    ?? true))
expect(AureaDraftInbox.messagesURL(
    handoffApproved[0], emergencyStopped: true) == nil)
let lifeApproved = AureaDraftInbox.decide(
    items: AureaDraftInbox.add(
        items: [], kind: .life, title: "予約",
        body: "下書き本文", emergencyStopped: false,
        nowMs: 8000) ?? [],
    id: 8000, approve: true, emergencyStopped: false)
expectEqual(AureaDraftInbox.handoff(lifeApproved[0]),
            .shareSheet)
expect(AureaDraftInbox.messagesURL(
    lifeApproved[0], emergencyStopped: false) == nil)
expect(!AureaDraftInbox.title.contains("送信は準備中"))
