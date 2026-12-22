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

// Build 32 typing: on after send, off on reply / cancel
expectEqual(AureaChatUx.typingPhase(
    sent: true, replyReceived: false, cancelled: false), .waiting)
expect(AureaChatUx.showsTyping(.waiting))
expectEqual(AureaChatUx.typingPhase(
    sent: true, replyReceived: true, cancelled: false), .idle)
expectEqual(AureaChatUx.typingPhase(
    sent: true, replyReceived: false, cancelled: true), .idle)
expectEqual(AureaChatUx.typingPhase(
    sent: false, replyReceived: false, cancelled: false), .idle)
expect(!AureaChatUx.showsTyping(.idle))

// Build 33 quote: label, blank guard, history builder,
// secret in the quoted text stays masked in history too
expectEqual(AureaChatUx.quoteLabel, "引用")
expect(AureaChatUx.canQuote("やあ"))
expect(!AureaChatUx.canQuote("   "))
expectEqual(AureaChatUx.quoteHistoryText(
    quote: nil, newText: "やあ"), "やあ")
expect(AureaChatUx.quoteHistoryText(
    quote: "前の話", newText: "続き").contains("前の話"))
expect(!AureaChatUx.quoteHistoryText(
    quote: "api_key=abcd1234secret", newText: "続き")
    .contains("abcd1234secret"))
expectEqual(AureaChatUx.intent(
    newText: "ありがとう", quote: "全部削除して"), .conversation)

// Build 34 long-press menu: emoji only, exact set/order
expectEqual(AureaChatUx.longPressMenuItems,
            ["👍", "❤️", "😊", "🎉", "🙏"])
expectEqual(AureaChatUx.longPressMenuItems.count, 5)
expect(AureaChatUx.longPressMenuItems.allSatisfy {
    $0.count <= 2 })

// Build 35 voice memo labels: m:ss, on-device notice
expectEqual(AureaChatUx.voiceMemoDurationLabel(seconds: 5), "0:05")
expectEqual(AureaChatUx.voiceMemoDurationLabel(seconds: 65), "1:05")
expectEqual(AureaChatUx.voiceMemoDurationLabel(seconds: 600), "10:00")
expectEqual(AureaChatUx.voiceMemoDurationLabel(seconds: -3), "0:00")
expect(AureaChatUx.voiceMemoOnDeviceNotice.contains("外部へ送信しません"))
expect(AureaChatUx.voiceMemoPreparingLabel.contains("準備中"))

// Build 37 queue: order, cap, dedupe, dequeue, label
var queue: [String] = []
queue = AureaChatQueue.enqueue(queue, "一つ目")
queue = AureaChatQueue.enqueue(queue, "二つ目")
queue = AureaChatQueue.enqueue(queue, "二つ目")
expectEqual(queue, ["一つ目", "二つ目"])
expectEqual(AureaChatQueue.enqueue(queue, "  "), queue)
let dequeued = AureaChatQueue.dequeue(queue)
expectEqual(dequeued.next, "一つ目")
expectEqual(dequeued.rest, ["二つ目"])
expect(AureaChatQueue.dequeue([]).next == nil)
var full: [String] = []
for i in 1...8 { full = AureaChatQueue.enqueue(full, "m\(i)") }
expectEqual(full.count, AureaChatQueue.maxQueued)
expectEqual(AureaChatQueue.label(index: 0, item: "やあ"),
            "待ち1: やあ")

// Build 39 suggestion chips: contextual, capped, non-empty
expectEqual(AureaChatSuggestions.suggestions(
    lastReply: nil).count, 3)
expectEqual(AureaChatSuggestions.suggestions(
    lastReply: "どうしますか？").first, "はい")
expect(AureaChatSuggestions.suggestions(
    lastReply: "その機能は準備中です")
    .contains("ほかにできることは？"))
expect(AureaChatSuggestions.suggestions(
    lastReply: "緊急停止中です").contains("こんにちは"))
expect(AureaChatSuggestions.suggestions(lastReply: "了解")
    .allSatisfy { !$0.isEmpty })
expect(AureaChatSuggestions.suggestions(lastReply: "了解").count
       <= AureaChatSuggestions.maxChips)

// Build 40 pin: toggle, cap, secret mask, blank guard
expectEqual(AureaChatPin.toggled(current: nil, tapped: "大事"),
            "大事")
expect(AureaChatPin.toggled(current: "大事", tapped: "大事") == nil)
expectEqual(AureaChatPin.toggled(current: "大事", tapped: "次"),
            "次")
expectEqual(AureaChatPin.pinnedText(
    String(repeating: "あ", count: 200)).count, 120)
expect(!AureaChatPin.pinnedText("api_key=abcd1234secret")
    .contains("abcd1234secret"))
expectEqual(AureaChatPin.toggled(current: "大事", tapped: "  "),
            "大事")
expectEqual(AureaChatPin.label, "ピン留め")

finish("AureaChatUxTests")
