// Tests for AureaImprove7 (2026-12-27, 準備中):
// remembered app recipes (templates + taught, share
// opt-in, no personal info), frequency-capped
// proactive suggestions (OFF-able, location consent),
// voice barge-in / backchannel, and the offline
// minimum (memo / reminder / plain conversation,
// sync only after reconnect + approval).
import Foundation

typealias I7 = AureaImprove7

// 1. Templates exist for the named popular apps and
// one phrase matches them.
expect(I7.templates.contains { $0.appName == "ロピア" })
expect(I7.templates.contains {
    $0.appName == "業務スーパー"
})
expectEqual(
    I7.matchRecipe("ロピアでいつもの",
                   userRecipes: [])?.appName,
    "ロピア")
expectEqual(
    I7.matchRecipe("業務スーパーでいつものお願い",
                   userRecipes: [])?.appName,
    "業務スーパー")
expect(I7.matchRecipe("今日はいい天気ですね",
                      userRecipes: []) == nil)

// Taught recipe: saved, replayed, user wins.
let taught = I7.Recipe(
    id: "u1", appName: "ロピア", title: "私のロピア",
    trigger: "ロピアでいつもの",
    steps: ["アプリを開く", "クーポンを見る",
            "購入する"],
    source: "user", shareOptIn: false)
let saved = I7.upsert(taught, into: [])
expect(saved != nil)
expectEqual(
    I7.matchRecipe("ロピアでいつもの",
                   userRecipes: saved ?? [])?.title,
    "私のロピア")
let roundTrip = I7.decodeRecipes(
    I7.encodeRecipes(saved ?? []))
expectEqual(roundTrip.count, 1)
expectEqual(roundTrip.first?.steps.count, 3)

// Personal info can never enter a recipe or share.
var bad = taught
bad.steps = ["パスワードを入力する"]
expect(!I7.validate(bad).isEmpty)
expect(I7.upsert(bad, into: []) == nil)
expect(I7.containsPersonalInfo("連絡先は090-1234-5678"))
expect(I7.shareText(taught) == nil)
var shared = taught
shared.shareOptIn = true
expect(I7.shareText(shared) != nil)
shared.steps = ["電話は090-1234-5678へ"]
expect(I7.shareText(shared) == nil)

// Execution goal keeps approval steps gated.
let goal = I7.executionGoal(taught)
expect(goal.contains("承認カードで止めて"))
expect(goal.contains("購入する（承認が必要）"))
expect(I7.matchRecipe(goal, userRecipes: [taught])
       == nil)

// 5. Proactive: capped, quiet, OFF-able, consent.
let settings = I7.SuggestSettings()
if case .suggest = I7.decideSuggestion(
    context: .shopping, contextFromLocation: false,
    settings: settings, hour: 10, shownToday: 0,
    hoursSinceLast: nil) {
    expect(true)
} else { expect(false, "shopping suggestion") }
var off = settings
off.enabled = false
expectEqual(
    I7.decideSuggestion(
        context: .shopping, contextFromLocation: false,
        settings: off, hour: 10, shownToday: 0,
        hoursSinceLast: nil),
    .suppressed(.disabled))
expectEqual(
    I7.decideSuggestion(
        context: .shopping, contextFromLocation: true,
        settings: settings, hour: 10, shownToday: 0,
        hoursSinceLast: nil),
    .suppressed(.locationNoConsent))
expectEqual(
    I7.decideSuggestion(
        context: .travel, contextFromLocation: false,
        settings: settings, hour: 23, shownToday: 0,
        hoursSinceLast: nil),
    .suppressed(.quietHours))
expectEqual(
    I7.decideSuggestion(
        context: .travel, contextFromLocation: false,
        settings: settings, hour: 10, shownToday: 3,
        hoursSinceLast: nil),
    .suppressed(.dailyCap))
expectEqual(
    I7.decideSuggestion(
        context: .morning, contextFromLocation: false,
        settings: settings, hour: 8, shownToday: 1,
        hoursSinceLast: 1),
    .suppressed(.tooSoon))

// 6. Voice: default label, fixed reading, barge-in.
expectEqual(I7.defaultVoiceLabel, "自然で人間らしい声")
expectEqual(I7.brandReading, "オーリア")
expectEqual(
    AureaSpeechReading.normalize("AUREAです"),
    "オーリアです")
expectEqual(
    I7.decideBargeIn(heard: "止めて", speaking: true,
                     bargeInEnabled: false,
                     emergencyStopped: false),
    .stopNow)
expectEqual(
    I7.decideBargeIn(heard: "うん", speaking: true,
                     bargeInEnabled: true,
                     emergencyStopped: false),
    .keepSpeakingBackchannel)
expectEqual(
    I7.decideBargeIn(heard: "それは違うと思う",
                     speaking: true,
                     bargeInEnabled: true,
                     emergencyStopped: false),
    .interruptAndHandle)
expectEqual(
    I7.decideBargeIn(heard: "それは違うと思う",
                     speaking: true,
                     bargeInEnabled: false,
                     emergencyStopped: false),
    .keepSpeaking)
expect(I7.assistantBackchannel(
    userSpeakingSeconds: 3, secondsSinceLast: nil,
    turnIndex: 0) == nil)
expect(I7.assistantBackchannel(
    userSpeakingSeconds: 12, secondsSinceLast: nil,
    turnIndex: 1) != nil)
expect(I7.assistantBackchannel(
    userSpeakingSeconds: 12, secondsSinceLast: 5,
    turnIndex: 1) == nil)

// 7. Offline minimum: memo, reminder, conversation.
var items: [I7.OfflineItem] = []
let memo = I7.handleLocal(
    "メモして 牛乳を買う", items: items, nowMs: 1000)
expect(memo != nil)
items = memo?.items ?? items
expectEqual(items.count, 1)
expectEqual(I7.pendingSync(items).count, 1)
let list = I7.handleLocal(
    "メモ見せて", items: items, nowMs: 2000)
expect(list?.reply.contains("牛乳を買う") ?? false)
let rem = I7.handleLocal(
    "30分後に薬をリマインドして", items: items,
    nowMs: 1000)
items = rem?.items ?? items
expectEqual(
    I7.dueReminders(items, nowMs: 1000).count, 0)
expectEqual(
    I7.dueReminders(
        items, nowMs: 1000 + 31 * 60_000).count, 1)
expect(I7.handleLocal("こんにちは", items: items,
                      nowMs: 0) != nil)
expect(I7.handleLocal("最新のニュースを調べて",
                      items: items, nowMs: 0) == nil)
expect(!I7.maySync(online: false, approved: true,
                   emergencyStopped: false))
expect(!I7.maySync(online: true, approved: false,
                   emergencyStopped: false))
expect(I7.maySync(online: true, approved: true,
                  emergencyStopped: false))
expectEqual(
    I7.pendingSync(I7.markSynced(items)).count, 0)
let itemsRoundTrip = I7.decodeOfflineItems(
    I7.encodeOfflineItems(items))
expectEqual(itemsRoundTrip.count, items.count)

finish("AureaImprove7Tests")
