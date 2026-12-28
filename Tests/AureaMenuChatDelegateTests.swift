// Tests for AureaMenuChatDelegate (2026-12-27):
// every menu item is reachable from chat, approval
// items never open directly, questions fall through.
import Foundation

// Coverage: all 52 menu items have keywords.
expectEqual(AureaMenuLabels.items.count, 52)
let covered = Set(
    AureaMenuChatDelegate.keywords.map(\.id))
expectEqual(covered.count, 52)
for item in AureaMenuLabels.items {
    expect(covered.contains(item.id))
}

// Open items execute immediately.
expectEqual(
    AureaMenuChatDelegate.parse("通知一覧を見せて")?.itemId,
    "agentNotifications")
expectEqual(
    AureaMenuChatDelegate.parse("通知一覧を見せて")?.mode,
    .preparing)
expectEqual(
    AureaMenuChatDelegate.parse(
        "チェックインしてポイント受け取って")?.itemId,
    "services")
expectEqual(
    AureaMenuChatDelegate.parse(
        "チェックインしてポイント受け取って")?.mode,
    .open)
expectEqual(
    AureaMenuChatDelegate.parse("画面共有を始めて")?.mode,
    .open)
expectEqual(
    AureaMenuChatDelegate.parse("今日のまとめを見せて")?.itemId,
    "today")
expectEqual(
    AureaMenuChatDelegate.parse("招待コードを出して")?.mode,
    .open)

// Approval items: send / pay / delete / contract.
for text in [
    "友達にメッセージ送って",
    "容量クリーンアップして",
    "クレジットをチャージして",
    "アカウント一括作成して",
    "位置情報を共有して",
    "LINEで送って",
    "コネクタ連携して",
    "クラウドWindowsを始めて",
] {
    expectEqual(
        AureaMenuChatDelegate.parse(text)?.mode,
        .approval)
}

// Preparing items say so, never fake execution.
expectEqual(
    AureaMenuChatDelegate.parse("無料特典を見せて")?.mode,
    .preparing)
expectEqual(
    AureaMenuChatDelegate.parse("作品ギャラリーを開いて")?.mode,
    .preparing)
let preparingText = AureaMenuChatDelegate.planText(
    .init(itemId: "freeBenefits", mode: .preparing))
expect(preparingText.contains("準備中"))
expect(preparingText.contains("実行できたとは言いません"))

// Emergency stop is instant, even without a verb.
expectEqual(
    AureaMenuChatDelegate.parse("緊急停止")?.mode,
    .emergency)
expectEqual(
    AureaMenuChatDelegate.parse("全部止めて")?.itemId,
    "emergencyStop")

// Questions and ordinary chat fall through.
expect(AureaMenuChatDelegate.parse(
    "通知一覧とは何？") == nil)
expect(AureaMenuChatDelegate.parse(
    "クレジットって何？") == nil)
expect(AureaMenuChatDelegate.parse(
    "今日はいい天気だね") == nil)
expect(AureaMenuChatDelegate.parse(
    "明日の天気は？") == nil)
expect(AureaMenuChatDelegate.parse("") == nil)

// Longest keyword wins.
expectEqual(
    AureaMenuChatDelegate.parse("お知らせを見せて")?.itemId,
    "notices")
expectEqual(
    AureaMenuChatDelegate.parse(
        "承認待ち一覧を見せて")?.itemId,
    "approvals")
