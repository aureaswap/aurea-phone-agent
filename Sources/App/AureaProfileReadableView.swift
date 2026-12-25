// AUREA Dive build 91: readable profile / place screens
// from the approved 390x844 sample (2026-12-24,
// aurea-smartphone-ui-readable-2026-12-24). Rounded
// cards, generous spacing, one-line pills that never
// crush, bottom tabs チャット/場所/プロフィール/その他.
// Weekly-free percent and credit balance come only from
// the real account replies (AureaAccountClient); when
// they cannot be read the screen says so and invents no
// number. Unfinished items keep their 準備中 pill.
#if !LAB_PAD
import SwiftUI

enum AureaReadable {
    static let gold = Color(red: 1.0, green: 0xD7 / 255,
                            blue: 0x6A / 255)
    static let purple = Color(red: 0xB7 / 255,
                              green: 0x8C / 255,
                              blue: 1.0)
    static let live = Color(red: 0x7D / 255, green: 1.0,
                            blue: 0xB0 / 255)
    static let cardRadius: CGFloat = 24
    static let screenPadding: CGFloat = 18
    static let cardGap: CGFloat = 10
    static let rowMinHeight: CGFloat = 47
}

/// Status pill: always one line, never squeezed.
struct AureaReadablePill: View {
    let text: String
    var live = false

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .heavy))
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 9).padding(.vertical, 4)
            .foregroundStyle(live ? AureaReadable.live
                                  : Color(red: 0xC9 / 255,
                                          green: 0xB8 / 255,
                                          blue: 1.0))
            .background((live ? AureaReadable.live
                              : AureaReadable.purple)
                            .opacity(0.12), in: Capsule())
            .overlay(Capsule().strokeBorder(
                (live ? AureaReadable.live
                      : AureaReadable.purple).opacity(0.6),
                lineWidth: 1))
            .accessibilityLabel(text)
    }
}

extension View {
    /// Sample card: radius 24, soft border, no crush.
    func aureaReadableCard(plan: Bool = false) -> some View {
        background(Theme.surface,
                   in: RoundedRectangle(
                       cornerRadius: AureaReadable.cardRadius,
                       style: .continuous))
            .overlay(RoundedRectangle(
                         cornerRadius: AureaReadable.cardRadius,
                         style: .continuous)
                .strokeBorder(plan
                    ? AureaReadable.gold.opacity(0.45)
                    : AureaReadable.purple.opacity(0.35),
                    lineWidth: 1))
            .shadow(color: .black.opacity(0.18), radius: 10,
                    y: 4)
    }
}

/// One readable list row: icon chip, label + sub, pill,
/// chevron. Label and sub stay on one line each.
struct AureaReadableRow: View {
    let icon: String
    let title: String
    let sub: String
    var pill: String? = nil
    var pillLive = false
    var identifier: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 13) {
                Image(systemName: icon)
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(AureaReadable.gold)
                    .frame(width: 37, height: 37)
                    .background(AureaReadable.purple
                                    .opacity(0.14),
                                in: RoundedRectangle(
                                    cornerRadius: 12,
                                    style: .continuous))
                    .overlay(RoundedRectangle(
                                 cornerRadius: 12,
                                 style: .continuous)
                        .strokeBorder(AureaReadable.purple
                                          .opacity(0.35),
                                      lineWidth: 1))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Text(sub)
                        .font(.system(size: 12.5))
                        .foregroundStyle(Theme.ink2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let pill {
                    AureaReadablePill(text: pill, live: pillLive)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.ink2)
            }
            .padding(.horizontal, AureaReadable.screenPadding)
            .frame(minHeight: AureaReadable.rowMinHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
        .accessibilityLabel(title)
    }
}

/// Bottom tabs from the sample. Selected tab is gold.
struct AureaReadableTabBar: View {
    let selected: String
    var onChat: () -> Void
    var onPlace: () -> Void
    var onProfile: () -> Void
    var onOther: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            tab("チャット", "message.fill", onChat)
            tab("場所", "mappin.and.ellipse", onPlace)
            tab("プロフィール", "person.fill", onProfile)
            tab("その他", "ellipsis", onOther)
        }
        .padding(.horizontal, 8)
        .padding(.top, 8).padding(.bottom, 6)
        .background(Theme.surface.opacity(0.96))
        .overlay(alignment: .top) {
            Divider().overlay(AureaReadable.purple.opacity(0.3))
        }
    }

    private func tab(_ title: String, _ icon: String,
                     _ action: @escaping () -> Void)
        -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 21, weight: .semibold))
                // Build 93: shrink slightly instead of
                // truncating / overflowing the tab cell.
                Text(title)
                    .font(.system(size: 12, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .allowsTightening(true)
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .foregroundStyle(selected == title
                             ? AureaReadable.gold : Theme.ink2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityIdentifier("tab-\(title)")
    }
}

struct AureaProfileReadableView: View {
    @ObservedObject private var profile =
        AureaAgentProfileStore.shared
    @State private var weeklyFree:
        AureaCreditsPlan.WeeklyFreeState? = nil
    @State private var creditBalance:
        AureaCreditsPlan.BalanceState? = nil

    var openSettings: () -> Void
    var openCredits: () -> Void
    var openConnect: () -> Void
    var openAccount: () -> Void
    var openSkills: () -> Void
    var openPcLink: () -> Void
    var openSharedSpace: () -> Void
    // Build 107: phone desk (preparing) in-app screens.
    var openPhoneDesk: () -> Void = {}
    var onChat: () -> Void
    var onPlace: () -> Void
    var onOther: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading,
                       spacing: AureaReadable.cardGap) {
                    // Build 107: official logo + AUREA Dive.
                    AureaDiveBrandHeader(logoSize: 34)
                    header
                    profileCard
                    planCard
                    creditCard
                    menuCard
                }
                .padding(.horizontal,
                         AureaReadable.screenPadding)
                .padding(.top, 14).padding(.bottom, 12)
            }
            AureaReadableTabBar(selected: "プロフィール",
                                onChat: onChat, onPlace: onPlace,
                                onProfile: {}, onOther: onOther)
        }
        .background(Theme.paper.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .accessibilityIdentifier("profile-readable-sheet")
        .task {
            let client = AureaAccountClient()
            weeklyFree = await client.weeklyFreeState()
            creditBalance = await client.creditBalanceState()
            AureaQuickTalkCache.save(
                weekly: weeklyFree, balance: creditBalance)
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Text("プロフィール")
                .font(.system(size: 24, weight: .heavy))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
            Spacer(minLength: 0)
            AureaReadablePill(text: "準備中")
        }
    }

    private var profileCard: some View {
        Button(action: openSettings) {
            HStack(spacing: 14) {
                Group {
                    if let data = profile.imageData,
                       let ui = UIImage(data: data) {
                        Image(uiImage: ui)
                            .resizable().scaledToFill()
                    } else {
                        Image(AureaBrandMark.faceImageName)
                            .resizable().scaledToFill()
                    }
                }
                .frame(width: 54, height: 54)
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(
                    AureaReadable.gold, lineWidth: 2))
                .shadow(color: AureaReadable.gold
                            .opacity(0.4), radius: 7)
                VStack(alignment: .leading, spacing: 3) {
                    Text(profile.name)
                        .font(.system(size: 20, weight: .heavy))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text("専用メール：サインイン後に表示")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.ink2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Text("エージェント名・画像を変更")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(AureaReadable.gold)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Theme.ink2)
            }
            .padding(.horizontal, AureaReadable.screenPadding)
            .padding(.vertical, 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .aureaReadableCard()
        .accessibilityIdentifier("profile-card")
        .accessibilityLabel("プロフィール")
    }

    private var planCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("プラン")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.ink2)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                Spacer(minLength: 0)
                Text(weeklyFree?.usedPct.map {
                        "\($0)%使用済み"
                    } ?? "無料プラン")
                    .font(.system(size: 19, weight: .heavy))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("無料プラン")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                Text(weeklyFree?.resetDateLabel.map {
                        "1週間の上限は\($0)にリセットされます"
                    } ?? "1週間の上限は毎週月曜00:00 UTCにリセット")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Theme.ink2)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                Spacer(minLength: 0)
                if let used = weeklyFree?.usedPct {
                    Text("\(used)%使用済み")
                        .font(.system(size: 22, weight: .heavy))
                        .foregroundStyle(AureaReadable.gold)
                        .lineLimit(1)
                        .fixedSize(horizontal: true,
                                   vertical: false)
                        .accessibilityIdentifier(
                            "profile-weekly-free")
                }
            }
            .padding(.top, 9)
            if let fraction = weeklyFree?.usedFraction {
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
                .accessibilityIdentifier("profile-weekly-bar")
            } else {
                Text(weeklyFree?.message
                     ?? "無料プランを確認しています…")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.ink2)
                    .lineLimit(2)
                    .padding(.top, 6)
                    .accessibilityIdentifier(
                        "profile-weekly-free")
            }
            if let resetLine = weeklyFree?.resetLine {
                Text(resetLine)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.ink2)
                    .lineLimit(1)
                    .padding(.top, 7)
            }
            Button(action: openCredits) {
                HStack(spacing: 8) {
                    Text("アップグレード")
                        .font(.system(size: 16, weight: .heavy))
                        .lineLimit(1)
                        .fixedSize(horizontal: true,
                                   vertical: false)
                    Text("準備中")
                        .font(.system(size: 11, weight: .heavy))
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
                    colors: [Color(red: 1.0, green: 0xE0 / 255,
                                   blue: 0x8A / 255),
                             Color(red: 1.0, green: 0xB5 / 255,
                                   blue: 0x2E / 255)],
                    startPoint: .leading, endPoint: .trailing),
                    in: RoundedRectangle(cornerRadius: 16,
                                         style: .continuous))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.top, 10)
            .accessibilityIdentifier("profile-upgrade")
            // Build 94: special plan summary (preparing).
            Text(AureaPlanUpgrade.specialLine)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Theme.ink2)
                .lineLimit(2)
                .padding(.top, 8)
                .accessibilityIdentifier(
                    "profile-special-plan")
        }
        .padding(.horizontal, AureaReadable.screenPadding)
        .padding(.vertical, 14)
        .aureaReadableCard(plan: true)
    }

    private var creditSub: String {
        switch creditBalance {
        case .amount(let value):
            return "追加のクレジット　残り"
                + AureaCreditsPlan.format(value)
                + "クレジット・有効期限なし"
        case .signInRequired:
            return "残高はサインイン後に表示"
        case .linkRequired:
            return "残高は紐づけ後に表示"
        case .unavailable, nil:
            return "残高は接続後に表示"
        }
    }

    private var creditCard: some View {
        AureaReadableRow(icon: "creditcard.fill",
                         title: "ウォレット", sub: creditSub,
                         pill: "準備中",
                         identifier: "profile-credits",
                         action: openCredits)
            .padding(.vertical, 2)
            .aureaReadableCard()
    }

    private var menuCard: some View {
        VStack(spacing: 0) {
            AureaReadableRow(icon: "powerplug.fill",
                             title: "コネクター",
                             sub: "AIサービス設定・連携アプリ",
                             pill: "利用可能", pillLive: true,
                             identifier: "profile-connect",
                             action: openConnect)
            divider
            AureaReadableRow(icon: "message.fill",
                             title: "メッセージチャネル",
                             sub: "エージェントメール・LINE",
                             pill: "利用可能", pillLive: true,
                             identifier: "profile-mail",
                             action: openAccount)
            divider
            AureaReadableRow(icon: "phone.fill",
                             title: "電話",
                             sub: "電話デスク・エージェント専用番号",
                             pill: "準備中",
                             identifier: "profile-phone",
                             action: openPhoneDesk)
            divider
            AureaReadableRow(icon: "sparkles",
                             title: "スキル",
                             sub: "できることの一覧",
                             identifier: "profile-skills",
                             action: openSkills)
            divider
            AureaReadableRow(icon: "desktopcomputer",
                             title: "デバイス",
                             sub: "スマホPC連動・画面共有（準備中）",
                             pill: "準備中",
                             identifier: "profile-pc-link",
                             action: openPcLink)
            divider
            AureaReadableRow(icon: "key.fill",
                             title: "セキュアな認証情報ストレージ",
                             sub: "パスワード保管庫（端末内）",
                             identifier: "profile-vault",
                             action: openConnect)
            divider
            AureaReadableRow(icon: "hand.raised.fill",
                             title: "アクセス許可",
                             sub: "操作承認・緊急停止・安全設定",
                             identifier: "profile-permissions",
                             action: openAccount)
            divider
            AureaReadableRow(icon: "bell.fill",
                             title: "通知",
                             sub: "お知らせ・承認待ち",
                             identifier: "profile-notify",
                             action: openAccount)
            divider
            AureaReadableRow(icon: "globe",
                             title: "リアルタイム翻訳",
                             sub: "会話をその場で翻訳",
                             pill: "準備中",
                             identifier: "profile-translate",
                             action: openSkills)
        }
        .padding(.vertical, 4)
        .aureaReadableCard()
    }

    private var divider: some View {
        Divider().overlay(Theme.ink.opacity(0.07))
            .padding(.horizontal, AureaReadable.screenPadding)
    }
}

/// 場所 tab: where AUREA works. Server chat is the live
/// place; PC link and screen share stay 準備中.
struct AureaPlaceReadableView: View {
    var openPcLink: () -> Void
    var openSharedSpace: () -> Void
    var onChat: () -> Void
    var onProfile: () -> Void
    var onOther: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading,
                       spacing: AureaReadable.cardGap) {
                    HStack(spacing: 10) {
                        Text("場所")
                            .font(.system(size: 24,
                                          weight: .heavy))
                            .foregroundStyle(Theme.ink)
                            .lineLimit(1)
                            .fixedSize(horizontal: true,
                                       vertical: false)
                        Spacer(minLength: 0)
                        AureaReadablePill(text: "準備中")
                    }
                    VStack(spacing: 0) {
                        AureaReadableRow(
                            icon: "message.fill",
                            title: "チャット",
                            sub: "サーバーで相談・指示",
                            pill: "利用可能", pillLive: true,
                            identifier: "place-chat",
                            action: onChat)
                        Divider()
                            .overlay(Theme.ink.opacity(0.07))
                            .padding(.horizontal,
                                     AureaReadable.screenPadding)
                        AureaReadableRow(
                            icon: "desktopcomputer",
                            title: "PC連動",
                            sub: "スマホで承認、PCで実行",
                            pill: "準備中",
                            identifier: "place-pc-link",
                            action: openPcLink)
                        Divider()
                            .overlay(Theme.ink.opacity(0.07))
                            .padding(.horizontal,
                                     AureaReadable.screenPadding)
                        AureaReadableRow(
                            icon: "rectangle.on.rectangle",
                            title: "画面共有",
                            sub: "同じ画面を見て相談",
                            pill: "準備中",
                            identifier: "place-shared",
                            action: openSharedSpace)
                    }
                    .padding(.vertical, 4)
                    .aureaReadableCard()
                    Text("PC連動と画面共有は準備中です。"
                         + "使えるようになったらここから"
                         + "開けます。")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.ink2)
                        .lineLimit(3)
                }
                .padding(.horizontal,
                         AureaReadable.screenPadding)
                .padding(.top, 14).padding(.bottom, 12)
            }
            AureaReadableTabBar(selected: "場所",
                                onChat: onChat, onPlace: {},
                                onProfile: onProfile,
                                onOther: onOther)
        }
        .background(Theme.paper.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .accessibilityIdentifier("place-readable-sheet")
    }
}
#endif

/// Widget cache (preparing, 2026-12-24): only real fetched
/// values, shared with the widget via the App Group, with a
/// timestamp. No value = no number on the widget.
enum AureaQuickTalkCache {
    static func save(
        weekly: AureaCreditsPlan.WeeklyFreeState?,
        balance: AureaCreditsPlan.BalanceState?) {
        guard let defaults = UserDefaults(
            suiteName: "group.gg.neighbor.advpilot")
        else { return }
        if let used = weekly?.usedPct,
           case .amount(let value)? = balance,
           value.isFinite, value >= 0 {
            defaults.set(used, forKey: "quickTalkUsedPct")
            defaults.set(weekly?.resetDateLabel ?? "",
                         forKey: "quickTalkResetLabel")
            defaults.set(value, forKey: "quickTalkBalance")
            defaults.set(Date().timeIntervalSince1970,
                         forKey: "quickTalkUpdatedAt")
        }
    }
}
