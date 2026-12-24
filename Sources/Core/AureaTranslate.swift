// AUREA Dive build 90: realtime translation (conversation
// mode), inside the smartphone AI app. Pure logic only.
// Speech recognition runs on-device (requiresOnDevice-
// Recognition) in the App layer; only the recognised text
// is sent, to the existing AUREA chat endpoints
// (aureaswap.com /api/ai/chat, signed-in only: the guest
// route was measured on Android to return guidance text,
// not a translation, so it is never used here). No new
// paid contract or integration.
// Translation stays usable during the emergency stop,
// like ordinary conversation; it never operates the
// device, sends, pays or books. AUREA is read オーリア.
import Foundation

enum AureaTranslate {
    static let title = "リアルタイム翻訳"
    static let note =
        "相手の言葉を聞き取って翻訳し、読み上げます。"
        + "音声の文字起こしはこのiPhoneの中だけで行い、"
        + "翻訳する文章だけをAUREAのチャット先"
        + "（aureaswap.com）へ送ります。秘密情報は"
        + "話さない・入力しないでください。"
        + "緊急停止中でも翻訳だけは使えます。"
    static let signInRequiredNotice =
        "翻訳にはログインが必要です。"
        + "プロフィールからサインインしてから"
        + "もう一度どうぞ。"
    static let maxChars = 500
    static let maxTurns = 30

    struct Lang: Equatable {
        let code: String
        let label: String
        let speechLocale: String
        let voiceLocale: String
    }

    // Same 16 languages as AureaAgentNext.languages.
    static let languages: [Lang] = [
        Lang(code: "ja", label: "日本語",
             speechLocale: "ja-JP", voiceLocale: "ja-JP"),
        Lang(code: "en", label: "English",
             speechLocale: "en-US", voiceLocale: "en-US"),
        Lang(code: "zh-cn", label: "简体中文",
             speechLocale: "zh-CN", voiceLocale: "zh-CN"),
        Lang(code: "zh-tw", label: "繁體中文",
             speechLocale: "zh-TW", voiceLocale: "zh-TW"),
        Lang(code: "ko", label: "한국어",
             speechLocale: "ko-KR", voiceLocale: "ko-KR"),
        Lang(code: "es", label: "Español",
             speechLocale: "es-ES", voiceLocale: "es-ES"),
        Lang(code: "fr", label: "Français",
             speechLocale: "fr-FR", voiceLocale: "fr-FR"),
        Lang(code: "de", label: "Deutsch",
             speechLocale: "de-DE", voiceLocale: "de-DE"),
        Lang(code: "pt", label: "Português",
             speechLocale: "pt-BR", voiceLocale: "pt-BR"),
        Lang(code: "ru", label: "Русский",
             speechLocale: "ru-RU", voiceLocale: "ru-RU"),
        Lang(code: "ar", label: "العربية",
             speechLocale: "ar-SA", voiceLocale: "ar-SA"),
        Lang(code: "hi", label: "हिन्दी",
             speechLocale: "hi-IN", voiceLocale: "hi-IN"),
        Lang(code: "id", label: "Bahasa Indonesia",
             speechLocale: "id-ID", voiceLocale: "id-ID"),
        Lang(code: "vi", label: "Tiếng Việt",
             speechLocale: "vi-VN", voiceLocale: "vi-VN"),
        Lang(code: "th", label: "ไทย",
             speechLocale: "th-TH", voiceLocale: "th-TH"),
        Lang(code: "tr", label: "Türkçe",
             speechLocale: "tr-TR", voiceLocale: "tr-TR"),
    ]

    static func lang(_ code: String?) -> Lang {
        languages.first { $0.code == code } ?? languages[0]
    }

    enum Speaker: String, Equatable {
        case me, partner
        var label: String {
            self == .me ? "あなた" : "相手"
        }
        var other: Speaker {
            self == .me ? .partner : .me
        }
    }

    struct Turn: Equatable, Identifiable {
        var id: Int64
        var speaker: Speaker
        var fromCode: String
        var toCode: String
        var source: String
        var translated: String
    }

    /// Why a translation cannot run, or nil when it can.
    /// Emergency stop never blocks translation. Signed-in
    /// only (build 96): the guest route does not translate.
    static func blockReason(
        text: String, fromCode: String, toCode: String,
        signedIn: Bool = true
    ) -> String? {
        if !signedIn {
            return signInRequiredNotice
        }
        let clean = text.trimmingCharacters(
            in: .whitespacesAndNewlines)
        if clean.isEmpty {
            return "翻訳する文章がありません。"
        }
        if clean.count > maxChars {
            return "長すぎます。\(maxChars)文字までに"
                + "分けてください。"
        }
        if lang(fromCode).code == lang(toCode).code {
            return "同じ言語同士は翻訳しません。"
                + "言語を切り替えてください。"
        }
        if AureaAgentNext.hasSecret(clean)
            || AureaSecretRedactor.containsSecret(clean)
            || AureaDraftInbox.looksSecret(clean) {
            return "秘密情報らしい内容のため送りません。"
                + "パスワードや認証コードは話さないで"
                + "ください。"
        }
        return nil
    }

    /// Prompt for the existing chat endpoints. Output must
    /// be the translation only, so it can be shown large
    /// and read aloud as-is.
    static func prompt(
        text: String, fromCode: String, toCode: String
    ) -> String {
        let from = lang(fromCode)
        let to = lang(toCode)
        let clean = String(
            AureaSecretRedactor.redact(text)
                .trimmingCharacters(
                    in: .whitespacesAndNewlines)
                .prefix(maxChars))
        return "Translate the following \(from.label) text "
            + "into \(to.label). Reply with the translation "
            + "only: no explanation, no quotes, no notes. "
            + "Keep names, numbers and the name AUREA as "
            + "they are. If the text is a question, keep it "
            + "a question.\n\n" + clean
    }

    /// Clean a chat reply down to the translation itself.
    static func cleanedReply(_ raw: String?) -> String? {
        guard let raw else { return nil }
        var text = raw.trimmingCharacters(
            in: .whitespacesAndNewlines)
        // Drop a leading label line some replies add.
        for prefix in ["Translation:", "翻訳:", "翻訳：",
                       "Translated text:"] {
            if text.hasPrefix(prefix) {
                text = String(text.dropFirst(prefix.count))
                    .trimmingCharacters(
                        in: .whitespacesAndNewlines)
            }
        }
        if text.count >= 2,
           (text.hasPrefix("\"") && text.hasSuffix("\""))
            || (text.hasPrefix("「") && text.hasSuffix("」")) {
            text = String(text.dropFirst().dropLast())
                .trimmingCharacters(
                    in: .whitespacesAndNewlines)
        }
        if text.isEmpty { return nil }
        return String(text.prefix(1000))
    }

    /// Text actually read aloud. Japanese readings are
    /// fixed (AUREA=オーリア) via the shared dictionary;
    /// other languages are read as written.
    static func spokenText(
        _ text: String, toCode: String
    ) -> String {
        if lang(toCode).code == "ja" {
            return AureaSpeechReading.normalize(text)
        }
        return text
    }

    static func addTurn(
        turns: [Turn], speaker: Speaker,
        fromCode: String, toCode: String,
        source: String, translated: String, nowMs: Int64
    ) -> [Turn] {
        let turn = Turn(
            id: nowMs, speaker: speaker,
            fromCode: lang(fromCode).code,
            toCode: lang(toCode).code,
            source: String(source.prefix(maxChars)),
            translated: String(translated.prefix(1000)))
        return Array((turns + [turn]).suffix(maxTurns))
    }

    /// Honest notice when on-device recognition cannot run
    /// for a language: text input still works, audio is
    /// never sent out for transcription.
    static func speechBlockNotice(
        micGranted: Bool, speechGranted: Bool,
        onDeviceSupported: Bool, code: String
    ) -> String {
        if !micGranted || !speechGranted {
            return "マイクと音声認識の許可が必要です。"
                + "設定で許可するか、文字で入力して"
                + "ください。"
        }
        if !onDeviceSupported {
            return lang(code).label
                + "の端末内聞き取りはこのiPhoneでは"
                + "使えません。音声を外へ送って文字に"
                + "することはしません。文字で入力して"
                + "ください。"
        }
        return ""
    }
}
