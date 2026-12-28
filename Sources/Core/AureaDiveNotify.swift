import Foundation

/// Dive app notifications (2026-12-28): friend request /
/// message received / agent reply / approval waiting /
/// work done. Per-kind ON/OFF + sound ON/OFF, default ON.
/// Bodies are FIXED generic text only: sender names,
/// message text, goal text and secrets never enter a
/// notification. Sound is the in-house original receive
/// tone (aurea_receive.wav, generated 2026-12-28; no
/// third-party sound copied). Local notifications only;
/// server push (APNs) is still 準備中, so friend/message
/// notices fire when the app polls dive-social.
enum AureaDiveNotify {
    enum Kind: String, CaseIterable {
        case friendRequest = "friend_request"
        case message
        case agentReply = "agent_reply"
        case approval
        case done

        var label: String {
            switch self {
            case .friendRequest: return "友達追加の申請"
            case .message: return "メッセージ受信"
            case .agentReply: return "エージェントの返信"
            case .approval: return "承認待ち"
            case .done: return "作業完了"
            }
        }

        var title: String {
            switch self {
            case .friendRequest:
                return "AUREA 友達追加の申請"
            case .message: return "AUREA 新しいメッセージ"
            case .agentReply: return "AUREA 返信があります"
            case .approval: return "AUREA 承認が必要です"
            case .done: return "AUREA 作業が終わりました"
            }
        }

        /// Generic body only; never interpolate content.
        var body: String {
            switch self {
            case .friendRequest:
                return "友達追加の申請が届いています。"
                    + "アプリで確認してください。"
            case .message:
                return "新しいメッセージがあります。"
                    + "アプリで確認してください。"
            case .agentReply:
                return "エージェントから返信があります。"
                    + "アプリで確認してください。"
            case .approval:
                return "承認をお願いしています。"
                    + "アプリで確認してください。"
            case .done:
                return "頼まれた作業が終わりました。"
                    + "アプリで確認してください。"
            }
        }

        var identifier: String {
            "aurea-dive-" + rawValue
        }

        var prefKey: String { "aurea_dive_notify_" + rawValue }
    }

    static let soundKey = "aurea_dive_notify_sound"
    /// Original in-house tone bundled with the app.
    static let soundName = "aurea_receive.wav"

    static func kindEnabled(
        _ kind: Kind,
        defaults: UserDefaults = .standard
    ) -> Bool {
        defaults.object(forKey: kind.prefKey) == nil
            || defaults.bool(forKey: kind.prefKey)
    }

    static func setKindEnabled(
        _ kind: Kind, _ on: Bool,
        defaults: UserDefaults = .standard
    ) {
        defaults.set(on, forKey: kind.prefKey)
    }

    static func soundEnabled(
        defaults: UserDefaults = .standard
    ) -> Bool {
        defaults.object(forKey: soundKey) == nil
            || defaults.bool(forKey: soundKey)
    }

    static func setSoundEnabled(
        _ on: Bool, defaults: UserDefaults = .standard
    ) {
        defaults.set(on, forKey: soundKey)
    }

    /// New-arrival detection for foreground polling.
    /// First sight (seen < 0) records silently.
    static func grew(seen: Int, now: Int) -> Bool {
        seen >= 0 && now > seen
    }

    static func seenCount(
        _ key: String, defaults: UserDefaults = .standard
    ) -> Int {
        defaults.object(forKey: "aurea_dive_seen_" + key) == nil
            ? -1
            : defaults.integer(forKey: "aurea_dive_seen_" + key)
    }

    static func setSeenCount(
        _ key: String, _ count: Int,
        defaults: UserDefaults = .standard
    ) {
        defaults.set(count, forKey: "aurea_dive_seen_" + key)
    }
}
