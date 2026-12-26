// AUREA Dive plan card (2026-12-25 user order):
// Muse-settings-style card at the top of the その他
// screen — 無料プラン ○%使用済み / 1週間の上限は
// ○月○日にリセットされます + bar / 追加のクレジット
// ○%使用済み（残り○○クレジット）・有効期限なし + bar /
// アップグレード, plus affiliate invite progress
// (招待済み○/20人, 追加されたクレジット合計).
// Numbers come only from real RPC replies
// (ai_plan_card_state #681, with an honest fallback to
// credit_weekly_free_state + credit_balance +
// kit_referral_state until #681 is applied). No token
// conversion is shown; credits only. The invite amount
// stays the existing 2 credits per successful invite.
import Foundation

enum AureaPlanCard {
    static let inviteCap = 20

    struct State: Equatable {
        var signedIn = false
        var registered: Bool? = nil
        var weeklyUsedPct: Int? = nil
        var weeklyResetLabel: String? = nil
        var weeklyMessage: String? = nil
        var balance: Double? = nil
        var additionalUsedPct: Int? = nil
        var inviteCount: Int? = nil
        var inviteCreditsTotal: Double? = nil
        var perInviteCredits: Double? = nil

        var inviteRemaining: Int? {
            inviteCount.map {
                max(AureaPlanCard.inviteCap - $0, 0)
            }
        }
        var inviteCapReached: Bool {
            (inviteCount ?? 0) >= AureaPlanCard.inviteCap
        }
        // Remaining ratios (2026-12-26): derived only
        // from real used percents; nil stays nil so no
        // ratio is invented before sign-in / connection.
        var weeklyRemainingPct: Int? {
            weeklyUsedPct.map { max(100 - $0, 0) }
        }
        var additionalRemainingPct: Int? {
            additionalUsedPct.map { max(100 - $0, 0) }
        }
        var invitePct: Int? {
            inviteCount.map {
                min($0, AureaPlanCard.inviteCap) * 100
                    / AureaPlanCard.inviteCap
            }
        }
        var weeklyLine: String {
            if let pct = weeklyUsedPct {
                return "無料プラン　\(pct)%使用済み（残り\(max(100 - pct, 0))%）"
            }
            return "無料プラン"
        }
        var resetLine: String {
            if let label = weeklyResetLabel {
                return "1週間の上限は\(label)に"
                    + "リセットされます"
            }
            return "1週間の上限は毎週月曜00:00 UTCに"
                + "リセットされます"
        }
        var additionalLine: String {
            var parts = ["追加のクレジット"]
            if let pct = additionalUsedPct {
                parts.append("\(pct)%使用済み（残り"
                    + "\(max(100 - pct, 0))%）")
            }
            if let balance {
                parts.append(
                    "残り"
                    + AureaCreditsPlan.format(balance)
                    + "クレジット")
            }
            return parts.joined(separator: "　")
        }
        var inviteLine: String {
            guard let count = inviteCount else {
                return signedIn
                    ? "招待はサインイン後に表示"
                    : "サインインすると招待の進み具合が"
                        + "見えます"
            }
            var line = "招待済み \(count)/"
                + "\(AureaPlanCard.inviteCap)人"
                + "（あと\(inviteRemaining ?? 0)人）"
            if let total = inviteCreditsTotal {
                line += "　追加されたクレジット 合計"
                    + AureaCreditsPlan.format(total)
                    + "クレジット"
            }
            return line
        }
        var inviteNote: String {
            if inviteCapReached {
                return "招待の上限"
                    + "\(AureaPlanCard.inviteCap)人に"
                    + "達しています。"
            }
            if let per = perInviteCredits {
                return "1人招待するごとに"
                    + AureaCreditsPlan.format(per)
                    + "クレジット追加されます"
                    + "（最大\(AureaPlanCard.inviteCap)人まで）。"
            }
            return "招待するごとにクレジットが"
                + "追加されます"
                + "（最大\(AureaPlanCard.inviteCap)人まで）。"
        }
    }

    /// Classify an ai_plan_card_state() reply (#681).
    /// Returns nil when the reply is not a live state,
    /// so the caller falls back to the older RPCs.
    static func classify(
        signedIn: Bool, live: Bool?,
        registered: Bool?,
        weeklyUsedPct: Int?, weeklyResetAt: String?,
        balance: Double?, additionalUsedPct: Int?,
        inviteCount: Int?,
        inviteCreditsTotal: Double?,
        perInviteCredits: Double?) -> State? {
        guard signedIn, live == true else { return nil }
        var state = State()
        state.signedIn = true
        state.registered = registered
        if registered == true {
            if let pct = weeklyUsedPct,
               (0...100).contains(pct) {
                state.weeklyUsedPct = pct
                state.weeklyResetLabel =
                    resetDateLabel(weeklyResetAt)
            }
            if let balance, balance.isFinite,
               balance >= 0 {
                state.balance = balance
            }
            if let pct = additionalUsedPct,
               (0...100).contains(pct) {
                state.additionalUsedPct = pct
            }
        }
        if let count = inviteCount, count >= 0 {
            state.inviteCount = count
        }
        if let total = inviteCreditsTotal,
           total.isFinite, total >= 0 {
            state.inviteCreditsTotal = total
        }
        if let per = perInviteCredits, per.isFinite,
           per > 0 {
            state.perInviteCredits = per
        }
        return state
    }

    /// Fallback composition from the pre-#681 RPCs.
    /// The additional-credit used percent and the invite
    /// credit total stay nil (never invented) until
    /// ai_plan_card_state answers.
    static func fallback(
        signedIn: Bool,
        weekly: AureaCreditsPlan.WeeklyFreeState,
        balance: AureaCreditsPlan.BalanceState,
        inviteCount: Int?,
        perInviteCredits: Double?) -> State {
        var state = State()
        state.signedIn = signedIn
        state.weeklyUsedPct = weekly.usedPct
        state.weeklyResetLabel = weekly.resetDateLabel
        if weekly.usedPct == nil {
            state.weeklyMessage = weekly.message
        }
        switch balance {
        case .amount(let value):
            state.registered = true
            state.balance = value
        case .linkRequired:
            state.registered = false
        case .signInRequired, .unavailable:
            state.registered = nil
        }
        if let count = inviteCount, count >= 0 {
            state.inviteCount = count
        }
        if let per = perInviteCredits, per.isFinite,
           per > 0, !state.inviteCapReached {
            state.perInviteCredits = per
        }
        return state
    }

    static func resetDateLabel(
        _ resetAt: String?) -> String? {
        guard let resetAt else { return nil }
        let parts = resetAt.split(
            whereSeparator: { !$0.isNumber })
        guard parts.count >= 3,
              let month = Int(parts[1]),
              let day = Int(parts[2]),
              (1...12).contains(month),
              (1...31).contains(day) else { return nil }
        return "\(month)月\(day)日"
    }
}
