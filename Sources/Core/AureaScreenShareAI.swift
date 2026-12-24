// AUREA Dive build 65/67/99/104: screen-share frame -> AI path.
// Default OFF and 準備中. A frame may leave the phone only
// when every gate passes: explicit consent toggle ON,
// sharing active, emergency stop off, per-send approval
// (when the 送信 approval category is ON), on-device OCR
// found no password / one-time-code / secret screen, the
// frame is fresh, throttled, de-duplicated and small.
// Secret-screen frames are never saved or logged: the
// caller deletes the App Group frame and only a fixed
// label is shown. OCR text itself never leaves the phone.
import CryptoKit
import Foundation

enum AureaScreenShareAI {
    static let consentKey = "aurea.screenShareAIConsent"
    /// Consent defaults OFF; only an explicit stored true
    /// (the user's own toggle) turns it on.
    static func consentOn(_ defaults: UserDefaults = .standard)
        -> Bool {
        defaults.object(forKey: consentKey) as? Bool == true
    }

    static let maxDimension = 720
    static let jpegQuality = 0.55
    static let maxFrameBytes = 350_000
    static let minIntervalSeconds = 15.0
    static let maxFrameAgeSeconds = 15.0
    /// A frame the user explicitly froze in the sheet may
    /// be asked about for up to 5 minutes; the frozen time
    /// is shown, so an old screen is never sent by mistake.
    static let maxFrozenAgeSeconds = 300.0
    /// Shared sheet / shortcut throttle + dedupe state.
    static let lastSentAtKey = "aurea.screenShareLastSentAt"
    static let lastSentHashKey =
        "aurea.screenShareLastSentHash"

    static let title = "画面をAIに見せる（準備中）"
    static let consentLabel =
        "共有中の画面をAIへ送ることを許可する（既定OFF）"
    static let consentNote =
        "ONのときだけ、あなたが押した1回ごとに縮小した"
        + "画面1枚をAIへ送ります。パスワードや認証コードの"
        + "画面と判定したら送らず、フレームも消します。"
        + "送った画面は保存されません。"
    static let askLabel = "今の画面をAIに聞く"
    /// Shown before sending and in the approval dialog:
    /// the charge is per send and the server's own number
    /// is shown after; unknown is never shown as 0.
    static let billingNote =
        "課金は1回ごとに発生し、金額と残高は返事と一緒に"
        + "表示します。金額が確認できないときは"
        + "「課金額は確認中」と表示し、0とは表示しません。"
    static let stopSuggestedLabel =
        "秘密の画面の可能性があるため、フレームを消して"
        + "許可をOFFにしました。画面上部の赤い表示から"
        + "共有を止めてください"
    /// App Group mirror of the emergency stop, so the
    /// Broadcast extension (separate process) also stops
    /// writing frames while stopped. The system broadcast
    /// itself can only be stopped by the user's own tap
    /// on the red indicator / picker; the app never
    /// claims it stopped the broadcast.
    static let appGroup = "group.gg.neighbor.advpilot"
    static let emergencyMirrorKey =
        "aurea.screenShareEmergencyStopped"
    static func mirrorEmergencyStop(_ stopped: Bool) {
        UserDefaults(suiteName: appGroup)?
            .set(stopped, forKey: emergencyMirrorKey)
    }
    static func mirroredEmergencyStop() -> Bool {
        UserDefaults(suiteName: appGroup)?
            .object(forKey: emergencyMirrorKey) as? Bool
            == true
    }

    /// Freeze is allowed only for a fresh frame while
    /// sharing, consent ON and emergency stop OFF.
    /// Freezing must never reset a stale frame's age or
    /// resurrect a frame from a finished session.
    static func canFreeze(sharing: Bool, consentOn: Bool,
                          emergencyStopped: Bool,
                          frameAgeSeconds: Double?) -> Bool {
        guard sharing, consentOn, !emergencyStopped,
              let age = frameAgeSeconds,
              age <= maxFrameAgeSeconds else { return false }
        return true
    }
    static let freezeDeniedLabel =
        "固定できません。共有中で、許可がONのときに、"
        + "新しい画面で固定してください"

    /// The frame the user approved must be the frame
    /// sent; if sharing moved on while the approval
    /// dialog was up, ask again instead of sending a
    /// screen the user never approved.
    static func approvalMatches(pendingHash: String?,
                                currentHash: String) -> Bool {
        guard let pendingHash, !pendingHash.isEmpty,
              !currentHash.isEmpty else { return false }
        return pendingHash == currentHash
    }
    static let approvalStaleLabel =
        "画面が変わったため、送る画面をもう一度"
        + "確認してください"
    static let defaultQuestion =
        "この画面に何が映っているか、日本語で短く教えてください。"
        + "次に押すとよい場所があれば教えてください。"

    enum Decision: Equatable {
        case ok
        case consentOff
        case notSharing
        case emergencyStopped
        case needsApproval
        case secretScreen
        case staleFrame
        case throttled
        case duplicateFrame
        case frameTooLarge
        case notSignedIn

        var label: String {
            switch self {
            case .ok: return "送信できます"
            case .consentOff:
                return "許可がOFFのため送りません"
            case .notSharing:
                return "画面共有が始まっていないため送りません"
            case .emergencyStopped:
                return "緊急停止中のため送りません"
            case .needsApproval:
                return "送信の承認が必要です"
            case .secretScreen:
                return "パスワードや認証コードの画面の可能性が"
                    + "あるため送らず、フレームを消しました"
            case .staleFrame:
                return "画面が古いため送りません"
            case .throttled:
                return "送りすぎ防止のため少し待ってください"
            case .duplicateFrame:
                return "前回と同じ画面のため送りません"
            case .frameTooLarge:
                return "画面が大きすぎるため送りません"
            case .notSignedIn:
                return "ログイン（準備中）が必要なため、"
                    + "まだ送れません"
            }
        }
    }

    struct GateInput {
        var consentOn: Bool
        var sharing: Bool
        var emergencyStopped: Bool
        var approvalRequired: Bool
        var approved: Bool
        var secretScreen: Bool
        var frameAgeSeconds: Double?
        var secondsSinceLastSend: Double?
        var frameHash: String
        var lastSentHash: String?
        var frameBytes: Int
        var signedIn: Bool
        var maxFrameAgeSeconds: Double =
            AureaScreenShareAI.maxFrameAgeSeconds
    }

    /// Order matters: consent / stop / secret checks run
    /// before anything that could send.
    static func decide(_ input: GateInput) -> Decision {
        if !input.consentOn { return .consentOff }
        if input.emergencyStopped { return .emergencyStopped }
        if !input.sharing { return .notSharing }
        if input.secretScreen { return .secretScreen }
        if input.approvalRequired && !input.approved {
            return .needsApproval
        }
        guard let age = input.frameAgeSeconds,
              age <= input.maxFrameAgeSeconds else {
            return .staleFrame
        }
        if let since = input.secondsSinceLastSend,
           since < minIntervalSeconds {
            return .throttled
        }
        if !input.frameHash.isEmpty,
           input.frameHash == input.lastSentHash {
            return .duplicateFrame
        }
        if input.frameBytes <= 0
            || input.frameBytes > maxFrameBytes {
            return .frameTooLarge
        }
        if !input.signedIn { return .notSignedIn }
        return .ok
    }

    /// Short hash for de-duplication only; never logged
    /// with frame content.
    static func frameHash(_ data: Data) -> String {
        SHA256.hash(data: data).prefix(8)
            .map { String(format: "%02x", $0) }.joined()
    }

    /// Target size keeping aspect; never upscales.
    static func targetSize(width: Int, height: Int)
        -> (width: Int, height: Int) {
        let longest = max(width, height)
        guard longest > maxDimension, longest > 0 else {
            return (max(0, width), max(0, height))
        }
        let scale = Double(maxDimension) / Double(longest)
        return (max(1, Int(Double(width) * scale)),
                max(1, Int(Double(height) * scale)))
    }

    // MARK: Secret-screen detection (on-device OCR text)

    private static let secretWords = [
        "パスワード", "暗証番号", "認証コード", "確認コード",
        "ワンタイム", "秘密鍵", "シードフレーズ",
        "リカバリーフレーズ", "復元フレーズ",
        "password", "passcode", "verification code",
        "one-time code", "one time code", "otp",
        "private key", "seed phrase", "recovery phrase",
        "カード番号", "セキュリティコード",
        "クレジットカード", "有効期限", "口座番号",
        "マイナンバー", "運転免許", "ログインコード",
        "アクセスキー", "cvv", "cvc", "api key", "apikey",
        "two-factor", "authenticator",
    ]

    /// Exact phrases from this app's own share sheet /
    /// approval alert (build 67). The sheet itself warns
    /// about password screens, so OCR of our own sheet
    /// must not self-trigger. Only these exact phrases
    /// are removed before checking; any other secret
    /// word (a real password field, an OTP prompt, ...)
    /// still blocks the send.
    static let ownUIPhrases = [
        "パスワードや認証コードの画面と判定したら送らず、"
            + "フレームも消します",
        "パスワードや認証コードの画面では送りません",
        "パスワードや認証コードの画面の可能性があるため"
            + "送らず、フレームを消しました",
        "パスワードはチャットに入力しないでください",
        "パスワードや支払い情報は共有できません",
    ]

    /// Build 105: full-width Latin/digits (ｐａｓｓｗｏｒｄ,
    /// ４１１１…) evaded the check; fold them to half-width
    /// before matching (spaced Japanese was already covered
    /// by whitespace removal).
    static func foldingFullWidth(_ text: String) -> String {
        var out = ""
        out.reserveCapacity(text.count)
        for scalar in text.unicodeScalars {
            if scalar.value >= 0xFF01, scalar.value <= 0xFF5E,
               let folded = UnicodeScalar(scalar.value - 0xFEE0) {
                out.unicodeScalars.append(folded)
            } else if scalar.value == 0x3000 {
                out.append(" ")
            } else {
                out.unicodeScalars.append(scalar)
            }
        }
        return out
    }

    /// OCR text with whitespace removed and our own
    /// warning phrases stripped (OCR line breaks vary).
    static func strippingOwnUI(_ ocrText: String) -> String {
        var text = foldingFullWidth(ocrText).lowercased()
            .filter { !$0.isWhitespace }
        for phrase in ownUIPhrases {
            let p = foldingFullWidth(phrase).lowercased()
                .filter { !$0.isWhitespace }
            text = text.replacingOccurrences(of: p, with: "")
        }
        return text
    }

    /// True when OCR text looks like a password / OTP /
    /// secret screen. Returns only a Bool; the text is
    /// never stored, logged or sent.
    static func isSecretScreen(ocrText: String) -> Bool {
        let text = strippingOwnUI(ocrText)
        if secretWords.contains(where: {
            text.contains($0.filter { !$0.isWhitespace })
        }) {
            return true
        }
        let raw = foldingFullWidth(ocrText).lowercased()
        // Card-like grouped digits: 4-4-4-4 (spaces/dashes).
        if raw.range(
            of: #"\b\d{4}[ -]\d{4}[ -]\d{4}[ -]\d{4}\b"#,
            options: .regularExpression) != nil {
            return true
        }
        // Build 105: full-width / spaced card digits
        // collapse to 16 consecutive digits once folded
        // and whitespace-stripped.
        if text.range(
            of: #"\d{16}"#, options: .regularExpression) != nil {
            return true
        }
        // Long hex secret (private-key shaped).
        if raw.range(
            of: #"\b(0x)?[0-9a-f]{40,}\b"#,
            options: .regularExpression) != nil {
            return true
        }
        // Masked password dots next to a login-ish word.
        if raw.contains("●●●") || raw.contains("•••") {
            let loginWords = ["ログイン", "サインイン",
                              "login", "sign in"]
            if loginWords.contains(where: {
                text.contains($0.filter { !$0.isWhitespace })
            }) {
                return true
            }
        }
        return false
    }

    // MARK: Server payload (receiver: /api/screen-share/ask)

    /// Built only after decide() == .ok. The question is
    /// secret-redacted and capped; the image is the single
    /// downscaled JPEG the user approved.
    static func payload(question: String, jpeg: Data)
        -> [String: Any] {
        let q = String(AureaSecretRedactor.redact(
            question.trimmingCharacters(
                in: .whitespacesAndNewlines)).prefix(500))
        return [
            "question": q.isEmpty ? defaultQuestion : q,
            "image_data_url": "data:image/jpeg;base64,"
                + jpeg.base64EncodedString(),
            "image_approved": true,
            "consent": true,
        ]
    }

    // MARK: Server reply (text + real charged / balance)

    /// One /api/screen-share/ask answer. `charged` is the
    /// server's own number: nil means the server did not
    /// report an amount (settlement unknown) and must
    /// never be displayed as 0. Entrance errors carry
    /// charged 0 from the server.
    struct Reply: Equatable {
        var text: String = ""
        var charged: Double?
        var balance: Double?
        var error: String = ""
        /// Server cue that the frame looked private:
        /// delete the frame, turn consent OFF and guide
        /// the user to stop sharing. Strict Bool only.
        var stopSuggested: Bool = false
        var billingState: String = ""

        var ok: Bool {
            error.isEmpty && !text.trimmingCharacters(
                in: .whitespacesAndNewlines).isEmpty
        }

        /// Exact server numbers only; nothing invented.
        var billingLabel: String {
            guard let charged else {
                return "課金額は確認中です"
                    + "（サーバーから金額が返っていません）"
            }
            var label = "課金 "
                + AureaScreenShareAI.creditText(charged)
                + "クレジット"
            if let balance {
                label += "／残高 "
                    + AureaScreenShareAI.creditText(balance)
                    + "クレジット"
            }
            return label
        }

        var errorLabel: String {
            switch error {
            case "not_signed_in", "not_registered":
                return "ログインが必要なため、"
                    + "まだ送れません（準備中）"
            case "ai_not_configured", "ai_api_pending":
                return "AIの受け皿は準備中です。"
                    + "画面は課金されていません"
            case "rate_limited":
                return "送りすぎ防止のため、少し待ってから"
                    + "もう一度どうぞ。画面は課金されて"
                    + "いません"
            case "consent_required":
                return "許可が確認できないため送りませんでした"
            case "invalid_body", "body_too_large":
                return "画面の形式が合わないため"
                    + "送りませんでした"
            case "ai_upstream_error", "ai_empty_response",
                 "screen_share_unavailable", "network",
                 "bad_response_502", "bad_response_503":
                return "AIへつながりませんでした。"
                    + "少し待ってからもう一度どうぞ"
            case "":
                return "返事がありませんでした（準備中）"
            default:
                return "まだAIへつながっていません（準備中）"
            }
        }
    }

    /// 0.01 -> "0.01", 1 -> "1", 2.5000 -> "2.5".
    static func creditText(_ value: Double) -> String {
        var text = String(format: "%.4f", value)
        while text.hasSuffix("0") { text.removeLast() }
        if text.hasSuffix(".") { text.removeLast() }
        return text.isEmpty || text == "-0" ? "0" : text
    }

    private static func number(_ body: [String: Any],
                               _ key: String) -> Double? {
        guard let raw = body[key] as? NSObject,
              CFGetTypeID(raw) != CFBooleanGetTypeID(),
              let value = (raw as? NSNumber)?.doubleValue,
              value.isFinite else { return nil }
        return value
    }

    static func parseReply(_ body: [String: Any]) -> Reply {
        Reply(
            text: body["text"] as? String ?? "",
            charged: number(body, "charged_credits")
                ?? number(body, "charged"),
            balance: number(body, "balance_credits")
                ?? number(body, "balance"),
            error: body["error"] as? String ?? "",
            stopSuggested:
                (body["stop_suggested"] as? NSObject).map {
                    CFGetTypeID($0) == CFBooleanGetTypeID()
                        && ($0 as? Bool) == true
                } ?? false,
            billingState: body["billing_state"]
                as? String ?? "")
    }
}
