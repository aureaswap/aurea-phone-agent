// Tests for AureaTranslate (build 90 realtime
// translation). Same expect style as the other suites;
// run via Scripts/test.sh.
import Foundation

expectEqual(AureaTranslate.languages.count, 16)
expectEqual(AureaTranslate.lang("en").speechLocale, "en-US")
expectEqual(AureaTranslate.lang("xx").code, "ja")
expectEqual(AureaTranslate.lang(nil).code, "ja")
expect(AureaTranslate.note.contains("aureaswap.com"))
expect(AureaTranslate.note.contains("緊急停止中でも"))
expect(AureaTranslate.note.contains("秘密情報は"))

expect(AureaTranslate.blockReason(
    text: "こんにちは", fromCode: "ja", toCode: "en") == nil)
expect(AureaTranslate.blockReason(
    text: "  ", fromCode: "ja", toCode: "en") != nil)
expect(AureaTranslate.blockReason(
    text: "hello", fromCode: "en", toCode: "en") != nil)
expect(AureaTranslate.blockReason(
    text: String(repeating: "a", count: 501),
    fromCode: "en", toCode: "ja") != nil)
expect(AureaTranslate.blockReason(
    text: "password: abc123", fromCode: "en",
    toCode: "ja") != nil)
expect(AureaTranslate.blockReason(
    text: "パスワードは1234です", fromCode: "ja",
    toCode: "en") != nil)

let prompt = AureaTranslate.prompt(
    text: "駅はどこですか？", fromCode: "ja", toCode: "en")
expect(prompt.contains("translation only"))
expect(prompt.contains("駅はどこですか？"))
expect(prompt.contains("AUREA"))

expectEqual(AureaTranslate.cleanedReply("Hello"), "Hello")
expectEqual(
    AureaTranslate.cleanedReply("Translation: Hello"),
    "Hello")
expectEqual(AureaTranslate.cleanedReply("「こんにちは」"),
            "こんにちは")
expect(AureaTranslate.cleanedReply("") == nil)
expect(AureaTranslate.cleanedReply(nil) == nil)
expect(AureaTranslate.cleanedReply("   ") == nil)

expectEqual(
    AureaTranslate.spokenText("AUREAです", toCode: "ja"),
    "オーリアです")
expectEqual(
    AureaTranslate.spokenText("あうれあです", toCode: "ja"),
    "オーリアです")
expectEqual(
    AureaTranslate.spokenText("Hello AUREA", toCode: "en"),
    "Hello AUREA")

expectEqual(AureaTranslate.Speaker.partner.other, .me)
expectEqual(AureaTranslate.Speaker.me.other, .partner)

var turns: [AureaTranslate.Turn] = []
turns = AureaTranslate.addTurn(
    turns: turns, speaker: .partner,
    fromCode: "en", toCode: "ja",
    source: "Where is the station?",
    translated: "駅はどこですか？", nowMs: 1000)
turns = AureaTranslate.addTurn(
    turns: turns, speaker: .me,
    fromCode: "ja", toCode: "en",
    source: "まっすぐです",
    translated: "Straight ahead.", nowMs: 2000)
expectEqual(turns.count, 2)
expectEqual(turns.last?.speaker, .me)
for i in 0..<40 {
    turns = AureaTranslate.addTurn(
        turns: turns, speaker: .me,
        fromCode: "ja", toCode: "en",
        source: "x\(i)", translated: "y\(i)",
        nowMs: Int64(3000 + i))
}
expectEqual(turns.count, AureaTranslate.maxTurns)

expect(AureaTranslate.speechBlockNotice(
    micGranted: false, speechGranted: true,
    onDeviceSupported: true, code: "en")
    .contains("許可"))
expect(AureaTranslate.speechBlockNotice(
    micGranted: true, speechGranted: true,
    onDeviceSupported: false, code: "th")
    .contains("文字で入力"))
expectEqual(AureaTranslate.speechBlockNotice(
    micGranted: true, speechGranted: true,
    onDeviceSupported: true, code: "en"), "")

// Build 96: signed-in only; guest route never translates.
expectEqual(AureaTranslate.blockReason(
    text: "Where is the station?", fromCode: "en",
    toCode: "ja", signedIn: false),
    AureaTranslate.signInRequiredNotice)
expect(AureaTranslate.signInRequiredNotice
    .contains("ログインが必要です"))
expectEqual(AureaTranslate.blockReason(
    text: "Where is the station?", fromCode: "en",
    toCode: "ja", signedIn: true), nil)
