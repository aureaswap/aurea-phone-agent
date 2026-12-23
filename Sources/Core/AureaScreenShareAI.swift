// AUREA Dive build 65/67: screen-share frame -> AI path.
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

    static let title = "画面をAIに見せる（準備中）"
    static let consentLabel =
        "共有中の画面をAIへ送ることを許可する（既定OFF）"
    static let consentNote =
        "ONのときだけ、あなたが押した1回ごとに縮小した"
        + "画面1枚をAIへ送ります。パスワードや認証コードの"
        + "画面と判定したら送らず、フレームも消します。"
        + "送った画面は保存されません。"
    static let askLabel = "今の画面をAIに聞く"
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
              age <= maxFrameAgeSeconds else {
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

    /// OCR text with whitespace removed and our own
    /// warning phrases stripped (OCR line breaks vary).
    static func strippingOwnUI(_ ocrText: String) -> String {
        var text = ocrText.lowercased()
            .filter { !$0.isWhitespace }
        for phrase in ownUIPhrases {
            let p = phrase.lowercased()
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
        let raw = ocrText.lowercased()
        // Card-like grouped digits: 4-4-4-4 (spaces/dashes).
        if raw.range(
            of: #"\b\d{4}[ -]\d{4}[ -]\d{4}[ -]\d{4}\b"#,
            options: .regularExpression) != nil {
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
            "source": "ios_screen_share",
        ]
    }
}
