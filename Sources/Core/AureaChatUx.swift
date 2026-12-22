// AUREA Dive build 30: chat UX parity with Android v61/v62
// (typing / read / quote / reaction / voice-memo metadata),
// shared-space and phone-PC link pure logic.
// Pure logic only: no UI/device frameworks, unit-testable.
// Safety: quote text is secret-redacted and never re-executes an
// old operation; reactions/voice memos stay on-device; shared and
// phone-PC actions need approval before any external send;
// emergency stop blocks operations, never ordinary conversation.
import Foundation

enum AureaChatUx {
    static let typingLabel = "ヴェルトが入力中..."
    static let reactions = ["👍", "❤️", "😊", "🎉", "🙏"]
    // Build 34: the long-press menu is these emoji only,
    // with no text label of any kind.
    static let longPressMenuItems = reactions

    // Build 32: typing shows from send until the reply lands
    // (or the send is cancelled); it never stays on after.
    enum TypingPhase: Equatable { case idle, waiting }
    static func typingPhase(sent: Bool, replyReceived: Bool,
                            cancelled: Bool) -> TypingPhase {
        sent && !replyReceived && !cancelled ? .waiting : .idle
    }
    static func showsTyping(_ phase: TypingPhase) -> Bool {
        phase == .waiting
    }

    enum ReadState: Equatable { case sent, read }
    static func readState(replyReceived: Bool) -> ReadState {
        replyReceived ? .read : .sent
    }
    static func readLabel(_ state: ReadState) -> String {
        state == .read ? "既読" : "送信済み"
    }

    /// Quote bar text: redacted, single line, capped.
    static func quotePreview(_ text: String) -> String {
        let flat = AureaSecretRedactor.redact(text)
            .replacingOccurrences(of: "\n", with: " ")
        return String(flat.prefix(80))
    }

    // Build 33: quote bar shows a label + redacted preview;
    // blank bubbles cannot be quoted; history text is built
    // here so the engine still receives only the new text.
    static let quoteLabel = "引用"
    static func canQuote(_ text: String) -> Bool {
        !text.trimmingCharacters(
            in: .whitespacesAndNewlines).isEmpty
    }
    static func quoteHistoryText(quote: String?,
                                 newText: String) -> String {
        guard let quote, canQuote(quote) else { return newText }
        return "「\(quotePreview(quote))」への返信: \(newText)"
    }

    /// Intent is judged on the new message only, so quoting an
    /// old operation never re-runs it.
    static func intent(newText: String, quote: String?)
        -> AureaChatIntent {
        _ = quote
        return AureaChatReply.intent(newText)
    }

    /// Toggle a reaction: same tap again removes it.
    static func toggledReaction(current: String?,
                                tapped: String) -> String? {
        guard reactions.contains(tapped) else { return current }
        return current == tapped ? nil : tapped
    }

    // Voice memo (on-device only, 準備中): metadata carries no
    // path and no transcript; too-short takes are not saved.
    static let voiceMemoMinSeconds = 1.0
    static let voiceMemoMaxCount = 20
    static func shouldSaveVoiceMemo(seconds: Double) -> Bool {
        seconds >= voiceMemoMinSeconds
    }
    static let voiceMemoTooShortMessage =
        "短すぎるため音声メモを保存しませんでした。"
    static let voiceMemoPreparingLabel =
        "音声メモを録る（端末内のみ・準備中）"
    // Build 35: sheet shows elapsed time and each kept take
    // as m:ss. Still length only, on-device, no audio/path.
    static func voiceMemoDurationLabel(seconds: Double)
        -> String {
        let total = max(0, Int(seconds.rounded()))
        let rest = total % 60
        return "\(total / 60):\(rest < 10 ? "0" : "")\(rest)"
    }
    static let voiceMemoOnDeviceNotice =
        "このiPhoneの中だけに残ります。外部へ送信しません（準備中）。"
}

/// Build 40 pin: one pinned message, shown at the top of
/// the transcript, secret-redacted and capped; tapping the
/// same message again unpins. Persisted on-device only.
enum AureaChatPin {
    static let label = "ピン留め"
    static func pinnedText(_ text: String) -> String {
        String(AureaSecretRedactor.redact(text)
            .replacingOccurrences(of: "\n", with: " ")
            .prefix(120))
    }
    static func toggled(current: String?,
                        tapped: String) -> String? {
        let next = pinnedText(tapped)
        guard !next.trimmingCharacters(
            in: .whitespaces).isEmpty else { return current }
        return current == next ? nil : next
    }
}

/// Build 39 suggestion chips: tapping sends immediately;
/// free text in the composer always stays available.
/// Suggestions follow the last assistant reply, capped at 3.
enum AureaChatSuggestions {
    static let maxChips = 3
    static func suggestions(lastReply: String?) -> [String] {
        guard let lastReply, !lastReply.isEmpty else {
            return ["こんにちは", "今日は何曜日ですか",
                    "Safariを開いて"]
        }
        if lastReply.contains("？") || lastReply.contains("?") {
            return ["はい", "いいえ", "もう少し詳しく教えて"]
        }
        if lastReply.contains("準備中") {
            return ["ほかにできることは？", "こんにちは",
                    "今日は何曜日ですか"]
        }
        if lastReply.contains("緊急停止") {
            return ["こんにちは", "今日は何曜日ですか",
                    "ありがとう"]
        }
        return ["ありがとう", "もう少し詳しく教えて",
                "ほかにできることは？"]
    }
}

/// Build 37 send queue: while a chat/run is active, extra
/// sends wait in order (cap 5, no consecutive duplicates)
/// and run one by one; the UI lists them with a cancel.
enum AureaChatQueue {
    static let maxQueued = 5
    static func enqueue(_ queue: [String],
                        _ item: String) -> [String] {
        let trimmed = item.trimmingCharacters(
            in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, queue.count < maxQueued,
              queue.last != trimmed else { return queue }
        return queue + [trimmed]
    }
    static func dequeue(_ queue: [String])
        -> (next: String?, rest: [String]) {
        guard let first = queue.first else { return (nil, []) }
        return (first, Array(queue.dropFirst()))
    }
    static func label(index: Int, item: String) -> String {
        "待ち\(index + 1): \(String(item.prefix(40)))"
    }
}

/// Shared space (共同共有画面, 準備中): list/plan/tasks with a
/// per-person scope. Default scope shares free time only;
/// passwords/payment details are never shared; nothing is sent
/// externally without approval.
enum AureaSharedScope: String, CaseIterable {
    case freeTimeOnly
    case titlesOnly
    case details
    var label: String {
        switch self {
        case .freeTimeOnly: return "空き時間だけ"
        case .titlesOnly: return "予定の名前だけ"
        case .details: return "詳しい内容も"
        }
    }
}

enum AureaSharedSpace {
    static let defaultScope = AureaSharedScope.freeTimeOnly
    static let preparingNotice =
        "相手のAUREAとの実接続は準備中です。承認しても外部送信されず、提案はこの会話に記録されるだけです。"
    static func containsSecret(_ text: String) -> Bool {
        let t = text.lowercased()
        return ["パスワード", "password", "カード番号", "支払い情報",
                "秘密鍵", "seed phrase"].contains { t.contains($0) }
    }
    static func canPropose(text: String, approved: Bool) -> Bool {
        approved && !containsSecret(text)
    }
}

/// Phone-PC link (スマホPC連動, 準備中): phone approves/stops,
/// PC executes. Send/purchase/delete/sign/share always wait for
/// approval; emergency stop is always available and releasing it
/// never auto-resumes; notices are approval-waiting and done only.
enum AureaPhonePcLink {
    static let approvalCategories = [
        "送信", "購入", "削除", "署名", "共有",
    ]
    static func needsApproval(category: String) -> Bool {
        approvalCategories.contains(category)
    }
    static func canExecute(category: String, approved: Bool,
                           emergencyStopped: Bool) -> Bool {
        if emergencyStopped { return false }
        return !needsApproval(category: category) || approved
    }
    static let preparingNotice =
        "スマホとPCの実接続は準備中です。承認してもPCへ送信されません。"
    // Notices only when approval is waiting and when work ends.
    static let noticeKinds = ["承認待ち", "終わったとき"]
}
