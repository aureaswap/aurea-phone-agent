// Tests for AureaFriends (2026-12-25): friend add,
// LINE-style messaging preview, AI assist, safety,
// and the 10 extra preparing items. Nothing sends.
import Foundation

expectEqual(AureaFriends.AddMethod.allCases.count, 3)
expectEqual(AureaFriends.plus.count, 10)
expectEqual(AureaFriends.plusItem("agent_coord")?.title,
            "相手のAIと調整")
expectEqual(AureaFriends.plusItem("room_3d")?.title,
            "3Dの部屋で集まる")
expect(AureaFriends.note.contains("0人"))
expect(AureaFriends.sampleLabel.contains("サンプル"))

let masked = AureaFriends.maskPersonal(
    "電話は090-1234-5678、〒123-4567、a@example.com")
expect(!masked.contains("090"))
expect(!masked.contains("123-4567"))
expect(!masked.contains("example.com"))

expectEqual(AureaFriends.sendGate(
    isFriend: true, confirmed: true, emergencyStopped: true),
    .blockedEmergencyStop)
expectEqual(AureaFriends.sendGate(
    isFriend: false, confirmed: true, emergencyStopped: false),
    .blockedNotFriend)
expectEqual(AureaFriends.sendGate(
    isFriend: true, confirmed: false, emergencyStopped: false),
    .blockedNoConfirm)
expectEqual(AureaFriends.sendGate(
    isFriend: true, confirmed: true, emergencyStopped: false),
    .readyPreparing)
expect(AureaFriends.gateNotice(.readyPreparing)
    .contains("準備中"))

let hubIds = Set(AureaPreparingHub.items.map(\.id))
expect(!hubIds.contains("friends"))
for item in AureaFriends.plus {
    expect(hubIds.contains(item.id))
}

// AureaChatLineUi (2026-12-25): stamp row, menu grid,
// link preview, AI suggestions, header icons, memo.
expectEqual(AureaChatLineUi.faceStamps.count, 2)
expect(AureaChatLineUi.moreStamps.isEmpty)
expectEqual(AureaChatLineUi.toggleStamp(
    current: nil, tapped: "👍"), "👍")
expect(AureaChatLineUi.toggleStamp(
    current: "👍", tapped: "👍") == nil)
expectEqual(AureaChatLineUi.menuGrid.map(\.id),
    ["copy", "partial", "memo", "delete", "reply",
     "forward", "note", "announce", "report",
     "screenshot", "calendar", "reserve", "share",
     "remind", "recall", "team"])
expectEqual(AureaChatLineUi.menuGrid
    .filter(\.preparing).map(\.id),
    ["delete", "forward", "note", "report",
     "screenshot", "calendar", "reserve"])
expect(AureaChatLineUi.menuGrid.filter(\.preparing)
    .allSatisfy { $0.noteJa.contains("準備中") })
expect(!AureaChatLineUi.aiChatExtraIds.contains("copy"))
let preview = AureaChatLineUi.linkPreview(
    "これ見て https://aureaswap.com/ai （サンプル）")
expectEqual(preview?.host, "aureaswap.com")
expectEqual(preview?.url, "https://aureaswap.com/ai")
expect(AureaChatLineUi.linkPreview("リンクなし") == nil)
expect(AureaChatLineUi.linkPreview(
    "https://localhost/path") == nil)
expectEqual(AureaChatLineUi.aiSuggestions
    .map { $0.label(lang: "ja") },
    ["お願い", "日程調整", "返信提案", "話題提案"])
expectEqual(AureaChatLineUi.aiSuggestion("ask")?
    .label(lang: "en"), "Ask")
expectEqual(AureaChatLineUi.aiSuggestion("ask")?
    .label(lang: "ko"), "お願い")
expectEqual(AureaChatLineUi.headerActions.map(\.id),
    ["search", "call", "calendar", "menu"])
expect(AureaChatLineUi.headerActions
    .allSatisfy(\.preparing))
var memos: [String] = []
memos = AureaChatLineUi.addMemo(memos, " 一つ目\nメモ ")
memos = AureaChatLineUi.addMemo(memos, "二つ目")
expectEqual(memos, ["一つ目 メモ", "二つ目"])
expectEqual(AureaChatLineUi.decodeMemos(
    AureaChatLineUi.encodeMemos(memos)), memos)
expectEqual(AureaChatLineUi.announceLineLimit(
    open: false), 1)
