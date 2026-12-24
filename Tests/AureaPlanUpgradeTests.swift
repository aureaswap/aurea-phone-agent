// Tests for AureaPlanUpgrade (2026-12-24): plan
// comparison + application-wish flow, ready except
// payment. Run via Scripts/test.sh (Mac).
import Foundation

// Comparison matches web /credits facts.
expectEqual(AureaPlanUpgrade.rows.count, 4)
expectEqual(AureaPlanUpgrade.rows[0].effectivePriceText,
            "1クレジットあたり約 $0.90")
expectEqual(AureaPlanUpgrade.rows[1].effectivePriceText,
            "1クレジットあたり約 $0.85")
expectEqual(AureaPlanUpgrade.rows[2].effectivePriceText,
            "1クレジットあたり約 $0.79")
expect(AureaPlanUpgrade.rows[0].recommended == false)
expect(AureaPlanUpgrade.rows[1].recommended)
expect(AureaPlanUpgrade.rows[2].recommended == false)
expectEqual(AureaPlanUpgrade.rows[1].headline,
            "Standard（おすすめ）")
expectEqual(AureaPlanUpgrade.rows[1].priceText, "$29/月")
expectEqual(AureaPlanUpgrade.rows[1].creditsText,
            "毎月 34 クレジット")

// Build 94 special plan: AUREA All-in bundle.
let allIn = AureaPlanUpgrade.rows[3]
expectEqual(allIn.headline, "AUREA All-in（特別プラン）")
expectEqual(allIn.priceText, "$249/月")
expectEqual(allIn.setupText,
            "初期費用 $99（申込時のみ・準備中）")
expectEqual(allIn.creditsText, "毎月 300 クレジット")
expectEqual(allIn.features.count, 9)
expect(allIn.cardText.contains("専用PCサーバー（Windows標準）"))
expect(allIn.cardText.contains("日本050"))
expect(allIn.cardText.contains("通話月300分まで込み"))
expect(allIn.cardText.contains("リアルタイム翻訳16言語"))
expect(allIn.cardText.contains("画面共有"))
expect(allIn.cardText.contains("スマホPC連動"))
expect(allIn.cardText.contains("連携コネクタ"))
expect(allIn.cardText.contains("自動出品・販売デスク"))
expect(allIn.cardText.contains("エージェントチーム"))
expect(allIn.cardText.contains("優先サポート"))
expect(allIn.cardText.contains("準備中"))
expect(AureaPlanUpgrade.confirmText(allIn)
    .contains("初期費用 $99"))
expect(AureaPlanUpgrade.confirmText(allIn)
    .contains("まだ請求されません"))
expect(AureaPlanUpgrade.specialLine.contains("$249"))
let allInWish = AureaPlanUpgrade.Wish(
    planName: "AUREA All-in", recordedAtEpochMs: 42)
expectEqual(AureaPlanUpgrade.decodeWish(allInWish.encoded),
            allInWish)

// Selecting a plan requires sign-in first.
let standard = AureaPlanUpgrade.rows[1]
expectEqual(AureaPlanUpgrade.select(standard, signedIn: false),
            .signInRequired(standard))
expect(AureaPlanUpgrade.select(standard, signedIn: false)
    .message.contains("サインイン"))
expectEqual(AureaPlanUpgrade.select(standard, signedIn: true),
            .confirm(standard))
expect(AureaPlanUpgrade.select(standard, signedIn: true)
    .message.contains("まだ請求されません"))

// Confirming records a wish only: no contract, no charge.
let recorded = AureaPlanUpgrade.confirm(
    AureaPlanUpgrade.rows[2], nowEpochMs: 1_767_000_000_000)
expectEqual(recorded, .recorded(AureaPlanUpgrade.Wish(
    planName: "Pro", recordedAtEpochMs: 1_767_000_000_000)))
expect(recorded.message.contains("契約・決済はまだ"))
expect(recorded.message.contains("準備中"))

// Wish encode/decode round trip and validation.
let wish = AureaPlanUpgrade.Wish(
    planName: "Light", recordedAtEpochMs: 123_456)
expectEqual(AureaPlanUpgrade.decodeWish(wish.encoded), wish)
expect(AureaPlanUpgrade.decodeWish(nil) == nil)
expect(AureaPlanUpgrade.decodeWish("") == nil)
expect(AureaPlanUpgrade.decodeWish("Gold|123") == nil)
expect(AureaPlanUpgrade.decodeWish("Light|abc") == nil)
expect(AureaPlanUpgrade.decodeWish("Light|-1") == nil)
expect(AureaPlanUpgrade.decodeWish("Light|1|2") == nil)
expectEqual(wish.statusText,
            "Lightプランの申込希望を記録済み（準備中）")

// 準備中 pill only comes off when payment is live.
expectEqual(AureaPlanUpgrade.upgradePill(paymentLive: false),
            "準備中")
expect(AureaPlanUpgrade.upgradePill(paymentLive: true) == nil)

// No yen, no cost multiple, 準備中 stated.
let all = AureaPlanUpgrade.comparisonText
    + AureaPlanUpgrade.chooseLabel
    + AureaPlanUpgrade.confirmLabel
    + AureaPlanUpgrade.recordedMessage
expect(!all.contains("¥"))
expect(!all.contains("円"))
expect(!all.contains("原価"))
expect(all.contains("準備中"))
expect(all.contains("決済はまだ開始していません"))
