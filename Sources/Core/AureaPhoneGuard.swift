// 電話の成果証明・音声切替・同じ番号への1日上限
// (2026-12-26, 準備中, Android PhoneGuard parity).
// Pure logic: no contract, no dialing, no charge.
// Numbers are never stored raw (hash key only).
import Foundation
import CryptoKit

enum AureaPhoneGuard {
    enum Verdict: Equatable {
        case proven, unproven, noAnswer, failed
    }

    struct Evidence {
        var answered: Bool
        var durationSec: Int = 0
        var confirmationInTranscript: Bool = false
        var confirmationCode: Bool = false
        var refused: Bool = false
        var hasRecord: Bool = false
    }

    private static let confirmMarkers = [
        "予約できました", "予約が完了", "承りました",
        "受け付けました", "確定しました",
        "お待ちしております", "confirmed", "booked",
        "reservation is complete",
    ]
    private static let refuseMarkers = [
        "お受けできません", "満席", "空きがありません",
        "対応できません", "fully booked",
        "cannot accept",
    ]

    static func transcriptConfirms(
        _ transcript: String) -> Bool {
        confirmMarkers.contains {
            transcript.range(
                of: $0, options: .caseInsensitive) != nil
        }
    }

    static func transcriptRefuses(
        _ transcript: String) -> Bool {
        refuseMarkers.contains {
            transcript.range(
                of: $0, options: .caseInsensitive) != nil
        }
    }

    static func judge(_ e: Evidence) -> Verdict {
        if !e.answered { return .noAnswer }
        if e.refused { return .failed }
        if e.durationSec >= 20 && e.hasRecord
            && (e.confirmationInTranscript
                || e.confirmationCode) {
            return .proven
        }
        return .unproven
    }

    static func verdictLine(_ v: Verdict) -> String {
        switch v {
        case .proven:
            return "成果証明：確認できました"
                + "（通話記録と確認の証拠あり）"
        case .unproven:
            return "成果証明：まだ確認できていません"
                + "（証拠が揃うまで完了とは言いません）"
        case .noAnswer:
            return "成果証明：つながりませんでした"
                + "（不在・話し中など）"
        case .failed:
            return "成果証明：相手に断られました"
                + "（別の方法を提案します）"
        }
    }

    enum Voice: String, Equatable {
        case natural = "自然で人間らしい声"
        case bright = "明るい声"
        case calm = "落ち着いた声"
        var label: String { rawValue }
    }

    struct VoiceState: Equatable {
        var current: Voice = .natural
        var pending: Voice? = nil
        var speaking: Bool = false
    }

    static func requestVoice(
        _ s: VoiceState, _ next: Voice) -> VoiceState {
        if next == s.current && s.pending == nil {
            return s
        }
        var out = s
        if s.speaking {
            out.pending = next
        } else {
            out.current = next
            out.pending = nil
        }
        return out
    }

    static func utteranceDone(
        _ s: VoiceState) -> VoiceState {
        VoiceState(current: s.pending ?? s.current,
                   pending: nil, speaking: false)
    }

    static let dailyCapPerNumber = 3

    static func normalizeDigits(
        _ number: String) -> String {
        var d = number.filter { $0.isNumber }
        if d.hasPrefix("81") && d.count >= 11 {
            d = "0" + String(d.dropFirst(2))
        }
        return d
    }

    static func destinationKey(
        _ number: String) -> String {
        let digest = SHA256.hash(
            data: Data(normalizeDigits(number).utf8))
        return String(digest.map {
            String(format: "%02x", $0)
        }.joined().prefix(32))
    }

    static func encodeCounts(
        day: String,
        counts: [String: Int]) -> String {
        day + "|" + counts.keys.sorted().map {
            "\($0)=\(counts[$0] ?? 0)"
        }.joined(separator: ";")
    }

    static func decodeCounts(
        _ encoded: String,
        today: String) -> [String: Int] {
        let parts = encoded.split(
            separator: "|", maxSplits: 1).map(String.init)
        guard parts.count == 2, parts[0] == today,
              !parts[1].isEmpty else { return [:] }
        var out: [String: Int] = [:]
        for entry in parts[1].split(separator: ";") {
            let kv = entry.split(
                separator: "=", maxSplits: 1)
                .map(String.init)
            if kv.count == 2, let n = Int(kv[1]), n > 0 {
                out[kv[0]] = n
            }
        }
        return out
    }

    struct CapDecision: Equatable {
        var allowed: Bool
        var usedToday: Int
        var remaining: Int
        var line: String
    }

    static func checkCap(
        _ encoded: String, today: String,
        number: String,
        cap: Int = dailyCapPerNumber) -> CapDecision {
        let used = decodeCounts(encoded, today: today)[
            destinationKey(number)] ?? 0
        let remaining = max(0, cap - used)
        return CapDecision(
            allowed: used < cap, usedToday: used,
            remaining: remaining,
            line: used < cap
                ? "同じ番号への発信：今日あと\(remaining)回まで"
                    + "（1日上限\(cap)回・迷惑防止）"
                : "同じ番号への発信：今日の上限\(cap)"
                    + "回に達しました。明日またどうぞ。")
    }

    static func recordCall(
        _ encoded: String, today: String,
        number: String) -> String {
        var counts = decodeCounts(encoded, today: today)
        let key = destinationKey(number)
        counts[key] = (counts[key] ?? 0) + 1
        return encodeCounts(day: today, counts: counts)
    }
}
