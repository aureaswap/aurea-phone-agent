// AUREA Dive build 24 phone-plus layer (build 23 parity + fixes) (added 2026-12-20, Apache-2.0
// fork modification). Pure logic ported from the Android v26 spec:
// voice persona choice (yamato default / mio, same ids as the web
// chat), hands-free conversation-loop decisions, chat-history
// persistence codec, approval-sheet countdown wording and
// screen-share recovery detection. No UI or device frameworks here,
// so Scripts/test.sh can unit-test it on macOS.
//
// Safety invariants (same as Android):
// - Conversation mode never re-listens after an emergency stop,
//   while a run/approval is active, or past a turn cap.
// - History entries are secret-redacted before encoding; the codec
//   caps count/length and drops blanks.
// - Screen-share consent is single-use on iOS too, so recovery is
//   "ask the user to grant again", never a silent restart.
// - AUREA is always read 「オーリア」 in spoken text.
import Combine
import Foundation

enum AureaVoicePersona: String, CaseIterable {
    case yamato
    case mio

    /// Unknown/blank values fall back to the default (yamato).
    static func normalize(_ raw: String?) -> AureaVoicePersona {
        guard let raw else { return .yamato }
        return AureaVoicePersona(
            rawValue: raw.trimmingCharacters(in: .whitespaces)
                .lowercased()) ?? .yamato
    }

    var label: String { rawValue }

    var next: AureaVoicePersona { self == .yamato ? .mio : .yamato }

    // On-device TTS has no persona voices; a small pitch/rate offset
    // keeps the two choices audibly distinct until server audio is
    // ready. Server requests carry the persona id itself.
    var pitchMultiplier: Float { self == .mio ? 1.12 : 0.94 }
    var rateMultiplier: Float { self == .mio ? 1.02 : 0.98 }

    /// Build 55: yamato is the default; the spoken brand
    /// reading is always オーリア for both voices.
    static let defaultPersona = AureaVoicePersona.yamato
    static let spokenName = "オーリア"
    var isDefault: Bool { self == Self.defaultPersona }
    var detail: String {
        self == .yamato
            ? "yamato（既定・落ち着いた声）"
            : "mio（明るい声）"
    }
    var selectedMessage: String {
        "声を\(label)にしました。\(Self.spokenName)です。"
    }
}

enum AureaConversationLoop {
    static let maxTurns = 20
    static let maxConsecutiveNoSpeech = 2
    static let relistenDelayMs = 900

    /// Whether to start listening again after a finished run.
    /// Emergency-stop reasons never re-listen. Approval rejection
    /// may (the user can give a different instruction).
    static func shouldRelisten(enabled: Bool, finishedReason: String,
                               emergencyStop: Bool, runActive: Bool,
                               turnsSoFar: Int) -> Bool {
        if !enabled || emergencyStop || runActive { return false }
        if ["emergency_stopped", "stopped_by_user", "stopped",
            "緊急停止しました", "停止しました"].contains(finishedReason) {
            return false
        }
        return turnsSoFar < maxTurns
    }

    static func loopEndedMessage() -> String {
        "聞き取りを終了しました。マイクをタップすると再開します。"
    }

    static func turnCapMessage() -> String {
        "長く話したので一度聞き取りを終了しました。"
            + "マイクをタップすると続けられます。"
    }
}

enum AureaChatHistory {
    static let maxEntries = 30
    static let maxEntryChars = 500

    struct Entry: Equatable {
        let fromUser: Bool
        let text: String
    }

    static func sanitize(_ entries: [Entry]) -> [Entry] {
        let cleaned = entries.map {
            Entry(fromUser: $0.fromUser,
                  text: String($0.text
                      .trimmingCharacters(in: .whitespacesAndNewlines)
                      .prefix(maxEntryChars)))
        }.filter { !$0.text.isEmpty }
        return Array(cleaned.suffix(maxEntries))
    }

    /// One entry per line: "u\t<escaped>" / "a\t<escaped>".
    static func encode(_ entries: [Entry]) -> String {
        sanitize(entries).map { entry in
            (entry.fromUser ? "u" : "a") + "\t" + escape(entry.text)
        }.joined(separator: "\n")
    }

    static func decode(_ raw: String?) -> [Entry] {
        guard let raw, !raw.trimmingCharacters(
            in: .whitespacesAndNewlines).isEmpty else { return [] }
        let entries: [Entry] = raw.split(separator: "\n").compactMap { line in
            guard let tab = line.firstIndex(of: "\t"),
                  tab > line.startIndex else { return nil }
            let who = String(line[line.startIndex..<tab])
            guard who == "u" || who == "a" else { return nil }
            return Entry(fromUser: who == "u",
                         text: unescape(String(line[line.index(after: tab)...])))
        }
        return sanitize(entries)
    }

    static func append(_ entries: [Entry], _ entry: Entry) -> [Entry] {
        // Build 31 duplicate guard: the same assistant reply
        // appended twice in a row (no user entry between) is one
        // bubble, not two. A repeated reply after a new user
        // message, and repeated user messages, are kept.
        let current = sanitize(entries)
        // Build 47: a retry may re-append the same reply
        // with different spacing / trailing punctuation;
        // that is still one bubble. A repeat after a user
        // entry, and repeated user entries, stay kept
        // (build 31 regression rule).
        if let next = sanitize([entry]).first,
           !next.fromUser, let last = current.last,
           !last.fromUser,
           normalizedForDedupe(last.text)
               == normalizedForDedupe(next.text) {
            return current
        }
        return sanitize(entries + [entry])
    }

    static func normalizedForDedupe(_ text: String) -> String {
        var flat = text.split(
            whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
        while let last = flat.last,
              "。．.!！?？".contains(last) {
            flat.removeLast()
        }
        return flat.trimmingCharacters(in: .whitespaces)
    }

    private static func escape(_ s: String) -> String {
        s.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\n", with: "\\n")
            .replacingOccurrences(of: "\r", with: "\\r")
            .replacingOccurrences(of: "\t", with: "\\t")
    }

    private static func unescape(_ s: String) -> String {
        var out = ""
        var index = s.startIndex
        while index < s.endIndex {
            let c = s[index]
            let next = s.index(after: index)
            if c == "\\", next < s.endIndex {
                switch s[next] {
                case "n": out.append("\n"); index = s.index(after: next)
                case "r": out.append("\r"); index = s.index(after: next)
                case "t": out.append("\t"); index = s.index(after: next)
                case "\\": out.append("\\"); index = s.index(after: next)
                default: out.append(c); index = next
                }
            } else {
                out.append(c)
                index = next
            }
        }
        return out
    }
}

enum AureaApprovalSheetInfo {
    /// Matches AureaActionGuard.defaultTTLms (120s): the sheet
    /// countdown and the grant expiry are the same deadline.
    static let timeoutMs: Int64 = 120_000

    static func remainingSeconds(deadlineMs: Int64, nowMs: Int64) -> Int {
        max(0, Int((deadlineMs - nowMs + 999) / 1000))
    }

    static func categoryJapanese(_ category: String) -> String {
        AureaApprovalCategory(rawValue: category)?.japaneseLabel ?? category
    }

    static func message(label: String, category: String,
                        remainingSec: Int) -> String {
        "カテゴリ: \(categoryJapanese(category))\n"
            + "対象: \(label)\n"
            + "承認するとこの操作だけを1回実行します。\n"
            + "残り\(remainingSec)秒で自動的に却下されます。実行しますか？"
    }
}

/// Server approval binding (build 24): the needs_approval reply
/// carries {label, category, x, y, screen_fingerprint}; after the
/// user taps 許可する the client sends it back exactly once as
/// approved_bindings, so the server only honours the approval for
/// that target on that screen (a changed screen re-asks). It is
/// single-transmission and expires with the 120s sheet deadline.
struct AureaApprovalBinding: Equatable {
    let label: String
    let category: String
    let x: Int
    let y: Int
    let screenFingerprint: String
    let issuedAtMs: Int64

    static func parse(_ raw: [String: Any]?, nowMs: Int64)
        -> AureaApprovalBinding? {
        guard let raw,
              let label = raw["label"] as? String, !label.isEmpty,
              let fingerprint = raw["screen_fingerprint"] as? String,
              !fingerprint.isEmpty else { return nil }
        return AureaApprovalBinding(
            label: label,
            category: raw["category"] as? String ?? "",
            x: (raw["x"] as? NSNumber)?.intValue ?? 0,
            y: (raw["y"] as? NSNumber)?.intValue ?? 0,
            screenFingerprint: fingerprint,
            issuedAtMs: nowMs)
    }

    func isFresh(nowMs: Int64) -> Bool {
        nowMs - issuedAtMs < AureaApprovalSheetInfo.timeoutMs
    }

    var payload: [String: Any] {
        ["label": AureaSecretRedactor.redact(label),
         "category": category, "x": x, "y": y,
         "screen_fingerprint": screenFingerprint]
    }
}

enum AureaScreenShareRecovery {
    /// True when a share that was active disappeared without the
    /// user stopping it and without an emergency stop (system
    /// revoke / lock-screen stop). Consent is single-use, so the
    /// only recovery is asking the user to grant again.
    static func needsReconsentNotice(wasActive: Bool, isActive: Bool,
                                     userStopped: Bool,
                                     emergencyStop: Bool) -> Bool {
        wasActive && !isActive && !userStopped && !emergencyStop
    }

    static func noticeMessage() -> String {
        "画面共有が止まりました。もう一度使う場合は、"
            + "「準備して待機する」から許可してください。"
    }
}

/// Persisted phone-plus preferences (voice persona, conversation
/// mode, chat history). Defaults mirror Android v26: yamato,
/// conversation mode OFF (explicit opt-in), empty history.
final class AureaPhonePreferences: ObservableObject {
    static let shared = AureaPhonePreferences()

    @Published private(set) var voicePersona: AureaVoicePersona
    @Published private(set) var conversationMode: Bool
    @Published private(set) var history: [AureaChatHistory.Entry]
    /// Build 40: pinned message (redacted), on-device only.
    @Published private(set) var pinnedText: String?

    private let defaults: UserDefaults
    private static let personaKey = "aurea.voicePersona"
    private static let conversationKey = "aurea.conversationMode"
    private static let historyKey = "aurea.chatHistory"
    private static let pinKey = "aurea.pinnedText"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        voicePersona = AureaVoicePersona.normalize(
            defaults.string(forKey: Self.personaKey))
        conversationMode = defaults.object(
            forKey: Self.conversationKey) as? Bool == true
        history = AureaChatHistory.decode(
            defaults.string(forKey: Self.historyKey))
        let pin = defaults.string(forKey: Self.pinKey)
        pinnedText = (pin?.isEmpty == false) ? pin : nil
    }

    func setPinnedText(_ text: String?) {
        pinnedText = text.map { AureaChatPin.pinnedText($0) }
        defaults.set(pinnedText ?? "", forKey: Self.pinKey)
    }

    func setVoicePersona(_ persona: AureaVoicePersona) {
        voicePersona = persona
        defaults.set(persona.rawValue, forKey: Self.personaKey)
    }

    func cycleVoicePersona() {
        setVoicePersona(voicePersona.next)
    }

    func setConversationMode(_ on: Bool) {
        conversationMode = on
        defaults.set(on, forKey: Self.conversationKey)
    }

    /// History is redacted before it is stored, exactly like the
    /// on-screen log sink.
    func appendHistory(fromUser: Bool, text: String) {
        history = AureaChatHistory.append(
            history,
            AureaChatHistory.Entry(
                fromUser: fromUser,
                text: AureaSecretRedactor.redact(text)))
        defaults.set(AureaChatHistory.encode(history),
                     forKey: Self.historyKey)
    }

    func clearHistory() {
        history = []
        defaults.set("", forKey: Self.historyKey)
    }
}
