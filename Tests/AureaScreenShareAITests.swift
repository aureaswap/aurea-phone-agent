// Tests for AureaScreenShareAI (build 65): consent
// default OFF, approval / emergency-stop / secret-screen
// gates, throttle, dedupe, size, payload. Dummy data only.
import Foundation

func gate(consent: Bool = true, sharing: Bool = true,
          stopped: Bool = false, approval: Bool = true,
          approved: Bool = true, secret: Bool = false,
          age: Double? = 2, since: Double? = 60,
          hash: String = "abc", lastHash: String? = "xyz",
          bytes: Int = 100_000, signedIn: Bool = true)
    -> AureaScreenShareAI.Decision {
    AureaScreenShareAI.decide(.init(
        consentOn: consent, sharing: sharing,
        emergencyStopped: stopped,
        approvalRequired: approval, approved: approved,
        secretScreen: secret, frameAgeSeconds: age,
        secondsSinceLastSend: since, frameHash: hash,
        lastSentHash: lastHash, frameBytes: bytes,
        signedIn: signedIn))
}

// Consent defaults OFF (missing key) and only stored
// true turns it on.
let defaults = UserDefaults(suiteName: "aurea-share-test")!
defaults.removeObject(forKey: AureaScreenShareAI.consentKey)
expect(!AureaScreenShareAI.consentOn(defaults))
defaults.set(true, forKey: AureaScreenShareAI.consentKey)
expect(AureaScreenShareAI.consentOn(defaults))
defaults.set(false, forKey: AureaScreenShareAI.consentKey)
expect(!AureaScreenShareAI.consentOn(defaults))

// Happy path and each gate.
expectEqual(gate(), .ok)
expectEqual(gate(consent: false), .consentOff)
expectEqual(gate(stopped: true), .emergencyStopped)
expectEqual(gate(sharing: false), .notSharing)
expectEqual(gate(secret: true), .secretScreen)
expectEqual(gate(approved: false), .needsApproval)
expectEqual(gate(approval: false, approved: false), .ok)
expectEqual(gate(age: 16), .staleFrame)
expectEqual(gate(age: nil), .staleFrame)
expectEqual(gate(since: 5), .throttled)
expectEqual(gate(since: nil), .ok)
expectEqual(gate(hash: "same", lastHash: "same"),
            .duplicateFrame)
expectEqual(gate(bytes: 400_000), .frameTooLarge)
expectEqual(gate(bytes: 0), .frameTooLarge)
expectEqual(gate(signedIn: false), .notSignedIn)
// Consent / stop / secret win over approval prompts.
expectEqual(gate(consent: false, approved: false),
            .consentOff)
expectEqual(gate(stopped: true, secret: true),
            .emergencyStopped)
expectEqual(gate(secret: true, approved: false),
            .secretScreen)
expect(AureaScreenShareAI.Decision.secretScreen.label
    .contains("フレームを消しました"))

// Secret-screen classifier (dummy OCR text only).
expect(AureaScreenShareAI.isSecretScreen(
    ocrText: "パスワードを入力してください"))
expect(AureaScreenShareAI.isSecretScreen(
    ocrText: "認証コード 123456"))
expect(AureaScreenShareAI.isSecretScreen(
    ocrText: "Enter your verification code"))
expect(AureaScreenShareAI.isSecretScreen(
    ocrText: "seed phrase を書き留めてください"))
expect(AureaScreenShareAI.isSecretScreen(
    ocrText: "4111 1111 1111 1111"))
expect(AureaScreenShareAI.isSecretScreen(
    ocrText: "ログイン ●●●●●●"))
expect(!AureaScreenShareAI.isSecretScreen(
    ocrText: "今日の天気は晴れです。ニュース一覧"))
expect(!AureaScreenShareAI.isSecretScreen(
    ocrText: "Safari aureaswap.com AIチャット"))
// Build 67: our own share-sheet warning must not
// self-trigger, even with OCR line breaks.
expect(!AureaScreenShareAI.isSecretScreen(
    ocrText: "画面をAIに見せる（準備中）\n"
        + "共有中の画面をAIへ送ることを許可する（既定OFF）\n"
        + "パスワードや認証コードの\n"
        + "画面と判定したら送らず、フレームも消します。\n"
        + "今の画面をAIに聞く"))
expect(!AureaScreenShareAI.isSecretScreen(
    ocrText: "縮小した今の画面1枚だけをAIへ送ります。"
        + "パスワードや認証コードの画面では送りません。"))
// ...but a real secret field next to our warning
// still blocks.
expect(AureaScreenShareAI.isSecretScreen(
    ocrText: "パスワードや認証コードの画面では送りません。\n"
        + "パスワードを入力してください"))
expect(AureaScreenShareAI.isSecretScreen(
    ocrText: "パスワードや認証コードの画面では送りません\n"
        + "認証コード 123456"))
expect(AureaScreenShareAI.isSecretScreen(
    ocrText: "Enter your verification code"))
expect(AureaScreenShareAI.isSecretScreen(
    ocrText: "4111 1111 1111 1111"))

// Build 105: full-width / spaced secret wording blocks.
expect(AureaScreenShareAI.isSecretScreen(
    ocrText: "ｐａｓｓｗｏｒｄを入力"))
expect(AureaScreenShareAI.isSecretScreen(
    ocrText: "パ ス ワ ー ド"))
expect(AureaScreenShareAI.isSecretScreen(
    ocrText: "４１１１ １１１１ １１１１ １１１１"))
expect(!AureaScreenShareAI.isSecretScreen(
    ocrText: "今日の天気は晴れです。ニュース一覧"))

// Downscale plan: cap 720, keep aspect, never upscale.
let big = AureaScreenShareAI.targetSize(
    width: 1170, height: 2532)
expectEqual(big.height, 720)
expect(big.width < 720 && big.width > 300)
let small = AureaScreenShareAI.targetSize(
    width: 360, height: 640)
expectEqual(small.width, 360)
expectEqual(small.height, 640)

// Hash is stable and content-free shaped.
expectEqual(AureaScreenShareAI.frameHash(Data([1, 2, 3])),
            AureaScreenShareAI.frameHash(Data([1, 2, 3])))
expect(AureaScreenShareAI.frameHash(Data([1, 2, 3]))
    != AureaScreenShareAI.frameHash(Data([4, 5, 6])))

// Payload: approved+consent flags, jpeg data URL,
// question redacted and capped, default question.
let payload = AureaScreenShareAI.payload(
    question: "password=<redacted> これは何？",
    jpeg: Data([0xFF, 0xD8, 0xFF]))
expectEqual(payload["image_approved"] as? Bool, true)
expectEqual(payload["consent"] as? Bool, true)
expect((payload["image_data_url"] as? String ?? "")
    .hasPrefix("data:image/jpeg;base64,"))
expect(!(payload["question"] as? String ?? "")
    .contains("hunter2secret"))
let emptyQ = AureaScreenShareAI.payload(
    question: "  ", jpeg: Data([1]))
expectEqual(emptyQ["question"] as? String,
            AureaScreenShareAI.defaultQuestion)
expect(AureaScreenShareAI.consentLabel.contains("既定OFF"))
expect(AureaScreenShareAI.title.contains("準備中"))
// Build 99: payload carries only server-known fields.
expect(payload["source"] == nil)
// Frozen frame: explicit freeze widens only the age cap.
expectEqual(AureaScreenShareAI.decide(.init(
    consentOn: true, sharing: true,
    emergencyStopped: false, approvalRequired: false,
    approved: false, secretScreen: false,
    frameAgeSeconds: 120, secondsSinceLastSend: 60,
    frameHash: "a", lastSentHash: "b",
    frameBytes: 1000, signedIn: true,
    maxFrameAgeSeconds:
        AureaScreenShareAI.maxFrozenAgeSeconds)), .ok)
expectEqual(AureaScreenShareAI.decide(.init(
    consentOn: true, sharing: true,
    emergencyStopped: false, approvalRequired: false,
    approved: false, secretScreen: false,
    frameAgeSeconds: 301, secondsSinceLastSend: 60,
    frameHash: "a", lastSentHash: "b",
    frameBytes: 1000, signedIn: true,
    maxFrameAgeSeconds:
        AureaScreenShareAI.maxFrozenAgeSeconds)),
    .staleFrame)
// Secret words added in build 99.
expect(AureaScreenShareAI.isSecretScreen(
    ocrText: "クレジットカード 有効期限 12/28"))
expect(AureaScreenShareAI.isSecretScreen(
    ocrText: "マイナンバーカード"))
expect(AureaScreenShareAI.isSecretScreen(
    ocrText: "Enter CVV"))
expect(!AureaScreenShareAI.isSecretScreen(
    ocrText: "今日のニュースと天気予報"))
// Reply parse: real charged/balance, unknown != 0.
let okReply = AureaScreenShareAI.parseReply([
    "ok": true, "text": "画面の説明",
    "charged": 0.01, "charged_credits": 0.01,
    "balance_credits": 2.5])
expect(okReply.ok)
expect(okReply.billingLabel.contains("課金 0.01クレジット"))
expect(okReply.billingLabel.contains("残高 2.5クレジット"))
let unknown = AureaScreenShareAI.parseReply([
    "ok": true, "text": "説明", "charged": NSNull()])
expect(unknown.charged == nil)
expect(unknown.billingLabel.contains("確認中"))
expect(!unknown.billingLabel.contains("課金 0"))
let boolCharged = AureaScreenShareAI.parseReply([
    "text": "説明", "charged": true])
expect(boolCharged.charged == nil)
let err = AureaScreenShareAI.parseReply([
    "ok": false, "error": "not_signed_in", "charged": 0])
expect(!err.ok)
expect(err.billingLabel.contains("課金 0クレジット"))
expect(err.errorLabel.contains("ログイン"))
let prep = AureaScreenShareAI.parseReply([
    "ok": false, "error": "ai_not_configured",
    "charged": 0, "status": "preparing"])
expect(prep.errorLabel.contains("準備中"))
expectEqual(AureaScreenShareAI.creditText(1), "1")
expectEqual(AureaScreenShareAI.creditText(0.01), "0.01")
expectEqual(AureaScreenShareAI.creditText(2.5000), "2.5")
// Build 104: freeze gate (stale / not sharing / consent
// OFF / emergency stop can never freeze).
expect(AureaScreenShareAI.canFreeze(
    sharing: true, consentOn: true,
    emergencyStopped: false, frameAgeSeconds: 2))
expect(!AureaScreenShareAI.canFreeze(
    sharing: true, consentOn: true,
    emergencyStopped: false, frameAgeSeconds: 16))
expect(!AureaScreenShareAI.canFreeze(
    sharing: false, consentOn: true,
    emergencyStopped: false, frameAgeSeconds: 2))
expect(!AureaScreenShareAI.canFreeze(
    sharing: true, consentOn: false,
    emergencyStopped: false, frameAgeSeconds: 2))
expect(!AureaScreenShareAI.canFreeze(
    sharing: true, consentOn: true,
    emergencyStopped: true, frameAgeSeconds: 2))
expect(!AureaScreenShareAI.canFreeze(
    sharing: true, consentOn: true,
    emergencyStopped: false, frameAgeSeconds: nil))
// Approval binds to the approved frame only.
expect(AureaScreenShareAI.approvalMatches(
    pendingHash: "abc", currentHash: "abc"))
expect(!AureaScreenShareAI.approvalMatches(
    pendingHash: "abc", currentHash: "xyz"))
expect(!AureaScreenShareAI.approvalMatches(
    pendingHash: nil, currentHash: "abc"))
// stop_suggested / billing_state / rate_limited.
let stopReply = AureaScreenShareAI.parseReply([
    "ok": true, "text": "秘密の画面のようです",
    "charged": 0.01, "billing_state": "charged",
    "stop_suggested": true])
expect(stopReply.stopSuggested)
expectEqual(stopReply.billingState, "charged")
let fakeStop = AureaScreenShareAI.parseReply([
    "text": "説明", "charged": 0.01,
    "stop_suggested": "true"])
expect(!fakeStop.stopSuggested)
let limited = AureaScreenShareAI.parseReply([
    "ok": false, "error": "rate_limited", "charged": 0])
expect(limited.errorLabel.contains("少し待って"))
expect(limited.billingLabel.contains("課金 0クレジット"))
expect(AureaScreenShareAI.billingNote.contains("確認中"))
expect(AureaScreenShareAI.stopSuggestedLabel
    .contains("赤い表示"))
// Emergency-stopped phase from the extension state file.
expectEqual(AureaBroadcastCopy.phase(
    stateText: "emergency-stopped 123",
    frameAgeSeconds: 1), .emergencyStopped)
expect(AureaBroadcastCopy.statusLabel(.emergencyStopped)
    .contains("緊急停止"))
expect(AureaBroadcastCopy.stopGuide.contains("赤い表示"))

finish("AureaScreenShareAITests")
