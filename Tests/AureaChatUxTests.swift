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

// Build 41 search: match, case, blank, secret mask, count
let searchEntries = [
    AureaChatHistory.Entry(fromUser: true, text: "明日の天気は？"),
    AureaChatHistory.Entry(fromUser: false, text: "晴れの予報です"),
    AureaChatHistory.Entry(fromUser: false,
                           text: "api_key=abcd1234secret です"),
]
expectEqual(AureaChatSearch.hits(entries: searchEntries,
                                 query: "天気").count, 1)
expectEqual(AureaChatSearch.hits(entries: searchEntries,
                                 query: "天気").first?.index, 0)
expectEqual(AureaChatSearch.hits(entries: searchEntries,
                                 query: "  ").count, 0)
expectEqual(AureaChatSearch.hits(entries: searchEntries,
                                 query: "ない言葉").count, 0)
expect(!AureaChatSearch.hits(entries: searchEntries,
                             query: "api_key")
    .first!.preview.contains("abcd1234secret"))
expectEqual(AureaChatSearch.countLabel(query: "天気", count: 1),
            "1件見つかりました")
expectEqual(AureaChatSearch.countLabel(query: "", count: 0), "")

// Build 42 summary: counts, order, cap, secret mask, empty
let summaryLines = AureaChatSummary.lines(entries: searchEntries)
expect(summaryLines.first!.contains("3件"))
expect(summaryLines.contains { $0.hasPrefix("あなた: 明日") })
expect(!summaryLines.joined().contains("abcd1234secret"))
expectEqual(AureaChatSummary.lines(entries: []),
            [AureaChatSummary.emptyMessage])
let many = (1...10).map {
    AureaChatHistory.Entry(fromUser: $0 % 2 == 0,
                           text: "話\($0)")
}
expectEqual(AureaChatSummary.lines(entries: many).count,
            AureaChatSummary.maxLines + 1)
expect(AureaChatSummary.onDeviceNotice.contains("外部へ送信していません"))

// Build 43 approval cards: 4 categories, states, stop blocks
expectEqual(AureaPhonePcApprovalCard.cards.map(\.category),
            ["送信", "購入・支払い", "削除", "署名"])
expectEqual(AureaPhonePcApprovalCard.statusLabel(
    approved: false, emergencyStopped: false), "承認待ち")
expect(AureaPhonePcApprovalCard.statusLabel(
    approved: true, emergencyStopped: false).contains("承認済み"))
expectEqual(AureaPhonePcApprovalCard.statusLabel(
    approved: true, emergencyStopped: true),
    "緊急停止中は実行できません")
for card in AureaPhonePcApprovalCard.cards {
    expect(!AureaPhonePcApprovalCard.canExecute(
        card: card, approved: true, emergencyStopped: true),
        card.category)
    expect(!AureaPhonePcApprovalCard.canExecute(
        card: card, approved: false, emergencyStopped: false),
        card.category)
    expect(AureaPhonePcApprovalCard.canExecute(
        card: card, approved: true, emergencyStopped: false),
        card.category)
}

// Build 44 emergency clear target size
expectEqual(AureaEmergencyClearLayout.minHeight, 56.0)
expect(AureaEmergencyClearLayout.isLargeEnough(
    height: 56, widthFraction: 1.0))
expect(!AureaEmergencyClearLayout.isLargeEnough(
    height: 44, widthFraction: 1.0))
expect(!AureaEmergencyClearLayout.isLargeEnough(
    height: 56, widthFraction: 0.4))
expect(AureaEmergencyClearLayout.hint.contains("自動で再開しません"))

// Build 45 brand mark surfaces pinned
expectEqual(AureaBrandMark.launchImageName, "LaunchLogo")
expectEqual(AureaBrandMark.faceImageName, "VertFace")
expectEqual(AureaBrandMark.allSurfaces.count, 3)
expectEqual(Set(AureaBrandMark.allSurfaces).count, 3)

// Build 46 render plan + pin fast match
expectEqual(AureaChatRenderPlan.readStates(
    fromUserFlags: [true, false, true]),
    [.read, nil, .sent])
expectEqual(AureaChatRenderPlan.readStates(
    fromUserFlags: []), [])
expectEqual(AureaChatRenderPlan.readStates(
    fromUserFlags: [false, false]), [nil, nil])
expect(AureaChatPin.matches(entryText: "大事\nな話",
                            pinned: "大事 な話"))
expect(!AureaChatPin.matches(entryText: "別", pinned: "大事"))
expect(!AureaChatPin.matches(entryText: "大事", pinned: nil))

// Build 47 stale-reply gate
expect(AureaReplyGate.shouldAppend(
    generation: 3, currentGeneration: 3, cancelled: false))
expect(!AureaReplyGate.shouldAppend(
    generation: 2, currentGeneration: 3, cancelled: false))
expect(!AureaReplyGate.shouldAppend(
    generation: 3, currentGeneration: 3, cancelled: true))

// Build 48 style constants stay roomy/readable
expect(AureaChatStyle.bubbleRadius >= 18)
expect(AureaChatStyle.bubblePaddingH >= 14)
expect(AureaChatStyle.bubbleLineSpacing >= 2)
expectEqual(AureaChatStyle.minContrast, 4.5)

// Build 49 accessibility labels + tap target
expectEqual(AureaA11y.minTapTarget, 44.0)
expect(AureaA11y.bubbleLabel(mine: true, text: "やあ")
    .hasPrefix("あなた: "))
expect(AureaA11y.bubbleLabel(mine: false, text: "やあ")
    .hasPrefix("ヴェルト: "))
expect(!AureaA11y.bubbleLabel(
    mine: false, text: "api_key=abcd1234secret")
    .contains("abcd1234secret"))
expectEqual(AureaA11y.pinLabel(isPinned: true),
            "ピン留めを外す")
expect(AureaA11y.reactionLabel("👍").contains("👍"))

finish("AureaChatUxTests")
