// Tests for AureaAgentNotifications (2026-12-26):
// both directions, all kinds, unread / read,
// filters, 入力待ち判定 and the emergency-stop
// send gate. Real notifications are 0 and nothing
// sends or executes.
import Foundation

typealias Notifications = AureaAgentNotifications

expect(Notifications.realItems.isEmpty)
expect(Notifications.note.contains("実通知"))
expect(Notifications.note.contains("準備中"))
expect(Notifications.note.contains("送信・承認・実行はしません"))
expect(Notifications.sampleLabel.contains("サンプル"))
expect(Notifications.realCountLine.contains("0件"))
expectEqual(Notifications.title, "通知一覧")
expectEqual(Notifications.preparing, "準備中")

// Directions and kinds.
expectEqual(
    Notifications.Direction.allCases.map(\.label),
    ["エージェントから", "あなたから"])
expectEqual(
    Notifications.Kind.allCases.map(\.label),
    ["完了", "確認待ち", "失敗", "提案",
     "指示", "承認", "却下", "返信"])
for kind in [Notifications.Kind.completed,
             .confirmationWaiting, .failed, .proposal] {
    expect(kind.allows(.agent))
    expect(!kind.allows(.user))
}
for kind in [Notifications.Kind.instruction,
             .approved, .rejected] {
    expect(kind.allows(.user))
    expect(!kind.allows(.agent))
}
expect(Notifications.Kind.reply.allows(.agent))
expect(Notifications.Kind.reply.allows(.user))

// Samples: both directions, every kind, all
// labelled サンプル, direction/kind consistent.
let samples = Notifications.sampleItems
expectEqual(samples.count, 9)
expect(samples.allSatisfy { $0.sample })
expect(samples.allSatisfy {
    $0.title.contains("サンプル")
        && $0.body.contains("サンプル")
})
expect(samples.allSatisfy {
    $0.kind.allows($0.direction)
})
expectEqual(Set(samples.map(\.kind)),
            Set(Notifications.Kind.allCases))
expectEqual(Set(samples.map(\.direction)),
            Set(Notifications.Direction.allCases))
expectEqual(Set(samples.map(\.id)).count, samples.count)

// 入力待ち判定: only agent confirmation-waiting.
expectEqual(Notifications.needsInputCount(samples), 1)
let waiting = samples.first { $0.needsInput }!
expectEqual(waiting.direction, .agent)
expectEqual(waiting.kind, .confirmationWaiting)
expect(waiting.needsDecision)
let proposal = samples.first { $0.kind == .proposal }!
expect(!proposal.needsInput)
expect(proposal.needsDecision)
expect(samples.filter { $0.direction == .user }
    .allSatisfy { !$0.needsInput && !$0.needsDecision })

// Order: 入力待ち first, then newest first.
let ordered = Notifications.sorted(samples)
expectEqual(ordered.first?.id, waiting.id)
expectEqual(
    Array(ordered.dropFirst()).map(\.createdAt),
    Array(ordered.dropFirst()).map(\.createdAt)
        .sorted(by: >))

// Filters.
expectEqual(
    Notifications.filtered(samples, filter: .all).count, 9)
expectEqual(
    Notifications.filtered(samples, filter: .unread).count,
    Notifications.unreadCount(samples))
expect(Notifications.filtered(samples, filter: .unread)
    .allSatisfy { !$0.isRead })
expectEqual(
    Notifications.filtered(samples, filter: .needsInput)
        .map(\.id),
    [waiting.id])
expect(Notifications.filtered(samples, filter: .fromAgent)
    .allSatisfy { $0.direction == .agent })
expect(Notifications.filtered(samples, filter: .fromUser)
    .allSatisfy { $0.direction == .user })
expectEqual(
    Notifications.Filter.allCases.map(\.label),
    ["すべて", "未読", "入力待ち",
     "エージェントから", "あなたから"])

// 未読 / 既読.
expectEqual(Notifications.unreadCount(samples), 3)
let oneRead = Notifications.markRead(
    samples, id: waiting.id)
expectEqual(Notifications.unreadCount(oneRead), 2)
expect(oneRead.first { $0.id == waiting.id }!.isRead)
expectEqual(
    Notifications.markRead(samples, id: "unknown"),
    samples)
let allRead = Notifications.markAllRead(samples)
expectEqual(Notifications.unreadCount(allRead), 0)
expect(allRead.allSatisfy { $0.isRead })
// Marking read never changes the 入力待ち判定.
expectEqual(Notifications.needsInputCount(allRead), 1)

// Send gate: emergency stop blocks every user
// send, agent-only kinds are invalid, instruction
// and reply need text, and even a ready send only
// reports 準備中.
for kind in [Notifications.Kind.instruction, .approved,
             .rejected, .reply] {
    expectEqual(Notifications.sendGate(
        kind: kind, emergencyStopped: true),
        .blockedEmergencyStop)
    expectEqual(Notifications.sendGate(
        kind: kind, emergencyStopped: false),
        .readyPreparing)
}
for kind in [Notifications.Kind.completed,
             .confirmationWaiting, .failed, .proposal] {
    expectEqual(Notifications.sendGate(
        kind: kind, emergencyStopped: false),
        .blockedInvalidKind)
    expectEqual(Notifications.sendGate(
        kind: kind, emergencyStopped: true),
        .blockedEmergencyStop)
}
expectEqual(Notifications.sendGate(
    kind: .reply, hasInput: false,
    emergencyStopped: false), .blockedEmptyInput)
expectEqual(Notifications.sendGate(
    kind: .instruction, hasInput: false,
    emergencyStopped: false), .blockedEmptyInput)
expectEqual(Notifications.sendGate(
    kind: .approved, hasInput: false,
    emergencyStopped: false), .readyPreparing)
expect(Notifications.sendNotice(
    .blockedEmergencyStop, kind: .reply)
    .contains("送信できません"))
expect(Notifications.sendNotice(
    .readyPreparing, kind: .approved)
    .contains("実送信・実実行はしません（準備中）"))
expect(Notifications.emergencyLine(
    emergencyStopped: true).contains("全て止まっています"))
expect(Notifications.approvalTitle.contains("サンプル"))

expectEqual(Notifications.labels.count, 16)
expect(Notifications.labels.values.allSatisfy {
    $0.count == 8
})
expectEqual(
    Set(Notifications.labels.keys),
    ["en", "ja", "zh-cn", "zh-tw", "ko", "es", "fr",
     "de", "pt", "ru", "ar", "hi", "id", "vi", "th",
     "tr"])
expectEqual(Notifications.labels["ja"]?.first, "通知一覧")

let notificationsHubIds =
    Set(AureaPreparingHub.items.map(\.id))
expect(notificationsHubIds.contains("agent_notifications"))
expectEqual(AureaPreparingHub.items.count, 44)
