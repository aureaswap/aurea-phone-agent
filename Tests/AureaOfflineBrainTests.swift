// Tests for AureaOfflineBrain (2026-12-28,
// preparing): same spec as Android OfflineBrain --
// answers only inside bundled scope, plans never
// execute, unknown is held with one question.
import Foundation

typealias OB = AureaOfflineBrain

// Knowledge search (conclusion first).
var r = OB.answer("オフラインでできることは？")
expect(r.answered)
expect(r.text.contains("完結"))
expectEqual(r.sourceId, "offline-use")
r = OB.answer("水は何度で沸騰する？")
expect(r.answered)
expect(r.text.contains("100"))
let found = OB.search("緊急停止の使い方")
expectEqual(found.entry?.id, "emergency-stop")
expect(found.score >= OB.searchThreshold)
expect(OB.search("zxqwkj").score < OB.searchThreshold)

// Arithmetic (safe parser).
expectEqual(OB.calculate("1280*3+450"), 4290)
expectEqual(OB.calculate("(2+3)*4"), 20)
expect(OB.calculate("1/0") == nil)
expect(OB.calculate("abc") == nil)
r = OB.answer("1280×3+450 はいくつ？")
expect(r.answered)
expect(r.text.contains("4290"))

// Extractive summary + ask when no body.
let body = "今日は朝から雨でした。雨のため電車が遅れました。"
    + "会議は昼に始まりました。会議では予算が決まりました。"
    + "予算の内訳は来週共有されます。帰りは晴れていました。"
r = OB.answer("要約して：\(body)")
expect(r.answered)
expect(r.text.hasPrefix("要約です。"))
r = OB.answer("要約して")
expect(!r.answered)
expect(r.text.contains("確認させてください"))

// Draft template, never sent.
r = OB.answer("お礼の下書きを書いて")
expect(r.answered)
expect(r.text.contains("送信はしていません"))

// Dictionary translation, bounded.
r = OB.answer("ありがとうを英語で")
expect(r.answered)
expect(r.text.contains("thank you"))
r = OB.answer("量子力学を英語で")
expect(!r.answered)
expect(r.text.contains("保留"))

// Planner: approval + emergency stop.
r = OB.answer("設定画面を開いて、通知をオンにして")
expect(r.answered)
expect(r.needsApproval)
expect(r.text.contains("承認待ち"))
expect(r.steps.count >= 2)
r = OB.answer("メールを送信して", emergencyStopped: true)
expect(r.text.contains("緊急停止中"))
expect(r.text.contains("実行しません"))

// Smalltalk, unknown hold, network facts held.
expect(OB.answer("こんにちは").answered)
expect(OB.answer("疲れた").answered)
r = OB.answer("昨日の試合の得点はどうだった？")
expect(!r.answered)
expect(r.text.contains("保留"))
expect(r.text.contains("確認させてください"))
r = OB.answer("今日の天気予報を教えて")
expect(!r.answered)
expect(r.text.contains("保留"))

// Pack hygiene: no forbidden public copy.
expect(OB.pack.count >= 25)
for e in OB.pack {
    let all = e.title + e.keywords + e.answer
    expect(!all.contains("オープンソース"))
    expect(!all.lowercased().contains("qwen"))
}
print("AureaOfflineBrainTests: PASS")
