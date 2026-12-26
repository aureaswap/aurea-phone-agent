// Tests for AureaUsageDisplay (2026-12-26): profile
// big-number cards. Real numbers only; unreadable
// values show "—", a real 0 shows as 0. Dummy data
// only, shaped like the public learning history.
import Foundation

// MARK: - Formatting

expectEqual(AureaUsageDisplay.formatCount(706_415),
            "706,415")
expectEqual(AureaUsageDisplay.formatCount(150_018_067),
            "150,018,067")
expectEqual(AureaUsageDisplay.formatCount(0), "0")
expectEqual(AureaUsageDisplay.formatCount(999), "999")
expectEqual(AureaUsageDisplay.formatCount(1_000),
            "1,000")
expectEqual(AureaUsageDisplay.formatCount(nil), "—")
expectEqual(AureaUsageDisplay.formatCount(-1), "—")

expectEqual(AureaUsageDisplay.compactCount(150_018_067),
            "約1.5億")
expectEqual(AureaUsageDisplay.compactCount(706_415),
            "約70.6万")
expectEqual(AureaUsageDisplay.compactCount(100_000_000),
            "約1億")
expectEqual(AureaUsageDisplay.compactCount(0), "0")
expectEqual(AureaUsageDisplay.compactCount(nil), "—")

expectEqual(AureaUsageDisplay.formatCredits(0), "0")
expectEqual(AureaUsageDisplay.formatCredits(12.5),
            "12.5")
expectEqual(AureaUsageDisplay.formatCredits(nil), "—")
expectEqual(AureaUsageDisplay.formatCredits(-1), "—")
expectEqual(
    AureaUsageDisplay.formatCredits(.infinity), "—")

// MARK: - Learning history JSON

let history = """
{"points":[
 {"date_utc":"2026-12-24","kb_live":700000,
  "tokens":148000000},
 {"date_utc":"2026-12-25","kb_live":706415,
  "tokens":150018067},
 {"date_utc":"not-a-date","kb_live":999999999,
  "tokens":999999999}
]}
"""
let learning = AureaUsageDisplay.parseLearningHistory(
    Data(history.utf8))
expectEqual(learning?.knowledgeCount, 706_415)
expectEqual(learning?.tokenCount, 150_018_067)
expectEqual(learning?.date, "2026-12-25")
expectEqual(learning?.knowledgeText, "706,415")
expectEqual(learning?.tokenText, "約1.5億")
expectEqual(learning?.tokenExactText, "150,018,067")
expectEqual(learning?.asOfLine, "2026-12-25時点")

// Missing fields stay absent ("—"), never invented.
let partial = AureaUsageDisplay.parseLearningHistory(
    Data(#"{"points":[{"date_utc":"2026-12-25"}]}"#.utf8))
expect(partial != nil)
expectEqual(partial?.knowledgeText, "—")
expectEqual(partial?.tokenText, "—")

// A real 0 in the JSON shows as 0.
let zeroHistory = AureaUsageDisplay
    .parseLearningHistory(Data(
        #"{"points":[{"date_utc":"2026-12-25","kb_live":0,"tokens":0}]}"#
            .utf8))
expectEqual(zeroHistory?.knowledgeText, "0")
expectEqual(zeroHistory?.tokenText, "0")

// Broken / empty payloads parse to nil (-> "—").
expect(AureaUsageDisplay.parseLearningHistory(
    Data("not json".utf8)) == nil)
expect(AureaUsageDisplay.parseLearningHistory(
    Data(#"{"points":[]}"#.utf8)) == nil)
expect(AureaUsageDisplay.parseLearningHistory(
    Data(#"{}"#.utf8)) == nil)
expect(AureaUsageDisplay.isValidDateKey("2026-12-25"))
expect(!AureaUsageDisplay.isValidDateKey("2026-13-01"))
expect(!AureaUsageDisplay.isValidDateKey("2026/12/25"))

// MARK: - Plan display (AureaPlanCard.State reuse)

var planState = AureaPlanCard.State()
planState.signedIn = true
planState.registered = true
planState.weeklyUsedPct = 42
planState.weeklyResetLabel = "12月28日"
planState.balance = 8
let plan = AureaUsageDisplay.planDisplay(planState)
expectEqual(plan.weeklyPctText, "42%")
expectEqual(plan.weeklyFraction, 0.42)
expectEqual(plan.weeklyRemainingText, "残り58%")
expectEqual(plan.resetLine,
            "1週間の上限は12月28日にリセットされます")
expectEqual(plan.balanceText, "8")
expectEqual(plan.balanceSub, "有効期限なし")

// Real 0% / 0 credits show as 0, not "—".
var zeroState = AureaPlanCard.State()
zeroState.signedIn = true
zeroState.registered = true
zeroState.weeklyUsedPct = 0
zeroState.balance = 0
let zeroPlan = AureaUsageDisplay.planDisplay(zeroState)
expectEqual(zeroPlan.weeklyPctText, "0%")
expectEqual(zeroPlan.weeklyFraction, 0)
expectEqual(zeroPlan.balanceText, "0")

// Not loaded / signed out: "—", no invented number.
let loadingPlan = AureaUsageDisplay.planDisplay(nil)
expectEqual(loadingPlan.weeklyPctText, "—")
expect(loadingPlan.weeklyFraction == nil)
expectEqual(loadingPlan.balanceText, "—")
var signedOut = AureaPlanCard.State()
signedOut.signedIn = false
let signedOutPlan = AureaUsageDisplay
    .planDisplay(signedOut)
expectEqual(signedOutPlan.weeklyPctText, "—")
expectEqual(signedOutPlan.balanceText, "—")
expect(signedOutPlan.balanceSub.contains("サインイン"))

// MARK: - Weekly reset date (Monday 00:00 UTC)

func utcDate(_ year: Int, _ month: Int, _ day: Int,
             _ hour: Int = 0) -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone =
        TimeZone(secondsFromGMT: 0) ?? .current
    return calendar.date(from: DateComponents(
        year: year, month: month, day: day,
        hour: hour)) ?? Date(timeIntervalSince1970: 0)
}

// 2026-12-26 is a Saturday, 12-28 the next Monday.
expectEqual(AureaUsageDisplay.resetDateLabel(
    from: utcDate(2026, 12, 26, 3)), "12月28日")
expectEqual(AureaUsageDisplay.resetDateLabel(
    from: utcDate(2026, 12, 27, 23)), "12月28日")
// Monday before 00:00 cannot exist; Monday 00:00 sharp
// is the reset moment, so the next one is a week on.
expectEqual(AureaUsageDisplay.resetDateLabel(
    from: utcDate(2026, 12, 28)), "1月4日")
expectEqual(AureaUsageDisplay.resetDateLabel(
    from: utcDate(2026, 12, 28, 12)), "1月4日")
expectEqual(
    AureaUsageDisplay.nextWeeklyReset(
        from: utcDate(2026, 12, 26, 3)),
    utcDate(2026, 12, 28))
expect(AureaUsageDisplay.resetLine(
    label: nil, now: utcDate(2026, 12, 26, 3))
    .contains("12月28日（月曜00:00 UTC）"))

// MARK: - Copy revenue (real 0, 準備中)

expectEqual(AureaUsageDisplay.copyRevenueText, "0")
expectEqual(AureaUsageDisplay.copyPeopleText, "0")
expect(AureaUsageDisplay.copyPreparing)
expect(AureaUsageDisplay.copyNote.contains("準備中"))
expect(AureaPreparingHub.item("usage_display") != nil)
expect(AureaPreparingHub.item("usage_display")?
    .preparing == true)

// MARK: - 話して貯まる display判定

expectEqual(AureaUsageDisplay.talkDisplay(nil),
            .loading)
expectEqual(AureaUsageDisplay.talkDisplay(
    .signInRequired), .signInRequired)
expectEqual(AureaUsageDisplay.talkDisplay(
    .signInRequired).valueText, "—")
expectEqual(AureaUsageDisplay.talkDisplay(
    .unavailable).valueText, "—")

// Signed-in real summary: amounts show, 0 as 0.
let talkZero = AureaUsageDisplay.talkDisplay(
    .loaded(months: [], granted: false))
expectEqual(talkZero.valueText, "0")
let talkMonth = AureaTalkCashback.Month(
    month: "2026-12", contributionPoints: 25,
    creditsProvisional: nil, pointsProvisional: nil,
    aurProvisional: nil)
let talkAmount = AureaUsageDisplay.talkDisplay(
    .loaded(months: [talkMonth], granted: false))
expectEqual(talkAmount.valueText, "25")
expect(talkAmount.subLine.contains("クレジット"))

// MARK: - 16言語ラベル

expectEqual(AureaUsageDisplay.labelKeys.count, 16)
expectEqual(AureaUsageDisplay.labels.count, 16)
for key in AureaUsageDisplay.labelKeys {
    let row = AureaUsageDisplay.labels[key] ?? []
    expectEqual(row.count, 12)
    expect(row.allSatisfy { !$0.isEmpty })
}
expectEqual(AureaUsageDisplay.label("ja", 0),
            "利用枠・学習・収益")
expectEqual(AureaUsageDisplay.label("ja", 11), "準備中")
expectEqual(AureaUsageDisplay.label("xx", 0),
            AureaUsageDisplay.label("en", 0))
