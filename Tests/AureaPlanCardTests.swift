// Tests for AureaPlanCard (2026-12-25): Muse-style
// plan card lines + invite progress out of 20. Real
// numbers only; fallback never invents a percent or a
// credit total. Dummy data only.
import Foundation

let live = AureaPlanCard.classify(
    signedIn: true, live: true, registered: true,
    weeklyUsedPct: 100,
    weeklyResetAt: "2026-12-28T00:00:00+00:00",
    balance: 12.5, additionalUsedPct: 33,
    inviteCount: 3, inviteCreditsTotal: 6,
    perInviteCredits: 2)
expect(live != nil)
expectEqual(live?.weeklyLine, "無料プラン　100%使用済み（残り0%）")
expectEqual(live?.resetLine,
            "1週間の上限は12月28日にリセットされます")
expectEqual(live?.additionalLine,
            "追加のクレジット　33%使用済み（残り67%）　残り12.5クレジット")
expectEqual(live?.inviteLine,
            "招待済み 3/20人（あと17人）　追加されたクレジット 合計6クレジット")
expectEqual(live?.inviteNote,
            "1人招待するごとに2クレジット追加されます（最大20人まで）。")
expectEqual(live?.inviteRemaining, 17)
expectEqual(live?.weeklyRemainingPct, 0)
expectEqual(live?.additionalRemainingPct, 67)
expectEqual(live?.invitePct, 15)
expect(live?.inviteCapReached == false)

// At the cap: no next amount, cap note shown.
let capped = AureaPlanCard.classify(
    signedIn: true, live: true, registered: true,
    weeklyUsedPct: 0, weeklyResetAt: nil,
    balance: 40, additionalUsedPct: 0,
    inviteCount: 20, inviteCreditsTotal: 40,
    perInviteCredits: nil)
expectEqual(capped?.inviteRemaining, 0)
expect(capped?.inviteCapReached == true)
expectEqual(capped?.inviteNote,
            "招待の上限20人に達しています。")

// Not live / not signed in: no state, caller falls back.
expect(AureaPlanCard.classify(
    signedIn: true, live: nil, registered: nil,
    weeklyUsedPct: nil, weeklyResetAt: nil,
    balance: nil, additionalUsedPct: nil,
    inviteCount: nil, inviteCreditsTotal: nil,
    perInviteCredits: nil) == nil)
expect(AureaPlanCard.classify(
    signedIn: false, live: true, registered: true,
    weeklyUsedPct: 10, weeklyResetAt: nil,
    balance: 1, additionalUsedPct: 10,
    inviteCount: 1, inviteCreditsTotal: 2,
    perInviteCredits: 2) == nil)

// Out-of-range percents are dropped, never shown.
let bad = AureaPlanCard.classify(
    signedIn: true, live: true, registered: true,
    weeklyUsedPct: 140, weeklyResetAt: nil,
    balance: -1, additionalUsedPct: 101,
    inviteCount: -2, inviteCreditsTotal: -4,
    perInviteCredits: 0)
expect(bad?.weeklyUsedPct == nil)
expect(bad?.balance == nil)
expect(bad?.additionalUsedPct == nil)
expect(bad?.inviteCount == nil)
expect(bad?.inviteCreditsTotal == nil)
expect(bad?.perInviteCredits == nil)

// Fallback: weekly % + balance + invites/20 are real;
// additional % and credit total stay absent.
let fallback = AureaPlanCard.fallback(
    signedIn: true,
    weekly: .usage(usedPct: 30, remainingPct: 70,
                   resetAt: "2026-12-28T00:00:00+00:00"),
    balance: .amount(8),
    inviteCount: 2, perInviteCredits: 2)
expectEqual(fallback.weeklyLine, "無料プラン　30%使用済み（残り70%）")
expectEqual(fallback.additionalLine,
            "追加のクレジット　残り8クレジット")
expect(fallback.additionalUsedPct == nil)
expect(fallback.inviteCreditsTotal == nil)
expectEqual(fallback.inviteLine, "招待済み 2/20人（あと18人）")

let signedOut = AureaPlanCard.fallback(
    signedIn: false, weekly: .signInRequired,
    balance: .signInRequired,
    inviteCount: nil, perInviteCredits: nil)
expectEqual(signedOut.weeklyLine, "無料プラン")
expect(signedOut.inviteCount == nil)
