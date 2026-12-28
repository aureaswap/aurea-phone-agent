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
expectEqual(AureaChatUx.typingLabel, "AUREAが入力中…")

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

// LINE-style long-press: seven emoji, exact set/order,
// more behind ＋, then 返信/コピー/選択/シェア. The emoji
// row carries no text label of any kind.
expectEqual(AureaChatUx.reactions,
            ["👍", "👎"])
expectEqual(AureaChatUx.longPressMenuItems,
            AureaChatUx.reactions)
expectEqual(AureaChatUx.longPressMenuItems.count, 2)
expectEqual(AureaChatUx.moreMenuLabel, "＋")
expect(AureaChatUx.moreReactions.isEmpty)
expect(Set(AureaChatUx.moreReactions)
    .isDisjoint(with: Set(AureaChatUx.reactions)))
expectEqual(AureaChatUx.longPressActionLabels,
            ["シェア", "コピー", "部分コピー", "返信",
             "転送", "メモ", "削除", "通報", "スクショ",
             "カレンダー", "予約", "リマインド追加",
             "メッセージ取り消し", "エージェント結成"])
expectEqual(AureaChatUx.moreEmojiAccessibilityLabel,
            "その他の絵文字")
expect(!AureaChatUx.longPressActionLabels.contains {
    $0.contains("リアクション") })
expectEqual(AureaA11y.pinLabel(isPinned: false),
            "ピン留めする")
expectEqual(
    AureaChatUx.toggledReaction(current: nil, tapped: "👎"),
    "👎")
expect(AureaChatUx.canRecall(mine: true, sentAt: nil, now: 0))
expect(!AureaChatUx.canRecall(mine: false, sentAt: nil, now: 0))
expect(!AureaChatUx.menuText("password=hunter2secret")
    .contains("hunter2secret"))
expect(AureaChatUx.longPressMenuItems.allSatisfy {
    $0.count <= 2 })

// Build 35 voice memo labels: m:ss, on-device notice
expectEqual(AureaChatUx.voiceMemoDurationLabel(seconds: 5), "0:05")
expectEqual(AureaChatUx.voiceMemoDurationLabel(seconds: 65), "1:05")
expectEqual(AureaChatUx.voiceMemoDurationLabel(seconds: 600), "10:00")
expectEqual(AureaChatUx.voiceMemoDurationLabel(seconds: -3), "0:00")
expect(AureaChatUx.voiceMemoOnDeviceNotice.contains("外部へ送信しません"))
expect(!AureaChatUx.voiceMemoPreparingLabel.contains("準備中"))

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
// Build 64 pin chip labels; long-press stays emoji-only.
expectEqual(AureaChatPin.chipLabel(isPinned: false), "ピン留め")
expectEqual(AureaChatPin.chipLabel(isPinned: true), "ピン留め中")
expect(AureaChatUx.longPressMenuItems.allSatisfy {
    !$0.contains("リアクション")
})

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
expectEqual(AureaEmergencyClearLayout.minHeight, 44.0)
expect(AureaEmergencyClearLayout.isLargeEnough(
    height: 44, widthFraction: 1.0))
expect(!AureaEmergencyClearLayout.isLargeEnough(
    height: 36, widthFraction: 1.0))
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

// Build 51 offline resend queue (dedupe, cap, pop-then-send)
expectEqual(AureaOfflineQueue.enqueue([], "やあ"), ["やあ"])
expectEqual(AureaOfflineQueue.enqueue(["やあ"], "やあ"), ["やあ"])
expectEqual(AureaOfflineQueue.enqueue(["やあ"], "  "), ["やあ"])
expectEqual(AureaOfflineQueue.enqueue(
    ["1", "2", "3", "4", "5"], "6").count, 5)
expectEqual(AureaOfflineQueue.dequeue(["a", "b"]).next, "a")
expectEqual(AureaOfflineQueue.dequeue(["a", "b"]).rest, ["b"])
expect(AureaOfflineQueue.dequeue([]).next == nil)
expect(AureaOfflineQueue.label(count: 2).contains("待ち2件"))

// Build 52 attachment preview
expectEqual(AureaAttachmentPreview.kindLabel(isImage: true), "画像")
expectEqual(AureaAttachmentPreview.kindLabel(isImage: false), "ファイル")
expectEqual(AureaAttachmentPreview.sizeLabel(bytes: 512), "512B")
expectEqual(AureaAttachmentPreview.sizeLabel(bytes: 2048), "2KB")
expectEqual(AureaAttachmentPreview.sizeLabel(bytes: 3*1024*1024), "3.0MB")
expect(AureaAttachmentPreview.canSend(bytes: 1024))
expect(!AureaAttachmentPreview.canSend(
    bytes: AureaChatReply.maxAttachmentBytes + 1))
expect(AureaAttachmentPreview.cancelIsSilent)
expect(AureaAttachmentPreview.line(
    name: "a.txt", isImage: false, bytes: 10).contains("a.txt"))

// Build 53 typing/read transitions (exhaustive)
expect(AureaTypingMachine.typing(current: false, event: .sent))
expect(AureaTypingMachine.typing(current: true, event: .sent))
expect(!AureaTypingMachine.typing(
    current: true, event: .replyReceived))
expect(!AureaTypingMachine.typing(
    current: true, event: .cancelled))
expect(!AureaTypingMachine.typing(
    current: true, event: .stopped))
expect(!AureaTypingMachine.typing(
    current: false, event: .replyReceived))
expect(AureaTypingMachine.readAfter(
    events: [.sent, .replyReceived]))
expect(!AureaTypingMachine.readAfter(events: [.sent, .sent]))
expect(!AureaTypingMachine.readAfter(events: []))
expectEqual(AureaChatRenderPlan.readStates(
    fromUserFlags: [true, true, false, true]),
    [.read, .read, nil, .sent])
expectEqual(AureaChatUx.typingPhase(
    sent: true, replyReceived: false, cancelled: false),
    .waiting)
expectEqual(AureaChatUx.typingPhase(
    sent: true, replyReceived: true, cancelled: false), .idle)
expectEqual(AureaChatUx.typingPhase(
    sent: false, replyReceived: false, cancelled: false), .idle)

// Build 54 settings copy (defaults stated, always-on stop)
expect(AureaSettingsCopy.emergencyHeader.contains("常時有効"))
expect(AureaSettingsCopy.approvalHeader.contains("無検閲OFF"))
expect(AureaSettingsCopy.approvalFooter.contains("承認カード"))
expectEqual(AureaSettingsCopy.approvalCategories.count, 4)
expect(AureaSettingsCopy.stateLine(
    emergencyStopped: false, uncensoredOn: false)
    .contains("無検閲OFF"))
expect(AureaSettingsCopy.stateLine(
    emergencyStopped: true, uncensoredOn: false)
    .contains("緊急停止中"))
expect(AureaSettingsCopy.emergencyFooter.contains("会話はできます"))

// Build 56 history copy (count/limit, confirm, mask note)
expectEqual(AureaHistoryCopy.limit, 30)
expect(AureaHistoryCopy.label(count: 3).contains("3/30件"))
expect(AureaHistoryCopy.label(count: 0).contains("秘密は伏せて"))
expect(!AureaHistoryCopy.canClear(count: 0))
expect(AureaHistoryCopy.canClear(count: 1))
expect(AureaHistoryCopy.clearMessage.contains("元に戻せません"))

// Build 57 human error wording (no raw JSON / tech lines)
expectEqual(AureaHumanLine.display("{\"error\":1}"),
            AureaHumanLine.genericError)
expectEqual(AureaHumanLine.display("[1,2]"),
            AureaHumanLine.genericError)
expect(AureaHumanLine.display(
    "step 3: verdict=ok kind=tap") == nil)
expect(AureaHumanLine.display(
    "セッション開始 (charged=0.01)") == nil)
expectEqual(AureaHumanLine.display("承認待ちです"), "承認待ちです")
expect(AureaHumanLine.display("   ") == nil)
expect(!AureaHumanLine.connectionError().contains("Error"))
expect(AureaHumanLine.connectionError().contains("接続できません"))

// Build 58 perf log (fixed labels, capped, no secrets)
expectEqual(AureaPerfLog.line(label: .chatReply, durationMs: 123),
            "chat_reply 123ms")
expectEqual(AureaPerfLog.line(label: .chatReply, durationMs: -5),
            "chat_reply 0ms")
expectEqual(AureaPerfLog.append(
    Array(repeating: "chat_reply 1ms", count: 50),
    label: .attachmentReply, durationMs: 2).count, 50)
expect(AureaPerfLog.summary([]).contains("まだありません"))
expect(AureaPerfLog.summary(
    ["chat_reply 100ms", "attachment_reply 300ms"])
    .contains("平均200ms"))
expect(AureaPerfLog.summary(["chat_reply 100ms"])
    .contains("端末内のみ"))

// Build 59 final regression: duplicate / emergency-stop
// conversation / attachment / quote / emoji-only.
let regUser = AureaChatHistory.Entry(fromUser: true, text: "やあ")
let regReply = AureaChatHistory.Entry(
    fromUser: false, text: "元気だよ")
let regOnce = AureaChatHistory.append([regUser], regReply)
expectEqual(AureaChatHistory.append(regOnce, regReply).count, 2)
expectEqual(AureaChatReply.intent("こんにちは"), .conversation)
expect(AureaChatReply.localReply("こんにちは") != nil)
expect(AureaChatReply.localReply("緊急停止を解除して") != nil)
expectEqual(AureaChatReply.pickerOutcome(
    pickedCount: 0, errorDomain: nil, errorCode: nil), .silent)
expect(AureaChatReply.attachmentSummary(
    textPreview: "会議は金曜\n予算は3万").contains("会議は金曜"))
expectEqual(AureaChatUx.intent(
    newText: "ありがとう", quote: "削除して"), .conversation)
expect(AureaChatUx.quoteHistoryText(
    quote: "前の話", newText: "続き").contains("続き"))
expectEqual(AureaChatUx.longPressMenuItems.count, 2)
expect(AureaChatUx.longPressMenuItems.allSatisfy {
    $0.unicodeScalars.allSatisfy { $0.properties.isEmoji }
})
expect(AureaChatUx.moreReactions.allSatisfy {
    $0.unicodeScalars.allSatisfy { $0.properties.isEmoji }
})
expectEqual(AureaOfflineQueue.enqueue(["a"], "a"), ["a"])
expect(AureaAttachmentPreview.cancelIsSilent)

// Build 61 ReplayKit broadcast state/copy
expectEqual(AureaBroadcastCopy.phase(
    stateText: nil, frameAgeSeconds: nil), .notStarted)
expectEqual(AureaBroadcastCopy.phase(
    stateText: "started 100", frameAgeSeconds: 2), .sharing)
expectEqual(AureaBroadcastCopy.phase(
    stateText: "started 100", frameAgeSeconds: 99), .finished)
expectEqual(AureaBroadcastCopy.phase(
    stateText: "paused 100", frameAgeSeconds: 2), .paused)
expectEqual(AureaBroadcastCopy.phase(
    stateText: "finished 100", frameAgeSeconds: 2), .finished)
expectEqual(AureaBroadcastCopy.statusLabel(.sharing), "共有中です")
expectEqual(AureaBroadcastCopy.chatBar(
    emergencyStopped: false, operationActive: false,
    phase: .notStarted).action, .start)
expectEqual(AureaBroadcastCopy.chatBar(
    emergencyStopped: false, operationActive: false,
    phase: .notStarted).button, "画面共有を始める")
expectEqual(AureaBroadcastCopy.chatBar(
    emergencyStopped: false, operationActive: true,
    phase: .notStarted).status, "画面を見ています")
expectEqual(AureaBroadcastCopy.chatBar(
    emergencyStopped: false, operationActive: false,
    phase: .sharing).action, .stopBroadcast)
expectEqual(AureaBroadcastCopy.chatBar(
    emergencyStopped: false, operationActive: false,
    phase: .sharing).status, "画面を見ています")
expectEqual(AureaBroadcastCopy.chatBar(
    emergencyStopped: true, operationActive: true,
    phase: .sharing).action, .disabled)
expect(AureaBroadcastCopy.caution.contains("既定OFF"))
expect(AureaBroadcastCopy.guide.contains("毎回あなたが開始"))
expectEqual(AureaBroadcastCopy.extensionBundleId,
            "gg.neighbor.advpilot.broadcast")

// Build 62 screen-share steps + phone-PC LAN pairing
expectEqual(AureaBroadcastCopy.steps.count, 4)
expect(AureaBroadcastCopy.otherAppGuide.contains("Safari"))
expect(AureaBroadcastCopy.otherAppGuide.contains("共有は続きます"))
expect(AureaBroadcastCopy.returnGuide.contains("ショートカット"))
expect(AureaBroadcastCopy.returnGuide.contains("今の画面を固定する"))
expect(AureaBroadcastCopy.nextActionLabel(.notStarted)
    .contains("下のボタン"))
expect(AureaBroadcastCopy.nextActionLabel(.sharing)
    .contains("赤い表示"))
expect(AureaBroadcastCopy.frameFreshnessLabel(
    ageSeconds: nil).contains("まだありません"))
expect(AureaBroadcastCopy.frameFreshnessLabel(
    ageSeconds: 2).contains("最新"))
expect(AureaBroadcastCopy.frameFreshnessLabel(
    ageSeconds: 99).contains("古い"))
expectEqual(AureaPhonePcLink.normalizeAddress(
    "192.168.1.10"), "http://192.168.1.10:8791")
expectEqual(AureaPhonePcLink.normalizeAddress(
    "10.0.0.5:9000"), "http://10.0.0.5:9000")
expectEqual(AureaPhonePcLink.normalizeAddress(
    "172.16.0.2"), "http://172.16.0.2:8791")
expect(AureaPhonePcLink.normalizeAddress(
    "8.8.8.8") == nil)
expect(AureaPhonePcLink.normalizeAddress(
    "http://example.com") == nil)
expectEqual(AureaPhonePcLink.normalizeAddress(
    "https://example.com"), "https://example.com:8791")
expect(AureaPhonePcLink.normalizeAddress(
    "192.168.1.10:99999") == nil)
expect(AureaPhonePcLink.isValidPairCode("123456"))
expect(!AureaPhonePcLink.isValidPairCode("12345"))
expect(!AureaPhonePcLink.isValidPairCode("12345a"))
expectEqual(AureaPhonePcLink.pairBody(code: " 123456 "),
            "{\"code\":\"123456\"}")
expect(AureaPhonePcLink.submitBody(
    instruction: "a\"b", idempotencyKey: "k1")
    .contains("a\\\"b"))
expect(AureaPhonePcLink.decideBody(
    taskId: "t1", approve: true, fingerprint: "f1")
    .contains("\"approve\""))
expect(AureaPhonePcLink.decideBody(
    taskId: "t1", approve: false, fingerprint: "f1")
    .contains("\"reject\""))
expect(!AureaPhonePcLink.shouldNotify(
    kind: "approval", isFirstLoad: true))
expect(AureaPhonePcLink.shouldNotify(
    kind: "approval", isFirstLoad: false))
expect(AureaPhonePcLink.shouldNotify(
    kind: "done", isFirstLoad: false))
expect(!AureaPhonePcLink.shouldNotify(
    kind: "running", isFirstLoad: false))
let longDiff = (1...25).map { "line\($0)" }
    .joined(separator: "\n")
expect(AureaPhonePcLink.diffPreview(longDiff)
    .contains("続きはPCで確認"))
expect(!AureaPhonePcLink.diffPreview(longDiff)
    .contains("line25"))
expect(AureaPhonePcLink.countsText(
    waiting: 1, running: 2, done: 3,
    emergencyStopped: true).contains("緊急停止中"))
expect(AureaPhonePcLink.headerText.contains("同じWi-Fi"))
expect(AureaPhonePcLink.headerText
    .contains("パスワードは送りません"))

// Build 68 visible memory notes.
expect(AureaMemoryNotes.label.contains("準備中"))
expect(AureaMemoryNotes.notice.contains("外部へ送信しません"))
expect(AureaMemoryNotes.notice.contains("返事への反映は準備中"))
expect(!AureaMemoryNotes.canAdd("   "))
expect(AureaMemoryNotes.canAdd("犬の名前はポチ"))
expectEqual(AureaMemoryNotes.adding([], " 犬の名前はポチ "),
            ["犬の名前はポチ"])
expectEqual(AureaMemoryNotes.adding(
    ["犬の名前はポチ"], "犬の名前はポチ"),
    ["犬の名前はポチ"])
expectEqual(AureaMemoryNotes.adding(["a"], "b\nc"),
            ["a", "b c"])
let manyNotes = (1...25).map { "note\($0)" }
expectEqual(AureaMemoryNotes.adding(
    Array(manyNotes.prefix(20)), "note21").count, 20)
expectEqual(AureaMemoryNotes.adding(
    Array(manyNotes.prefix(20)), "note21").first, "note2")
expectEqual(AureaMemoryNotes.removing(["a", "b"], at: 0),
            ["b"])
expectEqual(AureaMemoryNotes.removing(["a"], at: 5), ["a"])
expectEqual(AureaMemoryNotes.countLabel(count: 3), "3/20件")
expectEqual(AureaMemoryNotes.decode(
    AureaMemoryNotes.encode(["a", "b"])), ["a", "b"])
expectEqual(AureaMemoryNotes.decode("not json"), [])
expectEqual(AureaMemoryNotes.decode(nil), [])

// Build 68 browser share inbox.
expect(AureaSharedInbox.isAskURL(
    URL(string: "aurea://ask")!))
expect(!AureaSharedInbox.isAskURL(
    URL(string: "aurea://auth-callback")!))
expectEqual(AureaSharedInbox.recognizedSource(
    url: "https://example.com/page", text: nil),
    "example.com")
expectEqual(AureaSharedInbox.recognizedSource(
    url: nil, text: "hello"), "共有されたテキスト")
expect(AureaSharedInbox.question(
    url: "https://example.com/page", text: nil)?
    .contains("このページについて教えて") == true)
expect(AureaSharedInbox.question(
    url: "https://example.com/page", text: "selected")?
    .contains("選んだ部分: selected") == true)
expect(AureaSharedInbox.question(url: nil, text: nil)
    == nil)
expectEqual(AureaSharedInbox.decodeQuestion(
    AureaSharedInbox.encode(
        url: "https://example.com/page", text: nil)),
    "このページについて教えて: https://example.com/page")
expect(AureaSharedInbox.decodeQuestion("not json") == nil)
expect(AureaSharedInbox.overlayNote.contains("iOSの仕様"))
expect(AureaSharedInbox.appRecognitionNote
    .contains("一覧取得もiOSの仕様"))
expect(AureaSharedInbox.menuLabel.contains("準備中"))

// Build 68 emergency stop: fresh install waits (not
// stopped), the clear bar is full width and always
// visible while stopped, and clearing never auto-resumes
// (hint pinned; clear only flips the flag).
let freshDefaults = UserDefaults(
    suiteName: "aurea.test.fresh68")!
freshDefaults.removeObject(
    forKey: "aurea.emergencyStopped")
let freshSafety = AureaSafety(defaults: freshDefaults)
// Build 98: fresh install / first launch is 待機中
// (emergency stop OFF by default).
expect(!freshSafety.emergencyStopped)
freshSafety.emergencyStop()
expect(freshSafety.emergencyStopped)
// A stop the user engaged survives relaunch and is
// never cleared automatically.
expect(AureaSafety(defaults: freshDefaults)
    .emergencyStopped)
expect(freshSafety.check(
    actionKind: "tap", targetLabel: "送信",
    screenLabels: []) == .emergencyStopped)
freshSafety.clearEmergencyStop()
expect(!freshSafety.emergencyStopped)
// After the user clears it, relaunch is 待機中 again.
expect(!AureaSafety(defaults: freshDefaults)
    .emergencyStopped)
expect(AureaEmergencyClearLayout.alwaysVisibleWhileStopped)
expect(AureaEmergencyClearLayout.isLargeEnough(
    height: AureaEmergencyClearLayout.minHeight,
    widthFraction: AureaEmergencyClearLayout.widthFraction))
expect(AureaEmergencyClearLayout.hint
    .contains("自動で再開しません"))


// Build 69 work log + undo.
expect(AureaWorkLog.menuLabel.contains("準備中"))
expect(AureaWorkLog.notice.contains("外部へ送信しません"))
expect(AureaWorkLog.notice.contains("直近の記憶の変更だけ"))
let wlAdd = AureaWorkLog.entry(
    kind: "memoryAdded", detail: "犬の名前はポチ", at: 1)
expectEqual(AureaWorkLog.label(wlAdd),
            "記憶を追加: 犬の名前はポチ")
expect(AureaWorkLog.canUndo(wlAdd))
expectEqual(AureaWorkLog.notesAfterUndo(
    wlAdd, notes: ["犬の名前はポチ"]), [])
expect(AureaWorkLog.notesAfterUndo(
    wlAdd, notes: []) == nil)
let wlRemove = AureaWorkLog.entry(
    kind: "memoryRemoved", detail: "a", at: 2)
expectEqual(AureaWorkLog.notesAfterUndo(
    wlRemove, notes: ["b"]), ["b", "a"])
expect(AureaWorkLog.notesAfterUndo(
    wlRemove, notes: ["a"]) == nil)
let wlClear = AureaWorkLog.entry(
    kind: "memoryCleared", detail: "2",
    payload: AureaMemoryNotes.encode(["a", "b"]), at: 3)
expectEqual(AureaWorkLog.label(wlClear),
            "記憶を全部削除（2件）")
expectEqual(AureaWorkLog.notesAfterUndo(
    wlClear, notes: []), ["a", "b"])
let wlPin = AureaWorkLog.entry(
    kind: "pinSet", detail: "x", at: 4)
expect(!AureaWorkLog.canUndo(wlPin))
expect(AureaWorkLog.notesAfterUndo(
    wlPin, notes: []) == nil)
expect(!AureaWorkLog.canUndo(nil))
let wlMany = (1...35).map {
    AureaWorkLog.entry(kind: "pinSet",
                       detail: "n\($0)", at: Double($0))
}
expectEqual(wlMany.reduce([AureaWorkLog.Entry]()) {
    AureaWorkLog.recording($0, $1)
}.count, 30)
expectEqual(AureaWorkLog.decode(
    AureaWorkLog.encode([wlAdd, wlRemove])),
    [wlAdd, wlRemove])
expectEqual(AureaWorkLog.decode("not json"), [])
expectEqual(AureaWorkLog.decode(nil), [])

// Build 70 notice inbox.
expect(AureaNoticeInbox.menuLabel.contains("準備中"))
expect(AureaNoticeInbox.notice.contains("承認待ちと終わったときだけ"))
expect(AureaNoticeInbox.notice.contains("プッシュ通知の配信は準備中"))
expect(AureaNoticeInbox.entry(kind: "other", at: 1) == nil)
let nApprove = AureaNoticeInbox.entry(
    kind: "approvalWaiting", at: 1)!
expectEqual(AureaNoticeInbox.label(nApprove),
            "承認待ちです。確認してください。")
let nDone = AureaNoticeInbox.entry(
    kind: "completed", at: 2)!
expectEqual(AureaNoticeInbox.label(nDone),
            "終わりました。結果を確認してください。")
let nList = AureaNoticeInbox.recording(
    AureaNoticeInbox.recording([], nApprove),
    AureaNoticeInbox.entry(
        kind: "approvalWaiting", at: 3)!)
expectEqual(nList.count, 1)
expectEqual(AureaNoticeInbox.unreadCount(nList), 1)
let nRead = AureaNoticeInbox.markingAllRead(nList)
expectEqual(AureaNoticeInbox.unreadCount(nRead), 0)
expectEqual(AureaNoticeInbox.recording(
    nRead, AureaNoticeInbox.entry(
        kind: "approvalWaiting", at: 4)!).count, 2)
expect(AureaNoticeInbox.menuLabel(unread: 2)
    .contains("未読2件"))
expectEqual(AureaNoticeInbox.menuLabel(unread: 0),
            AureaNoticeInbox.menuLabel)
let nMany = (1...35).map {
    AureaNoticeInbox.entry(
        kind: $0 % 2 == 0 ? "completed"
            : "approvalWaiting",
        at: Double($0))!
}
expectEqual(nMany.reduce(
    [AureaNoticeInbox.Entry]()) {
    AureaNoticeInbox.recording($0, $1)
}.count, 30)
expectEqual(AureaNoticeInbox.decode(
    AureaNoticeInbox.encode([nApprove, nDone])),
    [nApprove, nDone])
expectEqual(AureaNoticeInbox.decode("not json"), [])
expectEqual(AureaNoticeInbox.decode(nil), [])

// Build 71 attachment ask chips.
expect(AureaAttachmentAsk.heading.contains("準備中"))
expectEqual(AureaAttachmentAsk.questions(isImage: true).count, 3)
expectEqual(AureaAttachmentAsk.questions(isImage: false).count, 3)
expectEqual(AureaAttachmentAsk.defaultQuestion(isImage: true),
            "何が写っているか教えて")
expectEqual(AureaAttachmentAsk.defaultQuestion(isImage: false),
            "要約して")
expectEqual(AureaAttachmentAsk.sanitized(
    "写っている文字を読んで", isImage: true),
    "写っている文字を読んで")
expectEqual(AureaAttachmentAsk.sanitized(
    "要約して", isImage: true),
    "何が写っているか教えて")
expectEqual(AureaAttachmentAsk.sanitized(nil, isImage: false),
            "要約して")
expectEqual(AureaAttachmentAsk.sanitized("", isImage: false),
            "要約して")
expectEqual(AureaAttachmentAsk.historyLine(
    name: "画像", isImage: true, ask: "気になるところを教えて"),
    "📷 画像を送信しました（気になるところを教えて）")
expectEqual(AureaAttachmentAsk.historyLine(
    name: "memo.txt", isImage: false, ask: "大事な点を教えて"),
    "📎 memo.txt（大事な点を教えて）")
expect(AureaAttachmentAsk.serverQuestion(
    base: "本文", ask: "次にやることを教えて",
    isImage: false).contains("聞きたいこと: 次にやることを教えて"))
expect(AureaAttachmentAsk.serverQuestion(
    base: "本文", ask: "自由文", isImage: false)
    .contains("聞きたいこと: 要約して"))
expect(!AureaAttachmentAsk.serverQuestion(
    base: "本文", ask: "自由文", isImage: false)
    .contains("自由文"))

// Build 72 offline queue persistence + preview.
expect(AureaOfflineQueue.notice.contains("閉じても"))
expect(AureaOfflineQueue.notice.contains("準備中"))
expectEqual(AureaOfflineQueue.decode(
    AureaOfflineQueue.encode(["一つ目", "二つ目"])),
    ["一つ目", "二つ目"])
expectEqual(AureaOfflineQueue.decode("not json"), [])
expectEqual(AureaOfflineQueue.decode(nil), [])
expectEqual(AureaOfflineQueue.decode(
    AureaOfflineQueue.encode(
        ["a", "a", "b", "c", "d", "e", "f"])).count, 5)
expectEqual(AureaOfflineQueue.previewLine(" 明日の天気は？ "),
            "・明日の天気は？")
expect(!AureaOfflineQueue.previewLine(
    "password: hunter2secret").contains("hunter2secret"))
expect(!AureaOfflineQueue.encode(
    ["api_key=sk-secretvalue123"])
    .contains("sk-secretvalue123"))
expectEqual(AureaOfflineQueue.enqueue(
    [], String(repeating: "あ", count: 1500)).first?.count,
    1000)
expectEqual(AureaOfflineQueue.storageKey,
            "aurea.offlineQueue")

// Build 73 local memory recall.
expect(AureaMemoryRecall.isRecallQuestion(
    "覚えていること教えて"))
expect(AureaMemoryRecall.isRecallQuestion(
    "何を覚えてる？"))
expect(AureaMemoryRecall.isRecallQuestion(
    "私のこと何覚えてる"))
expect(AureaMemoryRecall.isRecallQuestion(
    "覚えていること一覧"))
expect(!AureaMemoryRecall.isRecallQuestion(
    "明日の天気を教えて"))
expect(!AureaMemoryRecall.isRecallQuestion(
    "これを覚えておいて"))
expect(!AureaMemoryRecall.isRecallQuestion(
    "覚えていることを使って予定を作って"))
expect(!AureaMemoryRecall.isRecallQuestion(""))
expect(AureaMemoryRecall.reply(notes: [])
    .contains("まだ覚えていることはありません"))
expect(AureaMemoryRecall.reply(notes: [])
    .contains("外部へ送信していません"))
expect(AureaMemoryRecall.reply(
    notes: ["好きな色は緑", "朝は7時に起きる"])
    .contains("2件です"))
expect(AureaMemoryRecall.reply(
    notes: ["好きな色は緑"])
    .contains("1. 好きな色は緑"))
expect(!AureaMemoryRecall.reply(
    notes: ["password: hunter2secret"])
    .contains("hunter2secret"))
expect(AureaMemoryRecall.reply(
    notes: ["password: hunter2secret"])
    .contains("伏せています"))
expect(AureaMemoryRecall.notice.contains("準備中"))

// Build 74 credits + paid plans (preparing).
expectEqual(AureaCreditsPlan.plans.count, 4)
expectEqual(AureaCreditsPlan.plans[0].line,
            "Light $9/月で10クレジット")
expectEqual(AureaCreditsPlan.plans[1].line,
            "Standard $29/月で34クレジット")
expectEqual(AureaCreditsPlan.plans[2].line,
            "Pro $79/月で100クレジット")
expectEqual(AureaCreditsPlan.plans[3].line,
            "AUREA All-in 初期費用$99・月額$249で300クレジット")
expect(AureaCreditsPlan.plans[3].isSpecial)
expectEqual(AureaCreditsPlan.plans[3].setupFeeUSD, 99)
expect(!AureaCreditsPlan.plans[0].isSpecial)
expect(AureaCreditsPlan.menuLabel.contains("準備中"))
expect(AureaCreditsPlan.notice.contains("準備中"))
expect(AureaCreditsPlan.purchaseDisabledReason
    .contains("決済はまだ行われません"))
expectEqual(AureaCreditsPlan.classifyBalance(
    signedIn: false, registered: true, balance: 10),
    .signInRequired)
expectEqual(AureaCreditsPlan.classifyBalance(
    signedIn: true, registered: false, balance: 10),
    .linkRequired)
expectEqual(AureaCreditsPlan.classifyBalance(
    signedIn: true, registered: true, balance: 12.5),
    .amount(12.5))
expectEqual(AureaCreditsPlan.classifyBalance(
    signedIn: true, registered: true, balance: nil),
    .unavailable)
expectEqual(AureaCreditsPlan.classifyBalance(
    signedIn: true, registered: nil, balance: 3),
    .unavailable)
expectEqual(AureaCreditsPlan.classifyBalance(
    signedIn: true, registered: true, balance: -1),
    .unavailable)
expectEqual(AureaCreditsPlan.BalanceState
    .amount(10).message,
    "有料クレジット残高: 10クレジット")
expectEqual(AureaCreditsPlan.BalanceState
    .amount(12.50).message,
    "有料クレジット残高: 12.5クレジット")
expect(AureaCreditsPlan.BalanceState
    .signInRequired.message.contains("サインイン"))
expect(!AureaCreditsPlan.plans.map(\.line)
    .joined().contains("¥"))

// Build 79: weekly free allowance percent + bar.
expectEqual(AureaCreditsPlan.classifyWeeklyFree(
    signedIn: false, live: true, registered: true,
    usedPct: 0, remainingPct: 100, resetAt: nil),
    .signInRequired)
expectEqual(AureaCreditsPlan.classifyWeeklyFree(
    signedIn: true, live: true, registered: false,
    usedPct: 0, remainingPct: 100, resetAt: nil),
    .linkRequired)
expectEqual(AureaCreditsPlan.classifyWeeklyFree(
    signedIn: true, live: nil, registered: nil,
    usedPct: nil, remainingPct: nil, resetAt: nil),
    .unavailable)
expectEqual(AureaCreditsPlan.classifyWeeklyFree(
    signedIn: true, live: false, registered: true,
    usedPct: 30, remainingPct: 70, resetAt: nil),
    .unavailable)
expectEqual(AureaCreditsPlan.classifyWeeklyFree(
    signedIn: true, live: true, registered: true,
    usedPct: 30, remainingPct: 70,
    resetAt: "2026-12-28 00:00"),
    .usage(usedPct: 30, remainingPct: 70,
           resetAt: "2026-12-28 00:00"))
expectEqual(AureaCreditsPlan.classifyWeeklyFree(
    signedIn: true, live: true, registered: true,
    usedPct: 100, remainingPct: nil, resetAt: nil),
    .usage(usedPct: 100, remainingPct: 0,
           resetAt: nil))
expectEqual(AureaCreditsPlan.classifyWeeklyFree(
    signedIn: true, live: true, registered: true,
    usedPct: 101, remainingPct: 0, resetAt: nil),
    .unavailable)
expectEqual(AureaCreditsPlan.classifyWeeklyFree(
    signedIn: true, live: true, registered: true,
    usedPct: 30, remainingPct: 30, resetAt: nil),
    .unavailable)
expectEqual(AureaCreditsPlan.WeeklyFreeState
    .usage(usedPct: 30, remainingPct: 70,
           resetAt: nil).message,
    "今週の無料枠 使用率30%（残り70%）")
expectEqual(AureaCreditsPlan.WeeklyFreeState
    .usage(usedPct: 30, remainingPct: 70,
           resetAt: nil).usedFraction, 0.3)
expectEqual(AureaCreditsPlan.WeeklyFreeState
    .usage(usedPct: 30, remainingPct: 70,
           resetAt: nil).remainingPct, 70)
expect(AureaCreditsPlan.WeeklyFreeState
    .signInRequired.message.contains("サインイン"))
expect(AureaCreditsPlan.WeeklyFreeState
    .unavailable.message.contains("準備中"))
expect(AureaCreditsPlan.WeeklyFreeState
    .unavailable.usedFraction == nil)
expect(AureaCreditsPlan.weeklyFreeNote
    .contains("毎週月曜00:00 UTC"))
expect(AureaCreditsPlan.weeklyFreeNote
    .contains("繰り越されません"))
expect(AureaCreditsPlan.weeklyFreeNote
    .contains("別枠"))
expect(!AureaCreditsPlan.weeklyFreeNote
    .contains("¥"))

// Build 75: video attachment entrance (preparing).
expectEqual(AureaVideoAttach.questions.count, 3)
expectEqual(AureaVideoAttach.questions[0], "要約して")
expectEqual(AureaVideoAttach.questions[1],
            "何が起きているか教えて")
expectEqual(AureaVideoAttach.questions[2],
            "写っている文字を読んで")
expect(AureaVideoAttach.heading.contains("準備中"))
expect(AureaVideoAttach.isVideoFile(name: "clip.mp4"))
expect(AureaVideoAttach.isVideoFile(name: "CLIP.MOV"))
expect(AureaVideoAttach.isVideoFile(name: "a.webm"))
expect(!AureaVideoAttach.isVideoFile(name: "photo.jpg"))
expect(!AureaVideoAttach.isVideoFile(name: "notes.txt"))
expect(!AureaVideoAttach.isVideoFile(name: "noext"))
expectEqual(AureaVideoAttach.sanitized("何が起きているか教えて"),
            "何が起きているか教えて")
expectEqual(AureaVideoAttach.sanitized("自由な質問"),
            AureaVideoAttach.defaultQuestion)
expectEqual(AureaVideoAttach.sanitized(nil),
            AureaVideoAttach.defaultQuestion)
expectEqual(AureaVideoAttach.sanitized(""),
            AureaVideoAttach.defaultQuestion)
expect(AureaVideoAttach.notice
    .contains("動画ファイルと音声は送りません"))
expect(AureaVideoAttach.notice.contains("最大6枚"))
expect(AureaVideoAttach.notice
    .contains("クレジットがかかる場合"))
expect(AureaVideoAttach.confirmText(
    name: "clip.mp4", ask: "写っている文字を読んで")
    .contains("clip.mp4"))
expect(AureaVideoAttach.confirmText(
    name: "clip.mp4", ask: "写っている文字を読んで")
    .contains("写っている文字を読んで"))
expect(!AureaVideoAttach.confirmText(
    name: "clip.mp4", ask: "秘密の自由文")
    .contains("秘密の自由文"))
expect(AureaVideoAttach.sendLabel.contains("読み取る"))
expectEqual(AureaVideoAttach.frameFractions(
    durationSeconds: 60).count, 6)
expectEqual(AureaVideoAttach.frameFractions(
    durationSeconds: 2).count, 2)
expectEqual(AureaVideoAttach.frameFractions(
    durationSeconds: 0), [0])
expect(AureaVideoAttach.durationOk(180))
expect(!AureaVideoAttach.durationOk(181))
expect(AureaVideoAttach.frameURLok(
    "data:image/jpeg;base64,/9j/abc"))
expect(!AureaVideoAttach.frameURLok(
    "data:image/png;base64,abc"))
expect(AureaImageAttach.notice.contains("元のファイルは送りません"))


// Build 76: preparing items finished.
expect(!AureaVoiceMemoReal.menuLabel.contains("準備中"))
expect(AureaVoiceMemoReal.storageNotice.contains("消します"))
expect(AureaVoiceMemoReal.canStart(micGranted: true,
    speechGranted: true, onDeviceSupported: true))
expect(!AureaVoiceMemoReal.canStart(micGranted: true,
    speechGranted: true, onDeviceSupported: false))
expect(!AureaVoiceMemoReal.canStart(micGranted: false,
    speechGranted: true, onDeviceSupported: true))
expectEqual(AureaVoiceMemoReal.startBlockNotice(
    micGranted: true, speechGranted: true,
    onDeviceSupported: false),
    AureaVoiceMemoReal.onDeviceUnavailableNotice)
expectEqual(AureaVoiceMemoReal.cleanedTranscript("  こんにちは "),
            "こんにちは")
expectEqual(AureaVoiceMemoReal.cleanedTranscript("   "), nil)
expect(AureaVoiceMemoReal.shouldAutoStop(seconds: 120))
expect(!AureaVoiceMemoReal.shouldAutoStop(seconds: 60))
expectEqual(AureaConnectEntrance.menuLabel,
            "コネクター")
expect(AureaConnectEntrance.stateNotice
    .contains("このスマホAIの中"))
expect(!AureaAffiliateFinish.menuLabel.contains("準備中"))
expect(AureaSharedSpaceFinish.scopeExplanation(.freeTimeOnly)
    .contains("空いている時間帯だけ"))
expect(AureaSharedSpaceFinish.secretExclusionNotice
    .contains("入りません"))
let shared0: [AureaSharedSpaceFinish.Proposal] = []
expectEqual(AureaSharedSpaceFinish.recording(shared0,
    text: "来週合わせたい", scope: .freeTimeOnly,
    consented: false), nil)
expectEqual(AureaSharedSpaceFinish.recording(shared0,
    text: "パスワードは1234", scope: .details,
    consented: true), nil)
let shared1 = AureaSharedSpaceFinish.recording(shared0,
    text: "来週合わせたい", scope: .freeTimeOnly,
    consented: true) ?? []
expectEqual(shared1.count, 1)
expectEqual(AureaSharedSpaceFinish.revoking(shared1, at: 0)
    .count, 0)
expectEqual(AureaSharedSpaceFinish.revoking(shared1, at: 9)
    .count, 1)
expect(AureaPhonePcFinish.connectionLabel(paired: true)
    .contains("ペアリング済み"))
expect(AureaPhonePcFinish.connectionLabel(paired: false)
    .contains("まだ"))
expect(AureaPhonePcFinish.stopLabel(emergencyStopped: true)
    .contains("緊急停止中"))
expectEqual(AureaPhonePcFinish.approvalLabel(
    approvedCount: 2, totalCount: 4),
    "承認カテゴリ: 2/4 件を承認中")

// Build 77: today summary / approval inbox / help /
// service entrances. No fabricated numbers: free
// quota percent appears only with real data.
let todayLines = AureaTodaySummary.lines(
    unreadNotices: 2, pendingApprovals: 1,
    todayWorkCount: 3, emergencyStopped: false,
    freeQuotaPercent: nil)
expect(todayLines[0].contains("準備中"))
expect(todayLines.contains("お知らせ: 未読2件"))
expect(todayLines.contains(
    "承認待ち: 1件（承認待ち一覧で確認できます）"))
expect(todayLines.contains("今日の作業履歴: 3件"))
expect(todayLines.contains(
    AureaTodaySummary.freeQuotaPreparingLine))
expect(todayLines.last == "状態: 待機中")
let todayReal = AureaTodaySummary.lines(
    unreadNotices: 0, pendingApprovals: 0,
    todayWorkCount: 0, emergencyStopped: true,
    freeQuotaPercent: 40)
expect(todayReal.contains("残りの無料枠: 40%"))
expect(todayReal.contains("お知らせ: 未読はありません"))
expect(todayReal.last == "状態: 緊急停止中（会話はできます）")
let todayBad = AureaTodaySummary.lines(
    unreadNotices: 0, pendingApprovals: 0,
    todayWorkCount: 0, emergencyStopped: false,
    freeQuotaPercent: 101)
expect(todayBad.contains(
    AureaTodaySummary.freeQuotaPreparingLine))
let utcCal = Calendar(identifier: .gregorian)
expectEqual(AureaTodaySummary.todayCount(
    timestamps: [0, 3600, 90000],
    now: Date(timeIntervalSince1970: 3600),
    calendar: utcCal), 2)
expectEqual(AureaApprovalInbox.menuLabel(pending: 0),
            "承認待ち一覧")
expectEqual(AureaApprovalInbox.menuLabel(pending: 1),
            "承認待ち一覧（1件）")
expectEqual(AureaApprovalInbox.countLine(pending: 0),
            "承認待ち 0件")
expect(AureaApprovalInbox.emptyMessage.contains("許可する"))
expect(AureaApprovalInbox.pcNote.contains("準備中"))
expectEqual(AureaApprovalInbox.permitLabel, "許可する")
expectEqual(AureaApprovalInbox.denyLabel, "許可しない")
expectEqual(AureaHelpGuide.sections.count, 6)
expect(AureaHelpGuide.sections[0].body
    .contains("許可する"))
expect(AureaHelpGuide.sections[1].body
    .contains("緊急停止"))
expect(AureaHelpGuide.sections[2].body
    .contains("チャットに入力しない"))
expect(AureaHelpGuide.sections[4].body
    .contains("課金は行われません"))
expectEqual(AureaServiceEntrances.entries.count, 10)
expect(AureaServiceEntrances.entries.allSatisfy {
    $0.url == nil || $0.url!.hasPrefix("https://")
})
expect(AureaServiceEntrances.entries
    .filter { !$0.preparing }.count == 3)
expectEqual(AureaServiceEntrances.dedicatedPcPlans
    .map(\.line), [
        "Linux最小 初期$49／月額$29／10クレジット",
        "Linux標準 初期$49／月額$49／34クレジット",
        "Windows標準 初期$99／月額$99／100クレジット",
    ])
expect(AureaServiceEntrances.dedicatedPcDetail
    .contains("準備中"))
expect(!AureaServiceEntrances.entries
    .map(\.detail).joined().contains("円"))

// Build 78: top-bar dragon moves only while typing/thinking,
// never during emergency stop.
expect(AureaChatUx.dragonMoves(typing: true, running: false,
                               emergencyStopped: false))
expect(AureaChatUx.dragonMoves(typing: false, running: true,
                               emergencyStopped: false))
expect(!AureaChatUx.dragonMoves(typing: false, running: false,
                                emergencyStopped: false))
expect(!AureaChatUx.dragonMoves(typing: true, running: true,
                                emergencyStopped: true))
expect(!AureaChatUx.typingLabel.contains("ヴェルト"))


// LINE-style time: only a real stored timestamp shows;
// old history (nil) and invalid values show nothing.
let tokyo = TimeZone(identifier: "Asia/Tokyo")!
expectEqual(AureaChatUx.timeLabel(
    sentAt: 1_798_169_640, timeZone: tokyo), "12:34")
expectEqual(AureaChatUx.timeLabel(
    sentAt: 1_798_169_640,
    timeZone: TimeZone(secondsFromGMT: 0)!), "3:34")
expect(AureaChatUx.timeLabel(sentAt: nil) == nil)
expect(AureaChatUx.timeLabel(sentAt: 0) == nil)
expect(AureaChatUx.timeLabel(sentAt: -5) == nil)
expect(AureaChatUx.timeLabel(sentAt: .nan) == nil)
expect(AureaChatUx.timeLabel(sentAt: .infinity) == nil)

// History timestamps: new entries round-trip, old lines
// decode with no time, text with tabs/newlines survives.
let stamped = AureaChatHistory.Entry(
    fromUser: true, text: "やあ\t次\n行",
    sentAt: 1_798_169_640)
let roundTrip = AureaChatHistory.decode(
    AureaChatHistory.encode([stamped]))
expectEqual(roundTrip.count, 1)
expectEqual(roundTrip.first?.text, "やあ\t次\n行")
expectEqual(roundTrip.first?.sentAt, 1_798_169_640)
let oldHistory = AureaChatHistory.decode("u\t昔の話\na\t返事")
expectEqual(oldHistory.count, 2)
expect(oldHistory.allSatisfy { $0.sentAt == nil })
expectEqual(oldHistory.first?.text, "昔の話")
expectEqual(AureaChatHistory.sanitize([stamped]).first?.sentAt,
            1_798_169_640)
expect(AureaChatHistory.sanitize([
    AureaChatHistory.Entry(fromUser: true, text: "x",
                           sentAt: -1)]).first?.sentAt == nil)

// Answer shaping: long prose leads with the first
// sentence, then ・ bullets; structured / short / link
// text keeps its shape.
let prose = "結論から言うと、明日は晴れるので洗濯物を外に干して大丈夫です。"
    + "午前中は風が弱く、気温も二十度前後まで上がる見込みです。"
    + "午後は雲が増えますが、雨の心配はほとんどありません。"
    + "夜は少し冷えるので、上着を持って出かけると安心です。"
let shaped = AureaChatUx.formattedReply(prose)
expect(shaped.hasPrefix("結論から言うと"))
expect(shaped.contains("\n・午前中は"))
expect(shaped.contains("\n・午後は"))
expect(shaped.contains("\n・夜は"))
let bulleted = "やることは三つです。\n・一つ目\n・二つ目\n・三つ目"
expectEqual(AureaChatUx.formattedReply(bulleted), bulleted)
let numbered = "手順です。\n1. 開く\n2. 押す\n3. 待つ"
expectEqual(AureaChatUx.formattedReply(numbered), numbered)
expectEqual(AureaChatUx.formattedReply("こんにちは。元気です。"),
            "こんにちは。元気です。")
let twoParas = "最初の段落です。ここはそのまま残ります。\n\n"
    + "二つ目の段落です。こちらもそのまま残ります。"
expectEqual(AureaChatUx.formattedReply(twoParas), twoParas)
expectEqual(AureaChatUx.formattedReply("  やあ  "), "やあ")
expectEqual(AureaChatUx.formattedReply(""), "")
expectEqual(
    AureaChatUx.formattedReply("a\n\n\n\nb"), "a\n\nb")
let withLink = "詳しくはこちらを見てください。"
    + "https://example.com/page に手順が全部書いてあります。"
    + "開いたら一番上のボタンから進めてください。"
    + "分からないところがあれば、その画面の文字を送ってください。"
expectEqual(AureaChatUx.formattedReply(withLink), withLink)

finish("AureaChatUxTests")


// Build 80: agent profile name rules (web parity).
expectEqual(AureaAgentProfile.defaultName, "AUREA")
expectEqual(AureaAgentProfile.maxNameLength, 20)
expectEqual(AureaAgentProfile.validateName("AUREA"),
            .ok("AUREA"))
expectEqual(AureaAgentProfile.validateName("  ヴェルト  "),
            .ok("ヴェルト"))
expectEqual(AureaAgentProfile.validateName("My Agent-1"),
            .ok("My Agent-1"))
expectEqual(
    AureaAgentProfile.validateName(
        String(repeating: "あ", count: 20)),
    .ok(String(repeating: "あ", count: 20)))
expectEqual(
    AureaAgentProfile.validateName(
        String(repeating: "あ", count: 21)),
    .rejected(.tooLong))
expectEqual(AureaAgentProfile.validateName("   "),
            .rejected(.empty))
expectEqual(AureaAgentProfile.validateName("AUREA公式"),
            .rejected(.forbiddenName))
expectEqual(AureaAgentProfile.validateName("運営チーム"),
            .rejected(.forbiddenName))
expectEqual(AureaAgentProfile.validateName("Official AUREA"),
            .rejected(.forbiddenName))
expectEqual(AureaAgentProfile.validateName("admin"),
            .rejected(.forbiddenName))
expectEqual(AureaAgentProfile.validateName("a@b"),
            .rejected(.forbiddenCharacters))
expectEqual(AureaAgentProfile.validateName("名前<script>"),
            .rejected(.forbiddenCharacters))
expectEqual(AureaAgentProfile.validateName("龍🐉"),
            .rejected(.forbiddenCharacters))
expectEqual(AureaAgentProfile.displayName(stored: nil),
            "AUREA")
expectEqual(AureaAgentProfile.displayName(stored: "公式"),
            "AUREA")
expectEqual(AureaAgentProfile.displayName(stored: "ミオ"),
            "ミオ")
expectEqual(AureaAgentProfile.typingLabel(name: "ミオ"),
            "ミオが入力中…")
expectEqual(AureaAgentProfile.typingLabel(name: ""),
            "AUREAが入力中…")
expect(AureaAgentProfile.isValidImageData(Data([1, 2])))
expect(!AureaAgentProfile.isValidImageData(Data()))
expect(!AureaAgentProfile.isValidImageData(nil))
expect(!AureaAgentProfile.isValidImageData(
    Data(count: AureaAgentProfile.maxImageBytes + 1)))
expect(AureaAgentProfile.storageNotice
    .contains("このiPhoneの中だけ"))
expect(AureaAgentProfile.storageNotice
    .contains("同期は準備中"))
// Store: save/reset/remove round-trip on isolated defaults.
let profileDefaults = UserDefaults(
    suiteName: "aurea.profile.test")!
profileDefaults.removePersistentDomain(
    forName: "aurea.profile.test")
let profileStore = AureaAgentProfileStore(
    defaults: profileDefaults)
expectEqual(profileStore.name, "AUREA")
expect(profileStore.isDefaultName)
expect(profileStore.saveName("公式") == .forbiddenName)
expectEqual(profileStore.name, "AUREA")
expect(profileStore.saveName("ミオ") == nil)
expectEqual(profileStore.name, "ミオ")
expectEqual(
    AureaAgentProfileStore(defaults: profileDefaults).name,
    "ミオ")
profileStore.resetName()
expectEqual(profileStore.name, "AUREA")
expect(profileStore.saveImage(Data([9, 9, 9])))
expectEqual(profileStore.imageData, Data([9, 9, 9]))
expect(!profileStore.saveImage(Data()))
expectEqual(profileStore.imageData, Data([9, 9, 9]))
profileStore.removeImage()
expect(profileStore.imageData == nil)
profileDefaults.removePersistentDomain(
    forName: "aurea.profile.test")

// Build 81: AIを動かす・販売デスク (in-app, 準備中).
expectEqual(AureaRunAi.Kind.allCases.count, 7)
expectEqual(AureaRunAi.Kind.allCases.map(\.label),
            ["作る", "出品する", "投稿する", "返信する",
             "PCを操作する", "調べる", "まとめる"])
expect(AureaRunAi.Kind.list.needsDraftConfirm)
expect(AureaRunAi.Kind.post.needsDraftConfirm)
expect(AureaRunAi.Kind.reply.needsDraftConfirm)
expect(!AureaRunAi.Kind.research.needsDraftConfirm)
expect(!AureaRunAi.canStart(emergencyStopped: true,
                            status: .idle))
expect(AureaRunAi.canStart(emergencyStopped: false,
                           status: .idle))
expect(!AureaRunAi.canStart(emergencyStopped: false,
                            status: .running))
expect(AureaRunAi.startBlockReason(
    emergencyStopped: true) != nil)
expect(AureaRunAi.startBlockReason(
    emergencyStopped: false) == nil)
expectEqual(AureaRunAi.statusAfterStartRequest(),
            .waitingApproval)
expectEqual(AureaRunAi.statusAfterApproval(
    approved: true), .running)
expectEqual(AureaRunAi.statusAfterApproval(
    approved: false), .stopped)
expectEqual(AureaRunAi.statusAfterStop(), .stopped)
expect(AureaRunAi.approvalNote.contains("確認なし"))
let sellDraft = AureaListingDraft.makeDraft(
    title: " 手作りポーチ ", detail: "説明",
    priceUSD: 25, destination: .market)
expect(sellDraft != nil)
expectEqual(sellDraft?.title, "手作りポーチ")
expectEqual(sellDraft?.stage, .waitingConfirm)
expect(AureaListingDraft.makeDraft(
    title: " ", detail: "", priceUSD: nil,
    destination: .works) == nil)
expect(AureaListingDraft.makeDraft(
    title: "x", detail: "", priceUSD: -1,
    destination: .works) == nil)
expect(AureaListingDraft.makeDraft(
    title: "x", detail: "", priceUSD: .nan,
    destination: .works) == nil)
// No handoff before owner confirmation.
expect(AureaListingDraft.handOff(sellDraft!) == nil)
let sellConfirmed = AureaListingDraft.confirm(sellDraft!)
expectEqual(sellConfirmed?.stage, .confirmed)
expectEqual(AureaListingDraft.handOff(
    sellConfirmed!)?.stage, .handedOff)
expect(AureaListingDraft.handoffNote.contains("準備中"))
expect(AureaListingDraft.handoffNote.contains("確認なし"))
expectEqual(AureaListingDraft.priceLine(sellDraft!),
            "価格: $25")
expectEqual(AureaMakeSellFlow.stages.count, 8)
expectEqual(AureaMakeSellFlow.progress(doneCount: 0),
            "0/8段階")
expectEqual(AureaMakeSellFlow.progress(doneCount: 99),
            "8/8段階")
expectEqual(AureaMakeSellFlow.percent(doneCount: 4), 50)
expectEqual(AureaMakeSellFlow.nextStage(doneCount: 8),
            nil)
expectEqual(AureaMakeSellFlow.stageState(
    index: 0, doneCount: 1), "済み")
expectEqual(AureaMakeSellFlow.stageState(
    index: 1, doneCount: 1), "いまここ")
expectEqual(AureaMakeSellFlow.stageState(
    index: 2, doneCount: 1), "これから")
expect(AureaSalesDesk.todayLine(draftTitle: nil)
    .contains("まだ決まっていません"))
expect(AureaSalesDesk.todayLine(draftTitle: "ポーチ")
    .contains("ポーチ"))
expect(AureaSalesDesk.priceSuggestion(ownPriceUSD: 100)
    .contains("$80〜$120"))
expect(AureaSalesDesk.priceSuggestion(ownPriceUSD: nil)
    .contains("準備中"))
expect(AureaSalesDesk.snsDraft(title: "ポーチ")
    .contains("投稿はあなたが確認してから"))
expect(AureaSalesDesk.replyDraft()
    .contains("送信はあなたが確認してから"))
expect(AureaSalesDesk.deliveryDraft(title: "ポーチ")
    .contains("納品文下書き"))
expect(AureaAgentPay.canRequest(amountUSD: 10,
                                limitUSD: 20))
expect(!AureaAgentPay.canRequest(amountUSD: 30,
                                 limitUSD: 20))
expect(!AureaAgentPay.canRequest(amountUSD: 10,
                                 limitUSD: 0))
expect(AureaAgentPay.requestBlockReason(
    amountUSD: 30, limitUSD: 20) != nil)
expect(AureaAgentPay.requestBlockReason(
    amountUSD: 10, limitUSD: 20) == nil)
expect(AureaAgentPay.preparingNote
    .contains("実際の支払いは行われません"))
let payEntry = AureaAgentPay.Entry(
    label: "素材", amountUSD: 10, approved: true, at: 0)
expect(payEntry.line.contains("実支払いなし"))
expectEqual(AureaAgentPay.appended(
    Array(repeating: payEntry, count: 40),
    payEntry).count, AureaAgentPay.maxHistory)
expectEqual(AureaAgentPay.limitLine(limitUSD: nil),
            "上限: 未設定")

// Build 82: 連携 catalog screen (探す/接続済み,
// category groups, search, on-device record only).
expectEqual(AureaConnectCatalog.title, "コネクタ")
expectEqual(AureaConnectCatalog.browseTab, "探す")
expectEqual(AureaConnectCatalog.installedTab, "接続済み")
expectEqual(AureaConnectCatalog.items.count, 528)
expectEqual(AureaConnectCatalog.availableCount, 37)
expectEqual(AureaConnectCatalog.keyCount, 27)
expectEqual(AureaConnectCatalog.preparingCount, 464)
expectEqual(AureaConnectCatalog.countsLine,
            "528件・利用可能37件・キーで接続27件・準備中464件・ロゴ189件")
expectEqual(Set(AureaConnectCatalog.items.map(\.id)).count, 528)
expectEqual(AureaConnectCatalog.categories.count, 57)
expect(AureaConnectCatalog.categories
    .contains("ウォレット・取引所"))
expectEqual(AureaConnectCatalog.item(id: "vault")?
    .state, .available)
expectEqual(AureaConnectCatalog.item(id: "amazon")?
    .state, .key)
expectEqual(AureaConnectCatalog.item(id: "ubereats")?
    .state, .key)
expectEqual(AureaConnectCatalog.item(id: "indeed")?
    .state, .key)
let connectX = AureaConnectCatalog.item(id: "x")!
let connectGmail = AureaConnectCatalog.item(id: "gmail")!
let connectPartner = AureaConnectCatalog.item(id: "binance")!
expect(connectX.available)
expectEqual(connectX.state, .available)
expect(connectGmail.available)
expectEqual(connectGmail.state, .key)
expectEqual(connectGmail.state, .key)
expect(!connectPartner.available)
expectEqual(connectPartner.state, .preparing)
expectEqual(connectX.pageURL,
            "https://aureaswap.com/settings")
expectEqual(AureaConnectCatalog.rowState(
    connectX, connected: []), .available)
expectEqual(AureaConnectCatalog.rowState(
    connectX, connected: ["x"]), .connected)
expectEqual(AureaConnectCatalog.rowState(
    connectGmail, connected: []), .key)
expectEqual(AureaConnectCatalog.rowState(
    connectGmail, connected: ["gmail"]), .connected)
expectEqual(AureaConnectCatalog.rowState(
    connectPartner, connected: ["binance"]),
    .preparing)
expectEqual(AureaConnectRowState.available.buttonLabel,
            "接続する")
expectEqual(AureaConnectRowState.connected.buttonLabel,
            "✓ 接続済み")
expectEqual(AureaConnectLabels.languages.count, 16)
expectEqual(
    AureaConnectLabels.label(.available, lang: "en"),
    "Connect")
expectEqual(
    AureaConnectLabels.label(.available, lang: "xx"),
    "接続する")
expectEqual(AureaConnectRowState.preparing.buttonLabel,
            "準備中")
expect(AureaConnectCatalog.canMarkConnected(connectX))
expect(AureaConnectCatalog.canMarkConnected(connectGmail))
expect(!AureaConnectCatalog.canMarkConnected(connectPartner))
expect(!AureaConnectCatalog.canEnableInApp(
    connectX, consent: false, keyEntered: true))
expect(AureaConnectCatalog.canEnableInApp(
    connectX, consent: true, keyEntered: false))
expect(!AureaConnectCatalog.canEnableInApp(
    connectGmail, consent: true, keyEntered: false))
expect(AureaConnectCatalog.canEnableInApp(
    connectGmail, consent: true, keyEntered: true))
expect(!AureaConnectCatalog.canEnableInApp(
    connectPartner, consent: true, keyEntered: true))
expect(AureaConnectCatalog.keyLooksValid("abcd1234"))
expect(!AureaConnectCatalog.keyLooksValid("ab"))
expect(!AureaConnectCatalog.keyLooksValid("ab cd1234"))
expectEqual(AureaConnectCatalog.updatedConnected(
    [], item: connectX, mark: true), ["x"])
expectEqual(AureaConnectCatalog.updatedConnected(
    ["x"], item: connectX, mark: false), [])
expectEqual(AureaConnectCatalog.updatedConnected(
    [], item: connectGmail, mark: true), ["gmail"])
expectEqual(AureaConnectCatalog.updatedConnected(
    [], item: connectPartner, mark: true), [])
expectEqual(AureaConnectCatalog.grouped(
    query: "", connectedOnly: false,
    connected: []).flatMap(\.items).count, 528)
expectEqual(AureaConnectCatalog.grouped(
    query: "", connectedOnly: true,
    connected: ["x", "gmail", "binance"])
    .flatMap(\.items).map(\.id).sorted(),
    ["gmail", "x"])
expect(AureaConnectCatalog.grouped(
    query: "YouTube", connectedOnly: false,
    connected: []).flatMap(\.items)
    .contains { $0.id == "youtube" })
expect(AureaConnectCatalog.grouped(
    query: "存在しないサービス", connectedOnly: false,
    connected: []).isEmpty)
expectEqual(AureaConnectCatalog.encodeConnected(
    ["x", "note"]), "note,x")
expectEqual(AureaConnectCatalog.decodeConnected(
    "x,gmail,unknown-id"), ["x", "gmail"])
expect(AureaConnectCatalog.recordNotice
    .contains("このiPhoneの中だけの記録"))
expect(AureaConnectCatalog.consentText
    .contains("パスワードはチャットに"))
expectEqual(AureaConnectCatalog.completeLabel,
            "このスマホで有効化する")

// Connector brand logos (189 shown after the
// 2026-12-27 prune to 528 entries).
expectEqual(AureaConnectLogos.count, 189)
expect(AureaConnectLogos.logo(for: "gmail") != nil)
expect(AureaConnectLogos.logo(for: "youtube") != nil)
expect(AureaConnectLogos.logo(for: "paypay") == nil)
expectEqual(AureaConnectLogos.byID.keys.filter { id in
    AureaConnectCatalog.items.contains { $0.id == id }
}.count, 189)
expect(AureaConnectLogos.byID.values.allSatisfy {
    $0.fillHex.hasPrefix("#") && $0.fillHex.count == 7
        && !$0.pathData.isEmpty
})
expectEqual(AureaConnectCatalog.title, "コネクタ")


// Build 97: shared space live wiring + PC execution.
expectEqual(AureaAgentNetwork.serverScope(.freeTimeOnly),
            "freebusy")
expectEqual(AureaAgentNetwork.serverScope(.titlesOnly),
            "titles")
expectEqual(AureaAgentNetwork.serverScope(.details),
            "details")
expect(AureaAgentNetwork.canSend(
    signedIn: true, connectionId: "c1",
    text: "来週合わせたい", consented: true,
    emergencyStopped: false))
expect(!AureaAgentNetwork.canSend(
    signedIn: false, connectionId: "c1",
    text: "来週合わせたい", consented: true,
    emergencyStopped: false))
expect(!AureaAgentNetwork.canSend(
    signedIn: true, connectionId: nil,
    text: "来週合わせたい", consented: true,
    emergencyStopped: false))
expect(!AureaAgentNetwork.canSend(
    signedIn: true, connectionId: "c1",
    text: "パスワードはこれ", consented: true,
    emergencyStopped: false))
expect(!AureaAgentNetwork.canSend(
    signedIn: true, connectionId: "c1",
    text: "来週合わせたい", consented: true,
    emergencyStopped: true))
expect(AureaAgentNetwork.inviteRedeemBody(code: "  ")
       == nil)
expectEqual(AureaAgentNetwork.proposalBody(
    connectionId: "c1", text: "来週")["sender_approved"]
    as? Bool, true)
let mine97 = AureaAgentNetwork.parseMine([
    "ok": true, "paused": false,
    "connections": [[
        "id": "c1", "status": "active",
        "other_label": "相手", "my_scope": "freebusy"],
       ["id": "c2", "status": "revoked",
        "other_label": "x", "my_scope": "details"]],
    "proposals": [[
        "id": "p1", "status": "pending",
        "direction": "received", "purpose": "予定の調整",
        "payload": ["title": "空き時間の候補"]],
       ["id": "p2", "status": "pending",
        "direction": "sent", "purpose": "予定の調整",
        "payload": [:]]]])
expectEqual(mine97?.connections.count, 1)
expectEqual(mine97?.received.count, 1)
expectEqual(mine97?.sentPending.count, 1)
expect(AureaAgentNetwork.parseMine(
    ["ok": false]) == nil)
expect(AureaPhonePcLink.canSubmit(
    paired: true, instruction: "資料をまとめて",
    emergencyStopped: false))
expect(!AureaPhonePcLink.canSubmit(
    paired: false, instruction: "資料をまとめて",
    emergencyStopped: false))
expect(!AureaPhonePcLink.canSubmit(
    paired: true, instruction: "パスワードを送って",
    emergencyStopped: false))
expect(!AureaPhonePcLink.canSubmit(
    paired: true, instruction: "資料をまとめて",
    emergencyStopped: true))
let waiting97 = AureaPhonePcLink.parseWaiting([
    "waiting": [[
        "task_id": "t1", "label": "計画の承認",
        "fingerprint": "fp1", "diff": "a.txt"],
       ["label": "idなし"]]])
expectEqual(waiting97.count, 1)
expectEqual(waiting97.first?.fingerprint, "fp1")

// Build 100: voice memo transcripts persist on device.
let stored100 = AureaVoiceMemoReal.encodeStored([
    .init(text: "買い物メモ", seconds: 12),
    .init(text: "次の予定", seconds: 5),
])
let decoded100 = AureaVoiceMemoReal.decodeStored(stored100)
expectEqual(decoded100.count, 2)
expectEqual(decoded100.first?.text, "買い物メモ")
expectEqual(decoded100.last?.seconds, 5)
expect(AureaVoiceMemoReal.decodeStored(nil).isEmpty)
expect(AureaVoiceMemoReal.decodeStored("壊れた行").isEmpty)

// すぐAUREAを出す入口 (preparing, 2026-12-25): one talk
// URL for widget/control/lock screen, emergency stop
// blocks a fresh start, guide covers every shortest entry
// and says why a browser-open overlay cannot exist.
expect(AureaQuickTalk.isTalkURL(
    URL(string: "aurea://talk")!))
expect(!AureaQuickTalk.isTalkURL(
    URL(string: "aurea://ask")!))
expect(!AureaQuickTalk.isTalkURL(
    URL(string: "aurea://auth-callback")!))
expect(AureaQuickTalk.canStart(emergencyStopped: false))
expect(!AureaQuickTalk.canStart(emergencyStopped: true))
expect(AureaQuickTalk.cannotNote.contains("iOSの仕様"))
expect(AureaQuickTalk.cannotNote.contains("ブラウザ"))
expect(AureaQuickTalk.emergencyNote.contains("緊急停止中"))
for word in ["サイドボタン", "ロック画面", "ホーム画面",
             "コントロール", "アクションボタン", "背面タップ",
             "Siri", "Safari"] {
    expect(AureaQuickTalk.routes.contains {
        $0.0.contains(word) || $0.1.contains(word)
    })
}
expect(AureaQuickTalk.routes.count == 8)
expect(AureaQuickTalk.menuLabel.contains("準備中"))

// Long-bubble fold (2026-12-26): over-threshold bubbles
// collapse with 続きを読む; short ones are untouched.
let longBubble = String(repeating: "あ", count: 700)
expect(AureaChatUx.isLongBubble(longBubble))
expect(!AureaChatUx.isLongBubble("短い返事だよ。"))
expectEqual(AureaChatUx.collapsedBubbleText(longBubble).count,
            AureaChatUx.longBubblePreviewCount + 1)
expectEqual(AureaChatUx.collapsedBubbleText("短い返事だよ。"),
            "短い返事だよ。")
expectEqual(AureaChatUx.readMoreLabel, "続きを読む")
