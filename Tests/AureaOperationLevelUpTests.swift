// Tests for AureaOperationLevelUp (2026-12-26, 準備中).
// Same expect style as Tests/AureaVisibleOperationTests.swift;
// run via Scripts/test.sh on a Mac.
import Foundation

typealias Op = AureaOperationLevelUp

// 1. Loading: wait (growing, capped), never proceed/retry;
// past the cap, replan. No marker: proceed.
expect(Op.isLoading(labels: ["読み込み中…"]))
expect(Op.isLoading(labels: ["Please wait"]))
expect(!Op.isLoading(labels: ["送信", "戻る"]))
expectEqual(Op.waitDecision(labels: ["送信"], attempt: 0,
                            waitedSeconds: 0,
                            emergencyStopped: false),
            .proceed)
expectEqual(Op.waitDecision(labels: ["読み込み中"], attempt: 0,
                            waitedSeconds: 0,
                            emergencyStopped: false),
            .wait(seconds: 0.8))
expectEqual(Op.waitDecision(labels: ["読み込み中"], attempt: 1,
                            waitedSeconds: 0.8,
                            emergencyStopped: false),
            .wait(seconds: 1.6))
expectEqual(Op.waitDecision(labels: ["読み込み中"], attempt: 4,
                            waitedSeconds: 8,
                            emergencyStopped: false),
            .wait(seconds: 5.0))
expectEqual(Op.waitDecision(labels: ["読み込み中"], attempt: 5,
                            waitedSeconds: 9,
                            emergencyStopped: false),
            .giveUpReplan)
expectEqual(Op.waitDecision(labels: ["読み込み中"], attempt: 0,
                            waitedSeconds: 12,
                            emergencyStopped: false),
            .giveUpReplan)
expectEqual(Op.waitDecision(labels: ["読み込み中"], attempt: 0,
                            waitedSeconds: 0,
                            emergencyStopped: true),
            .stopped)

// 2. Unchanged screen: similarity and escalation
expectEqual(Op.labelSimilarity(before: ["a", "b"],
                               after: ["b", "a"]), 1)
expectEqual(Op.labelSimilarity(before: [], after: []), 1)
expectEqual(Op.labelSimilarity(before: ["a"], after: []), 0)
let same = ["設定", "Wi-Fi", "Bluetooth"]
expectEqual(Op.unchangedDecision(before: same,
                                 after: ["ホーム", "写真"],
                                 lastAction: .tap,
                                 unchangedCount: 0,
                                 canGoBack: true,
                                 emergencyStopped: false),
            .changed)
expectEqual(Op.unchangedDecision(before: same, after: same,
                                 lastAction: .scrollDown,
                                 unchangedCount: 1,
                                 canGoBack: true,
                                 emergencyStopped: false),
            .reverseScroll)
expectEqual(Op.unchangedDecision(before: same, after: same,
                                 lastAction: .scrollDown,
                                 unchangedCount: 2,
                                 canGoBack: true,
                                 emergencyStopped: false),
            .replan)
expectEqual(Op.unchangedDecision(before: same, after: same,
                                 lastAction: .scrollDown,
                                 unchangedCount: 3,
                                 canGoBack: true,
                                 emergencyStopped: false),
            .abort)
expectEqual(Op.unchangedDecision(before: same, after: same,
                                 lastAction: .tap,
                                 unchangedCount: 1,
                                 canGoBack: true,
                                 emergencyStopped: false),
            .replan)
expectEqual(Op.unchangedDecision(before: same, after: same,
                                 lastAction: .tap,
                                 unchangedCount: 2,
                                 canGoBack: true,
                                 emergencyStopped: false),
            .goBack)
expectEqual(Op.unchangedDecision(before: same, after: same,
                                 lastAction: .back,
                                 unchangedCount: 1,
                                 canGoBack: true,
                                 emergencyStopped: false),
            .abort)
expectEqual(Op.unchangedDecision(before: same, after: same,
                                 lastAction: .tap,
                                 unchangedCount: 1,
                                 canGoBack: true,
                                 emergencyStopped: true),
            .stopped)

// 3. Front app: match proceeds; banner/keyboard over an
// unreadable screen never reads as the wrong app
expectEqual(Op.appDecision(expectedNames: ["設定", "Settings"],
                           observedName: "settings",
                           bannerVisible: true,
                           keyboardVisible: true,
                           onHomeScreen: false,
                           mismatchCount: 0,
                           emergencyStopped: false),
            .proceed)
expectEqual(Op.appDecision(expectedNames: ["設定"],
                           observedName: nil,
                           bannerVisible: true,
                           keyboardVisible: false,
                           onHomeScreen: false,
                           mismatchCount: 0,
                           emergencyStopped: false),
            .waitAndLookAgain)
expectEqual(Op.appDecision(expectedNames: ["設定"],
                           observedName: nil,
                           bannerVisible: false,
                           keyboardVisible: true,
                           onHomeScreen: false,
                           mismatchCount: 0,
                           emergencyStopped: false),
            .waitAndLookAgain)
expectEqual(Op.appDecision(expectedNames: ["設定"],
                           observedName: "写真",
                           bannerVisible: false,
                           keyboardVisible: false,
                           onHomeScreen: false,
                           mismatchCount: 0,
                           emergencyStopped: false),
            .goBack)
expectEqual(Op.appDecision(expectedNames: ["設定"],
                           observedName: "写真",
                           bannerVisible: false,
                           keyboardVisible: false,
                           onHomeScreen: false,
                           mismatchCount: 1,
                           emergencyStopped: false),
            .relaunchExpected)
expectEqual(Op.appDecision(expectedNames: ["設定"],
                           observedName: nil,
                           bannerVisible: false,
                           keyboardVisible: false,
                           onHomeScreen: true,
                           mismatchCount: 0,
                           emergencyStopped: false),
            .relaunchExpected)
expectEqual(Op.appDecision(expectedNames: ["設定"],
                           observedName: "写真",
                           bannerVisible: false,
                           keyboardVisible: false,
                           onHomeScreen: false,
                           mismatchCount: 3,
                           emergencyStopped: false),
            .abort)
expectEqual(Op.appDecision(expectedNames: ["設定"],
                           observedName: "設定",
                           bannerVisible: false,
                           keyboardVisible: false,
                           onHomeScreen: false,
                           mismatchCount: 0,
                           emergencyStopped: true),
            .stopped)

// 4. Input fields: hint/heading/focus/position scoring,
// password never chosen, tie is ambiguous
func field(_ id: String, hint: String, heading: String = "",
           focused: Bool = false, password: Bool = false,
           y: Double = 0.5) -> Op.InputCandidate {
    Op.InputCandidate(id: id, hint: hint,
                      nearbyHeading: heading,
                      isFocused: focused,
                      isPassword: password,
                      isEnabled: true, isVisible: true,
                      x: 0.5, y: y)
}
expectEqual(
    Op.inputDecision(
        query: "検索",
        candidates: [field("a", hint: "検索"),
                     field("b", hint: "名前")],
        emergencyStopped: false),
    .choose(id: "a", score: 50))
expectEqual(
    Op.inputDecision(
        query: "パスワード",
        candidates: [field("p", hint: "パスワード",
                           password: true, focused: true)],
        emergencyStopped: false),
    .none)
expectEqual(
    Op.inputDecision(
        query: "名前",
        candidates: [field("a", hint: "名前"),
                     field("b", hint: "名前")],
        emergencyStopped: false),
    .ambiguous(ids: ["a", "b"]))
// Heading + focus separates two otherwise equal fields
expectEqual(
    Op.inputDecision(
        query: "住所",
        candidates: [
            field("a", hint: "入力", heading: "住所"),
            field("b", hint: "入力", heading: "住所",
                  focused: true),
        ],
        emergencyStopped: false),
    .choose(id: "b", score: 40))
expectEqual(
    Op.inputDecision(query: "検索", candidates: [],
                     emergencyStopped: false),
    .none)
expectEqual(
    Op.inputDecision(
        query: "検索",
        candidates: [field("a", hint: "検索")],
        emergencyStopped: true),
    .stopped)

// 5. Ambiguous tap: same name, no separator -> ask, no tap
func tapField(_ id: String, context: String,
              y: Double) -> Op.TapCandidate {
    Op.TapCandidate(id: id, label: "削除", context: context,
                    x: 0.5, y: y)
}
expectEqual(Op.tapDecision(targetLabel: "削除",
                           candidates: [tapField("a", context: "",
                                                 y: 0.3)],
                           emergencyStopped: false),
            .tap(id: "a"))
expectEqual(Op.tapDecision(
                targetLabel: "削除",
                candidates: [tapField("a", context: "写真",
                                      y: 0.3),
                             tapField("b", context: "メモ",
                                      y: 0.7)],
                emergencyStopped: false),
            .askConfirmation(count: 2))
expectEqual(Op.tapDecision(
                targetLabel: "削除",
                candidates: [tapField("a", context: "写真",
                                      y: 0.3),
                             tapField("b", context: "メモ",
                                      y: 0.7)],
                contextHint: "メモ",
                emergencyStopped: false),
            .tap(id: "b"))
// Upper/lower preference alone is not enough to tap
expectEqual(Op.tapDecision(
                targetLabel: "削除",
                candidates: [tapField("a", context: "",
                                      y: 0.3),
                             tapField("b", context: "",
                                      y: 0.7)],
                preferUpperHalf: true,
                emergencyStopped: false),
            .askConfirmation(count: 2))
expectEqual(Op.tapDecision(targetLabel: "削除",
                           candidates: [],
                           emergencyStopped: false),
            .notFound)
expectEqual(Op.tapDecision(
                targetLabel: "削除",
                candidates: [tapField("a", context: "", y: 0.3)],
                emergencyStopped: true),
            .stopped)

// 6. Checkpoint: completed steps skipped on resume,
// interrupt pauses, emergency stop keeps it stopped,
// send steps need reconfirmation
var run = Op.Checkpoint(totalSteps: 4, kinds: [3: .send])
run.complete(step: 0)
run.complete(step: 1)
run.start(step: 2)
run.pause(.interrupted)
let resumed = run.resume(emergencyStopped: false)
expectEqual(resumed, .resume(step: 2))
run.complete(step: 2)
run.pause(.interrupted)
let reconfirm = run.resume(emergencyStopped: false)
expectEqual(reconfirm, .reconfirmSend(step: 3))
let confirmed = run.confirmSend(step: 3,
                                emergencyStopped: false)
expectEqual(confirmed, .resume(step: 3))
run.complete(step: 3)
let finishedRun = run.resume(emergencyStopped: false)
expectEqual(finishedRun, .done)

// In-flight send at pause time: reconfirm, never auto-redo
var sendRun = Op.Checkpoint(totalSteps: 2, kinds: [0: .send])
sendRun.start(step: 0)
sendRun.pause(.interrupted)
let sendResume = sendRun.resume(emergencyStopped: false)
expectEqual(sendResume, .reconfirmSend(step: 0))
let sendStopped = sendRun.resume(emergencyStopped: true)
expectEqual(sendStopped, .stopped)
let sendConfirm = sendRun.confirmSend(step: 0,
                                      emergencyStopped: true)
expectEqual(sendConfirm, .stopped)

// 7. Visible events: narration per phase, clamped highlight
let before = Op.visibleEvent(phase: .before, action: .tap,
                             label: "送信", x: 1.4, y: -0.2,
                             emergencyStopped: false)
expect(before.narration.contains("これから"))
expect(before.narration.contains("送信"))
expectEqual(before.highlightX, 1)
expectEqual(before.highlightY, 0)
let during = Op.visibleEvent(phase: .during, action: .type,
                             label: "検索", x: 0.5, y: 0.4,
                             emergencyStopped: false)
expect(during.narration.contains("しています"))
expect(during.highlightOpacity > before.highlightOpacity)
let after = Op.visibleEvent(phase: .after, action: .tap,
                            label: "送信", x: nil, y: nil,
                            emergencyStopped: false)
expect(after.narration.contains("終わりました"))
expectEqual(after.highlightRadius, 0)
let failed = Op.visibleEvent(phase: .failed, action: .tap,
                             label: "送信", x: 0.5, y: 0.5,
                             emergencyStopped: false)
expect(failed.narration.contains("できませんでした"))
let halted = Op.visibleEvent(phase: .during, action: .tap,
                             label: "送信", x: 0.5, y: 0.5,
                             emergencyStopped: true)
expect(halted.narration.contains("緊急停止"))
expectEqual(halted.highlightOpacity, 0)

// 8. Approval card: what / where / risk / reversibility
let sendCard = Op.approvalCard(action: .tap, label: "送信",
                               appName: "メール",
                               isSend: true, isPurchase: false,
                               isDelete: false,
                               emergencyStopped: false)
expectEqual(sendCard.what, "送信します")
expectEqual(sendCard.whereText, "メール")
expectEqual(sendCard.risk, .high)
expect(!sendCard.reversible)
expect(sendCard.canApprove)
let scrollCard = Op.approvalCard(action: .scrollDown,
                                 label: "", appName: "",
                                 isSend: false,
                                 isPurchase: false,
                                 isDelete: false,
                                 emergencyStopped: false)
expectEqual(scrollCard.risk, .low)
expect(scrollCard.reversible)
expectEqual(scrollCard.whereText, "今の画面")
let buyCard = Op.approvalCard(action: .tap, label: "購入",
                              appName: "ストア",
                              isSend: false, isPurchase: true,
                              isDelete: false,
                              emergencyStopped: true)
expectEqual(buyCard.risk, .high)
expect(!buyCard.canApprove)

// 9. Frame freshness tiers
expectEqual(Op.frameDecision(ageSeconds: 0,
                             emergencyStopped: false), .fresh)
expectEqual(Op.frameDecision(ageSeconds: 3,
                             emergencyStopped: false), .fresh)
expectEqual(Op.frameDecision(ageSeconds: 5,
                             emergencyStopped: false),
            .agingRequestKeyframe)
expectEqual(Op.frameDecision(ageSeconds: 12,
                             emergencyStopped: false),
            .staleLowerResolution)
expectEqual(Op.frameDecision(ageSeconds: 60,
                             emergencyStopped: false),
            .expiredDoNotUse)
expectEqual(Op.frameDecision(ageSeconds: .nan,
                             emergencyStopped: false),
            .expiredDoNotUse)
expectEqual(Op.frameDecision(ageSeconds: 0,
                             emergencyStopped: true), .stopped)

expectEqual(Op.preparingLabel, "準備中")
finish("AureaOperationLevelUpTests")
