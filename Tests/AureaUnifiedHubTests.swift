// Tests for AureaUnifiedHub (build 101 unified hub).
// Same expect style as the other suites; run via
// Scripts/test.sh.
import Foundation

expectEqual(AureaUnifiedHub.channels.count, 5)
expectEqual(AureaUnifiedHub.channels,
            [.mail, .phone, .friend, .aiDraft,
             .research])
expect(AureaUnifiedHub.lead.contains("メール"))
expect(AureaUnifiedHub.lead.contains("電話"))
expect(AureaUnifiedHub.lead.contains("リサーチ"))
expect(AureaUnifiedHub.note.contains("準備中"))

// Phone: preparing, paid-plan extra, never free.
let phone = AureaUnifiedHub.Channel.phone
expect(phone.isPreparing)
expectEqual(phone.pill, "準備中")
expect(phone.detail.contains("有料プラン"))
expect(phone.detail.contains("無料番号"))
expect(phone.detail.contains("かけられません"))
expect(phone.buttonLabel.contains("準備中"))

// Mail / friend / research are live entrances; the
// AI draft works on device with sending preparing.
expectEqual(AureaUnifiedHub.Channel.mail.pill,
            "利用可能")
expectEqual(AureaUnifiedHub.Channel.friend.pill,
            "利用可能")
expectEqual(AureaUnifiedHub.Channel.research.pill,
            "利用可能")
expect(AureaUnifiedHub.Channel.aiDraft.pill
    .contains("自分のアプリで送信"))
expect(AureaUnifiedHub.Channel.mail.detail
    .contains("aureamail.com"))
expect(AureaUnifiedHub.Channel.mail.detail
    .contains("受信箱"))
expect(AureaUnifiedHub.Channel.friend.detail
    .contains("共同共有"))
for channel in AureaUnifiedHub.channels {
    expect(!channel.heading.isEmpty)
    expect(!channel.detail.isEmpty)
    expect(!channel.buttonLabel.isEmpty)
    expect(!channel.icon.isEmpty)
}

// Mail line: real states only, nothing fabricated.
expectEqual(
    AureaUnifiedHub.mailLine(.issued("a@aureamail.com")),
    "あなたのアドレス: a@aureamail.com")
expect(AureaUnifiedHub.mailLine(.notIssued)
    .contains("未発行"))
expect(AureaUnifiedHub.mailLine(.signInRequired)
    .contains("サインイン"))
expect(AureaUnifiedHub.mailLine(.preparing)
    .contains("準備中"))
expect(AureaUnifiedHub.mailLine(nil).contains("確認中"))

// Draft guard: empty / long / secret / stopped.
expect(AureaUnifiedHub.draftBlockReason(
    text: "明日10時に伺います",
    emergencyStopped: false) == nil)
expect(AureaUnifiedHub.draftBlockReason(
    text: "  ", emergencyStopped: false) != nil)
expect(AureaUnifiedHub.draftBlockReason(
    text: String(repeating: "あ", count: 301),
    emergencyStopped: false) != nil)
expect(AureaUnifiedHub.draftBlockReason(
    text: "パスワードは1234です",
    emergencyStopped: false) != nil)
expect(AureaUnifiedHub.draftBlockReason(
    text: "こんにちは", emergencyStopped: true) != nil)

let prompt = AureaUnifiedHub.draftPrompt(
    text: "明日10時に伺います")
expect(prompt.contains("返信文"))
expect(prompt.contains("明日10時に伺います"))
expect(prompt.count <= 500)

expectEqual(AureaUnifiedHub.cleanedDraft("承知しました"),
            "承知しました")
expectEqual(
    AureaUnifiedHub.cleanedDraft("下書き：承知しました"),
    "承知しました")
expect(AureaUnifiedHub.cleanedDraft("") == nil)
expect(AureaUnifiedHub.cleanedDraft(nil) == nil)
expect(AureaUnifiedHub.cleanedDraft("   ") == nil)

// Research composer text: /swarm route, guarded.
let research = AureaUnifiedHub.researchComposerText(
    topic: "家庭用ロボットの市場")
expect(research?.hasPrefix("/swarm ") == true)
expect(research?.contains("家庭用ロボットの市場") == true)
expect(AureaUnifiedHub.researchComposerText(
    topic: "") == nil)
expect(AureaUnifiedHub.researchComposerText(
    topic: String(repeating: "あ", count: 201)) == nil)
expect(AureaUnifiedHub.researchComposerText(
    topic: "password: abc") == nil)

finish("AureaUnifiedHubTests")
