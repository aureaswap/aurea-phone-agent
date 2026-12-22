// Tests for AureaChatUx (build 30). Same expect style as
// Tests/AureaPhonePlusTests.swift; run via Scripts/test.sh.
import Foundation

// Typing / read
expectEqual(AureaChatUx.readState(replyReceived: false), .sent)
expectEqual(AureaChatUx.readState(replyReceived: true), .read)
expectEqual(AureaChatUx.readLabel(.read), "既読")

// Quote: capped, single line; old operation never re-runs
expect(AureaChatUx.quotePreview("a\nb").contains("\n") == false)
expectEqual(
    AureaChatUx.intent(newText: "こんにちは", quote: "削除して"),
    .conversation)

// Reaction toggle
expectEqual(AureaChatUx.toggledReaction(current: nil, tapped: "👍"), "👍")
expect(AureaChatUx.toggledReaction(current: "👍", tapped: "👍") == nil)
expectEqual(
    AureaChatUx.toggledReaction(current: "👍", tapped: "x"), "👍")

// Voice memo
expect(AureaChatUx.shouldSaveVoiceMemo(seconds: 0.5) == false)
expect(AureaChatUx.shouldSaveVoiceMemo(seconds: 2.0))

// Shared space
expectEqual(AureaSharedSpace.defaultScope, .freeTimeOnly)
expect(AureaSharedSpace.canPropose(text: "来週会いたい", approved: true))
expect(AureaSharedSpace.canPropose(text: "パスワードはこれ", approved: true) == false)
expect(AureaSharedSpace.canPropose(text: "来週会いたい", approved: false) == false)

// Phone-PC link
expect(AureaPhonePcLink.needsApproval(category: "送信"))
expect(AureaPhonePcLink.canExecute(
    category: "送信", approved: false, emergencyStopped: false) == false)
expect(AureaPhonePcLink.canExecute(
    category: "送信", approved: true, emergencyStopped: false))
expect(AureaPhonePcLink.canExecute(
    category: "送信", approved: true, emergencyStopped: true) == false)

// Quote: secret masked, capped at 80, new operation still routes
expect(!AureaChatUx.quotePreview("password=hunter2secret")
    .contains("hunter2secret"))
expectEqual(AureaChatUx.quotePreview(
    String(repeating: "あ", count: 100)).count, 80)
expectEqual(
    AureaChatUx.intent(newText: "メモを開いて", quote: "こんにちは"),
    .operation)
expectEqual(AureaChatUx.readLabel(.sent), "送信済み")
expectEqual(AureaChatUx.typingLabel, "ヴェルトが入力中...")

// Reaction: switching replaces, unknown tap keeps current
expectEqual(
    AureaChatUx.toggledReaction(current: "👍", tapped: "❤️"), "❤️")

// Voice memo boundary: exactly the minimum saves
expect(AureaChatUx.shouldSaveVoiceMemo(
    seconds: AureaChatUx.voiceMemoMinSeconds))

// Shared space: secret words block even when approved
expect(AureaSharedSpace.canPropose(
    text: "seed phrase is here", approved: true) == false)
expectEqual(AureaSharedScope.allCases.count, 3)

// Phone-PC link: every listed category needs approval,
// emergency stop blocks even unlisted categories, notices
// are approval-waiting / ended only.
for category in ["送信", "購入", "削除", "署名", "共有"] {
    expect(AureaPhonePcLink.needsApproval(category: category),
           category)
    expect(AureaPhonePcLink.canExecute(
        category: category, approved: false,
        emergencyStopped: false) == false, category)
}
expect(AureaPhonePcLink.canExecute(
    category: "閲覧", approved: false, emergencyStopped: false))
expect(AureaPhonePcLink.canExecute(
    category: "閲覧", approved: true, emergencyStopped: true) == false)
expectEqual(AureaPhonePcLink.noticeKinds,
            ["承認待ち", "終わったとき"])

finish("AureaChatUxTests")
