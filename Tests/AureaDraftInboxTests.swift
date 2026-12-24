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
