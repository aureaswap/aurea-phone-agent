// Tests for AureaTalkCashback (2026-12-26):
// deterministic 今日の質問, progress / conversion
// display, summary + claim classification and the
// emergency-stop gate. Amounts only from a real
// signed-in reply; granted: false stays 準備中;
// みんなの答え is still 0件.
import Foundation

typealias Cashback = AureaTalkCashback

expectEqual(Cashback.title, "学習キャッシュバック")
expectEqual(Cashback.preparing, "準備中")
expect(Cashback.note.contains("まだ残高には入っていません"))
expect(Cashback.signInLine.contains("ログイン後"))
expect(Cashback.unavailableLine.contains("接続後"))
expect(Cashback.conversionNote.contains("採用100トークン"))
expect(Cashback.conversionNote.contains("1日の上限は貢献度50"))
expect(Cashback.conversionNote.contains("約2 AUR"))
expect(Cashback.conversionNote.contains("0.05クレジット"))
expect(!Cashback.note.contains("稼げ"))
expect(!Cashback.conversionNote.contains("円"))
expectEqual(Cashback.everyoneRealCount, 0)
expect(Cashback.everyoneNote.contains("まだ0件"))
expect(Cashback.everyoneNote.contains("匿名"))
expect(Cashback.answerNote.contains("端末内だけ"))
expect(Cashback.answerNote.contains("送信されません"))
expect(Cashback.paidPlanNote.contains("準備中"))
expectEqual(Cashback.paidPlanLines.count, 4)
expect(Cashback.paidPlanLines[0].contains("Light $9"))
expect(Cashback.paidPlanLines[3].contains("$249"))
expectEqual(
    Cashback.summaryURL,
    "https://aureaswap.com/api/learning-cashback/summary")
expectEqual(
    Cashback.claimURL,
    "https://aureaswap.com/api/learning-cashback/claim")

// Existing provisional conversion, unchanged.
expectEqual(Cashback.tokensPerContribution, 100)
expectEqual(Cashback.dailyCap, 50)
expectEqual(Cashback.estimateCredits(100), 0.05)
expectEqual(Cashback.estimatePoints(100), 100)
expectEqual(Cashback.estimateAur(100), 2)
expectEqual(Cashback.estimateCredits(0), 0)
expectEqual(Cashback.estimateAur(-5), 0)
expectEqual(Cashback.formatAmount(100), "100")
expectEqual(Cashback.formatAmount(0.05), "0.05")
expectEqual(Cashback.formatAmount(1.5), "1.5")
expectEqual(Cashback.formatAmount(0), "0")
expectEqual(Cashback.formatAmount(.nan), "—")

// Progress to 100.
expectEqual(Cashback.progressFraction(0), 0)
expectEqual(Cashback.progressFraction(50), 0.5)
expectEqual(Cashback.progressFraction(100), 1)
expectEqual(Cashback.progressFraction(250), 1)
expectEqual(Cashback.progressFraction(-1), 0)
expectEqual(Cashback.remainingToGoal(30), 70)
expectEqual(Cashback.remainingToGoal(100), 0)
expect(Cashback.progressLine(30).contains("あと70"))
expect(Cashback.progressLine(130).contains("あと70"))
expectEqual(Cashback.nextGoalFraction(130), 0.3)
expectEqual(Cashback.remainingToNextGoal(200), 0)
expect(Cashback.progressLine(100).contains("到達"))

// Month keys (UTC).
let newYear = Date(timeIntervalSince1970: 1_767_225_600)
expectEqual(Cashback.monthKey(for: newYear), "2026-01")
expectEqual(Cashback.dayKey(for: newYear), "2026-01-01")
expect(Cashback.isValidMonthKey("2026-12"))
expect(!Cashback.isValidMonthKey("2026-13"))
expect(!Cashback.isValidMonthKey("2026-1"))
expect(!Cashback.isValidMonthKey("abc"))

// Parsing months[]: invalid / duplicate / negative
// entries dropped, newest first, provisional kept.
let parsed = Cashback.parseMonths([
    ["month": "2026-11",
     "contribution_points": 40,
     "credits_provisional": 0.02,
     "points_provisional": 40,
     "aur_provisional": 0.8],
    ["month": "2026-12",
     "contribution_points": 12.5],
    ["month": "2026-12",
     "contribution_points": 99],
    ["month": "bad", "contribution_points": 10],
    ["month": "2026-10",
     "contribution_points": -3],
    ["month": "2026-09"],
])
expectEqual(parsed.map(\.month), ["2026-12", "2026-11"])
expectEqual(parsed[0].contributionPoints, 12.5)
expectEqual(parsed[1].credits, 0.02)
expectEqual(parsed[1].points, 40)
expectEqual(parsed[1].aur, 0.8)
// No provisional values: existing conversion estimate.
expectEqual(parsed[0].points, 12.5)
expectEqual(parsed[0].aur, 0.25)
expect(parsed[1].conversionLine.contains("暫定"))
expect(parsed[1].conversionLine.contains("AUR"))
expectEqual(
    Cashback.currentMonth(parsed, now: newYear), nil)
expectEqual(
    Cashback.claimableMonths(parsed).map(\.month),
    ["2026-12", "2026-11"])
expectEqual(
    Cashback.defaultClaimMonth(parsed, now: newYear)?
        .month, "2026-12")
expectEqual(
    Cashback.defaultClaimMonth([], now: newYear), nil)

// Summary classification: amounts only when real.
expectEqual(
    Cashback.classifySummary(
        signedIn: false, httpStatus: 200,
        months: parsed, granted: false),
    .signInRequired)
expectEqual(
    Cashback.classifySummary(
        signedIn: true, httpStatus: 401,
        months: nil, granted: nil),
    .signInRequired)
expectEqual(
    Cashback.classifySummary(
        signedIn: true, httpStatus: 500,
        months: nil, granted: nil),
    .unavailable)
expectEqual(
    Cashback.classifySummary(
        signedIn: true, httpStatus: 200,
        months: nil, granted: nil),
    .unavailable)
let loaded = Cashback.classifySummary(
    signedIn: true, httpStatus: 200,
    months: parsed, granted: false)
expectEqual(loaded.months.count, 2)
expect(!loaded.granted)
expectEqual(
    Cashback.SummaryState.signInRequired.months, [])

// Claim choices / unlock raw values match the API.
expectEqual(
    Cashback.Choice.allCases.map(\.rawValue),
    ["credits", "points", "aur"])
expectEqual(
    Cashback.Choice.allCases.map(\.label),
    ["クレジット", "ポイント", "AUR"])
expectEqual(
    Cashback.Unlock.allCases.map(\.rawValue),
    ["monthly_cashback", "paid_plan"])

// Claim gate: emergency stop first, then sign-in,
// consent, claimable month.
let claimable = parsed[0]
expectEqual(
    Cashback.claimGate(
        emergencyStopped: true, signedIn: true,
        consent: true, month: claimable),
    .blockedEmergencyStop)
expectEqual(
    Cashback.claimGate(
        emergencyStopped: false, signedIn: false,
        consent: true, month: claimable),
    .blockedSignIn)
expectEqual(
    Cashback.claimGate(
        emergencyStopped: false, signedIn: true,
        consent: false, month: claimable),
    .blockedNoConsent)
expectEqual(
    Cashback.claimGate(
        emergencyStopped: false, signedIn: true,
        consent: true, month: nil),
    .blockedNoClaimableMonth)
expectEqual(
    Cashback.claimGate(
        emergencyStopped: false, signedIn: true,
        consent: true,
        month: Cashback.Month(
            month: "2026-12", contributionPoints: 0,
            creditsProvisional: nil,
            pointsProvisional: nil,
            aurProvisional: nil)),
    .blockedNoClaimableMonth)
expectEqual(
    Cashback.claimGate(
        emergencyStopped: false, signedIn: true,
        consent: true, month: claimable),
    .ready)
expect(Cashback.claimGateNotice(.blockedEmergencyStop)
    .contains("緊急停止中"))

// Claim result: granted only when the reply says so.
expectEqual(
    Cashback.classifyClaim(httpStatus: 200,
                           granted: true),
    .granted)
expectEqual(
    Cashback.classifyClaim(httpStatus: 200,
                           granted: false),
    .preparing)
expectEqual(
    Cashback.classifyClaim(httpStatus: 200,
                           granted: nil),
    .preparing)
expectEqual(
    Cashback.classifyClaim(httpStatus: 401,
                           granted: nil),
    .signInRequired)
expectEqual(
    Cashback.classifyClaim(httpStatus: 500,
                           granted: nil),
    .failed)
expect(Cashback.ClaimResult.preparing.message
    .contains("granted: false"))
expect(Cashback.ClaimResult.preparing.message
    .contains("まだ残高には入っていません"))
expectEqual(
    Cashback.classifyClaim(httpStatus: 409,
                           granted: nil),
    .alreadyRecorded)
expectEqual(Cashback.totalContribution(parsed), 52.5)
expect(Cashback.totalConversionLine(parsed)
    .contains("暫定"))

// 今日の質問: deterministic per UTC day, wraps.
expectEqual(Cashback.questions.count, 14)
expectEqual(Set(Cashback.questions).count, 14)
expectEqual(Cashback.questionIndex(dayNumber: 0), 0)
expectEqual(Cashback.questionIndex(dayNumber: 14), 0)
expectEqual(Cashback.questionIndex(dayNumber: -1), 13)
expectEqual(
    Cashback.question(for: newYear),
    Cashback.question(for: newYear))
let nextDay = newYear.addingTimeInterval(86_400)
expect(
    Cashback.question(for: newYear)
        != Cashback.question(for: nextDay))
expectEqual(
    Cashback.answerDefaultsKey(for: newYear),
    "aurea.talkCashback.answer.2026-01-01")
expectEqual(Cashback.normalizeAnswer("  こんにちは \n"),
            "こんにちは")
expectEqual(Cashback.normalizeAnswer("   "), nil)
expectEqual(
    Cashback.normalizeAnswer(
        String(repeating: "あ", count: 2_000))?.count,
    1_000)

expect(Cashback.emergencyLine(emergencyStopped: true)
    .contains("全て止まっています"))

expectEqual(Cashback.labels.count, 16)
expect(Cashback.labels.values.allSatisfy {
    $0.count == 10
})
expectEqual(
    Set(Cashback.labels.keys),
    ["en", "ja", "zh-cn", "zh-tw", "ko", "es", "fr",
     "de", "pt", "ru", "ar", "hi", "id", "vi", "th",
     "tr"])
expectEqual(Cashback.labels["ja"]?.first,
            "学習キャッシュバック")

finish("AureaTalkCashback")
