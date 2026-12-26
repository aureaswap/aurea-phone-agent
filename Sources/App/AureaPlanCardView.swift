// AUREA Dive plan card view (2026-12-25 user order):
// Muse-settings-style card shown first on the その他
// screen and on the profile screen. Real numbers only
// (AureaPlanCard.State); bars appear only with a real
// percent. Invite progress: 招待済み○/20人 plus the
// credits added in total. Upgrade stays 準備中.
#if !LAB_PAD
import SwiftUI

struct AureaPlanCardView: View {
    var openCredits: () -> Void
    var openInvite: (() -> Void)? = nil
    @State private var state: AureaPlanCard.State? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline,
                   spacing: 10) {
                Text("プラン")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.ink2)
                    .lineLimit(1)
                    .fixedSize(horizontal: true,
                               vertical: false)
                Spacer(minLength: 0)
                Text(state?.weeklyUsedPct.map {
                        "\($0)%使用済み"
                    } ?? "無料プラン")
                    .font(.system(size: 19, weight: .heavy))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .fixedSize(horizontal: true,
                               vertical: false)
            }

            // 無料プラン ○%使用済み
            HStack(alignment: .firstTextBaseline,
                   spacing: 10) {
                Text("無料プラン")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .fixedSize(horizontal: true,
                               vertical: false)
                Spacer(minLength: 0)
                if let pct = state?.weeklyUsedPct {
                    Text("\(pct)%使用済み")
                        .font(.system(size: 22,
                                      weight: .heavy))
                        .foregroundStyle(AureaReadable.gold)
                        .lineLimit(1)
                        .fixedSize(horizontal: true,
                                   vertical: false)
                        .accessibilityIdentifier(
                            "plan-card-weekly")
                }
            }
            .padding(.top, 9)
            Text(state?.resetLine
                 ?? "1週間の上限は毎週月曜00:00 UTCに"
                    + "リセットされます")
                .font(.system(size: 12.5))
                .foregroundStyle(Theme.ink2)
                .lineLimit(2)
                .padding(.top, 3)
            if let pct = state?.weeklyUsedPct {
                bar(fraction: Double(pct) / 100.0,
                    identifier: "plan-card-weekly-bar")
            } else {
                Text(state?.weeklyMessage
                     ?? "無料プランを確認しています…")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.ink2)
                    .lineLimit(2)
                    .padding(.top, 6)
                    .accessibilityIdentifier(
                        "plan-card-weekly")
            }

            Divider().padding(.vertical, 12)

            // 追加のクレジット ○%使用済み（残り○○）
            HStack(alignment: .firstTextBaseline,
                   spacing: 10) {
                Text("追加のクレジット")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .fixedSize(horizontal: true,
                               vertical: false)
                Spacer(minLength: 0)
                if let pct = state?.additionalUsedPct {
                    Text("\(pct)%使用済み")
                        .font(.system(size: 22,
                                      weight: .heavy))
                        .foregroundStyle(AureaReadable.gold)
                        .lineLimit(1)
                        .fixedSize(horizontal: true,
                                   vertical: false)
                        .accessibilityIdentifier(
                            "plan-card-additional")
                }
            }
            Text(additionalSub)
                .font(.system(size: 12.5))
                .foregroundStyle(Theme.ink2)
                .lineLimit(2)
                .padding(.top, 3)
                .accessibilityIdentifier(
                    "plan-card-additional-sub")
            if let pct = state?.additionalUsedPct {
                bar(fraction: Double(pct) / 100.0,
                    identifier: "plan-card-additional-bar")
            }

            Divider().padding(.vertical, 12)

            // 招待 ○/20人 + 追加クレジット合計
            HStack(alignment: .firstTextBaseline,
                   spacing: 10) {
                Text("友達を招待")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .fixedSize(horizontal: true,
                               vertical: false)
                Spacer(minLength: 0)
                if let count = state?.inviteCount {
                    Text("\(count)/"
                         + "\(AureaPlanCard.inviteCap)人")
                        .font(.system(size: 22,
                                      weight: .heavy))
                        .foregroundStyle(AureaReadable.gold)
                        .lineLimit(1)
                        .fixedSize(horizontal: true,
                                   vertical: false)
                        .accessibilityIdentifier(
                            "plan-card-invite")
                }
            }
            Text(state?.inviteLine
                 ?? "招待の進み具合を確認しています…")
                .font(.system(size: 12.5))
                .foregroundStyle(Theme.ink2)
                .lineLimit(2)
                .padding(.top, 3)
            Text(state?.inviteNote
                 ?? "招待するごとにクレジットが"
                    + "追加されます（最大"
                    + "\(AureaPlanCard.inviteCap)人まで）。")
                .font(.system(size: 12.5))
                .foregroundStyle(Theme.ink2)
                .lineLimit(2)
                .padding(.top, 2)
            if let count = state?.inviteCount {
                bar(fraction: Double(
                        min(count, AureaPlanCard.inviteCap))
                        / Double(AureaPlanCard.inviteCap),
                    identifier: "plan-card-invite-bar")
            }
            if let openInvite {
                Button(action: openInvite) {
                    Text("招待コードを見る")
                        .font(.system(size: 15,
                                      weight: .bold))
                        .foregroundStyle(AureaReadable.gold)
                        .frame(maxWidth: .infinity,
                               minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.top, 6)
                .accessibilityIdentifier(
                    "plan-card-invite-open")
            }

            Button(action: openCredits) {
                HStack(spacing: 8) {
                    Text("アップグレード")
                        .font(.system(size: 16,
                                      weight: .heavy))
                        .lineLimit(1)
                        .fixedSize(horizontal: true,
                                   vertical: false)
                    Text("準備中")
                        .font(.system(size: 11,
                                      weight: .heavy))
                        .lineLimit(1)
                        .fixedSize(horizontal: true,
                                   vertical: false)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .overlay(Capsule().strokeBorder(
                            Color.black.opacity(0.45),
                            lineWidth: 1))
                }
                .foregroundStyle(Color(red: 0x23 / 255,
                                       green: 0x1A / 255,
                                       blue: 0x04 / 255))
                .frame(maxWidth: .infinity, minHeight: 46)
                .background(LinearGradient(
                    colors: [Color(red: 1.0,
                                   green: 0xE0 / 255,
                                   blue: 0x8A / 255),
                             Color(red: 1.0,
                                   green: 0xB5 / 255,
                                   blue: 0x2E / 255)],
                    startPoint: .leading,
                    endPoint: .trailing),
                    in: RoundedRectangle(cornerRadius: 16,
                                         style: .continuous))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.top, 12)
            .accessibilityIdentifier("plan-card-upgrade")
            Text(AureaPlanUpgrade.specialLine)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Theme.ink2)
                .lineLimit(2)
                .padding(.top, 8)
        }
        .padding(.horizontal, AureaReadable.screenPadding)
        .padding(.vertical, 14)
        .aureaReadableCard(plan: true)
        .accessibilityIdentifier("plan-card")
        .task {
            state = await AureaAccountClient()
                .planCardState()
        }
    }

    private var additionalSub: String {
        guard let state else {
            return "残りを確認しています…・有効期限なし"
        }
        if let balance = state.balance {
            return "残り"
                + AureaCreditsPlan.format(balance)
                + "クレジット・有効期限なし"
        }
        if !state.signedIn {
            return "サインインすると残りが見えます"
                + "・有効期限なし"
        }
        if state.registered == false {
            return "アカウントの紐づけ後に表示"
                + "・有効期限なし"
        }
        return "残りは接続後に表示・有効期限なし"
    }

    private func bar(fraction: Double,
                     identifier: String) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.ink.opacity(0.12))
                Capsule()
                    .fill(LinearGradient(
                        colors: [AureaReadable.purple,
                                 AureaReadable.gold],
                        startPoint: .leading,
                        endPoint: .trailing))
                    .frame(width: geo.size.width
                           * min(max(fraction, 0), 1))
            }
        }
        .frame(height: 10)
        .padding(.top, 8)
        .accessibilityIdentifier(identifier)
    }
}
#endif
