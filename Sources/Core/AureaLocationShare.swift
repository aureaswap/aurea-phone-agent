import Foundation

// 位置情報共有 (2026-12-25, 準備中): share my
// location with a friend or the other person's AI
// (agent) only while I allow it. Never always-on:
// the user picks who and for how long (15 minutes /
// 1 hour / until the end of today), sees the sharing
// state, and can stop any time. Emergency stop
// blocks starting and stops an active session.
//
// Honest state: the delivery wiring (sending my
// location to the recipient, receiving theirs) is
// NOT connected yet. Starting only records the
// allowed session on this phone and shows my own
// location on the map when permission is granted;
// nothing is sent to anyone and no peer pin is
// invented. 準備中 stays until real wiring plus a
// real-device round trip pass.
enum AureaLocationShare {
    static let title = "位置情報の共有"
    static let preparingPill = "準備中"
    static let menuKey = "locationShare"
    static let storageKey = "aurea.locationShare.session"

    static let lead =
        "知り合いや相手のAIに、許可した時だけ"
        + "位置を共有します。常時共有はしません。"
    static let preparingNote =
        "相手へ届ける配線は準備中です。"
        + "いま開始しても、位置はまだ相手へ"
        + "送られていません。自分の位置は、"
        + "許可するとこの画面の地図で確認できます。"
    static let peerEmptyNote =
        "相手の位置はまだ届いていません（準備中）。"
        + "届くようになったら地図に表示します。"
    static let safetyNote =
        "共有は選んだ時間で自動的に終わります。"
        + "いつでも止められます。"
        + "緊急停止中は共有できません。"

    /// Who receives the location.
    enum Audience: String, CaseIterable, Codable {
        case friend
        case agent

        var label: String {
            switch self {
            case .friend: return "知り合い（友達）"
            case .agent: return "相手のAI（エージェント）"
            }
        }
        var hint: String {
            switch self {
            case .friend:
                return "友達・メッセージの相手に共有"
            case .agent:
                return "みんなで共有で接続した相手のAIに共有"
            }
        }
    }

    /// How long one allowed session lasts.
    enum Duration: String, CaseIterable, Codable {
        case minutes15
        case hour1
        case today

        var label: String {
            switch self {
            case .minutes15: return "15分"
            case .hour1: return "1時間"
            case .today: return "今日いっぱい"
            }
        }

        /// Expiry for a session started at `start`.
        /// `today` ends at the next local midnight,
        /// never a fixed 24 hours.
        func expiry(
            from start: Date,
            calendar: Calendar = .current
        ) -> Date {
            switch self {
            case .minutes15:
                return start.addingTimeInterval(15 * 60)
            case .hour1:
                return start.addingTimeInterval(60 * 60)
            case .today:
                return calendar.startOfDay(
                    for: start.addingTimeInterval(24 * 60 * 60))
            }
        }
    }

    struct Session: Codable, Equatable {
        var audience: Audience
        var recipientName: String
        var duration: Duration
        var startedAt: Date
        var expiresAt: Date

        func isActive(at now: Date) -> Bool {
            now < expiresAt
        }

        /// Whole minutes left, rounded up; 0 when over.
        func remainingMinutes(at now: Date) -> Int {
            let seconds = expiresAt.timeIntervalSince(now)
            guard seconds > 0 else { return 0 }
            return Int(ceil(seconds / 60))
        }

        var recipientLine: String {
            audience.label + "：" + recipientName
        }

        func statusLine(at now: Date) -> String {
            if isActive(at: now) {
                return "共有中（準備中：まだ相手へ"
                    + "送られていません）・あと"
                    + "\(remainingMinutes(at: now))分"
            }
            return "共有は終わっています"
        }
    }

    enum StartGate: Equatable {
        case blockedEmergencyStop
        case blockedNoRecipient
        case readyPreparing
    }

    /// Even when every condition holds the result is
    /// only .readyPreparing — delivery stays off
    /// until wiring + device E2E.
    static func startGate(
        recipientName: String,
        emergencyStopped: Bool
    ) -> StartGate {
        if emergencyStopped {
            return .blockedEmergencyStop
        }
        if recipientName.trimmingCharacters(
            in: .whitespacesAndNewlines).isEmpty {
            return .blockedNoRecipient
        }
        return .readyPreparing
    }

    static func gateNotice(_ gate: StartGate) -> String {
        switch gate {
        case .blockedEmergencyStop:
            return "緊急停止中です。位置は共有しません。"
        case .blockedNoRecipient:
            return "共有する相手の名前を入れてください。"
        case .readyPreparing:
            return "共有を始めました（準備中）。"
                + "相手へ届ける配線が終わるまで、"
                + "位置はまだ送られていません。"
        }
    }

    static func makeSession(
        audience: Audience,
        recipientName: String,
        duration: Duration,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> Session {
        Session(
            audience: audience,
            recipientName: recipientName
                .trimmingCharacters(
                    in: .whitespacesAndNewlines),
            duration: duration,
            startedAt: now,
            expiresAt: duration.expiry(
                from: now, calendar: calendar))
    }

    static let stoppedText =
        "位置の共有を止めました。"
    static let expiredText =
        "選んだ時間が終わったので、"
        + "位置の共有は自動で止まりました。"

    // MARK: - On-device session record

    static func encode(_ session: Session?) -> String {
        guard let session,
              let data = try? JSONEncoder()
                .encode(session),
              let text = String(
                data: data, encoding: .utf8)
        else { return "" }
        return text
    }

    static func decode(_ text: String) -> Session? {
        guard let data = text.data(using: .utf8)
        else { return nil }
        return try? JSONDecoder()
            .decode(Session.self, from: data)
    }

    /// The stored session, or nil when there is none
    /// or it has already expired (never always-on).
    static func liveSession(
        stored: String, now: Date = Date()
    ) -> Session? {
        guard let session = decode(stored),
              session.isActive(at: now)
        else { return nil }
        return session
    }
}
