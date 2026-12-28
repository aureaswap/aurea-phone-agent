// AUREA Dive build 107: phone desk in-app screens
// (preparing) -- login / country / verify-intro /
// my-page, with the official AUREA logo (Vert, the
// green dragon) and AUREA Dive / DIVE branding in the
// header and at the center of the login screen. The
// logo is the existing official VertFace asset, never
// redrawn. No dial, charge or document retention
// happens here; real call E2E is still pending.
#if !LAB_PAD
import SwiftUI

/// Official logo + AUREA Dive wordmark + DIVE badge.
struct AureaDiveBrandHeader: View {
    var logoSize: CGFloat = 40
    var body: some View {
        HStack(spacing: 10) {
            Image(AureaBrandMark.faceImageName)
                .resizable().scaledToFill()
                .frame(width: logoSize, height: logoSize)
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(
                    AureaReadable.gold, lineWidth: 2))
                .accessibilityLabel("AUREA ロゴ")
            Text(AureaPhoneDesk.brandName)
                .font(.system(size: 20, weight: .heavy))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
            Text(AureaPhoneDesk.brandBadge)
                .font(.system(size: 11, weight: .heavy))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .padding(.horizontal, 8).padding(.vertical, 3)
                .foregroundStyle(Color.black)
                .background(AureaReadable.gold, in: Capsule())
            Spacer(minLength: 0)
            AureaReadablePill(
                text: AureaPhoneDesk.preparingPill)
        }
        .accessibilityIdentifier("aurea-dive-brand-header")
    }
}

struct AureaPhoneDeskView: View {
    var close: () -> Void
    var openAccount: () -> Void
    var openConnect: () -> Void
    var openProfile: () -> Void

    @State private var screen: AureaPhoneDesk.Screen =
        .login
    @State private var country: AureaPhoneCountry? = nil
    @State private var weeklyFree:
        AureaCreditsPlan.WeeklyFreeState? = nil
    // 電話の形の選択は端末内保存のみ (準備中)。
    @AppStorage(AureaPhoneDesk.callModeDefaultsKey)
    private var callModeId: String = "dedicated"
    @State private var callModeNotice: String? = nil

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        VStack(spacing: 0) {
            AureaDiveBrandHeader()
                .padding(.horizontal,
                         AureaReadable.screenPadding)
                .padding(.top, 14).padding(.bottom, 8)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    switch screen {
                    case .login: loginScreen
                    case .country: countryScreen
                    case .verify: verifyScreen
                    case .myPage: myPageScreen
                    }
                }
                .padding(.horizontal,
                         AureaReadable.screenPadding)
                .padding(.bottom, 16)
            }
            bottomTabs
        }
        .background(Theme.paper.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .accessibilityIdentifier("phone-desk-sheet")
        .task {
            weeklyFree = await AureaAccountClient()
                .weeklyFreeState()
        }
    }

    // MARK: - Screen 2: login (logo center)

    private var loginScreen: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 24)
            Image(AureaBrandMark.faceImageName)
                .resizable().scaledToFill()
                .frame(width: 132, height: 132)
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(
                    AureaReadable.gold, lineWidth: 3))
                .shadow(color: AureaReadable.gold
                            .opacity(0.45), radius: 16)
                .accessibilityLabel("AUREA ロゴ")
                .accessibilityIdentifier("phone-desk-logo")
            Text(AureaPhoneDesk.brandName)
                .font(.system(size: 34, weight: .heavy))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
            Text(AureaPhoneDesk.brandBadge)
                .font(.system(size: 13, weight: .heavy))
                .padding(.horizontal, 12).padding(.vertical, 4)
                .foregroundStyle(Color.black)
                .background(AureaReadable.gold, in: Capsule())
            Text(AureaPhoneDesk.loginLead)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.ink2)
                .multilineTextAlignment(.center)
            bigButton("Appleで続ける", dark: true) {
                openAccount()
            }
            bigButton("Googleで続ける", dark: false) {
                openAccount()
            }
            Button("電話デスクを見る（準備中）") {
                screen = .country
            }
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 48)
            .foregroundStyle(Theme.ink)
            .accessibilityIdentifier("phone-desk-preview")
            Text("サインインは既存のアカウント画面で行います。"
                 + "電話番号の取得・発信は準備中です。")
                .font(.caption)
                .foregroundStyle(Theme.ink2)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private func bigButton(_ label: String, dark: Bool,
                           action: @escaping () -> Void)
        -> some View {
        Button(label, action: action)
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 54)
            .foregroundStyle(dark ? Color.white
                                  : Color.black)
            .background(dark ? Color.black
                             : AureaReadable.gold,
                        in: Capsule())
            .accessibilityLabel(label)
    }

    // MARK: - Screen 1: country picker

    private var countryScreen: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(AureaPhoneDesk.countryTitle)
                .font(.system(size: 30, weight: .heavy))
                .foregroundStyle(Theme.ink)
            Text(AureaPhoneDesk.countryLead)
                .foregroundStyle(Theme.ink2)
            Button("電話の形を選ぶ（自分の番号・転送・専用番号）") {
                screen = .myPage
            }
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 50)
            .foregroundStyle(Theme.ink)
            .aureaReadableCard()
            .accessibilityIdentifier("phone-desk-call-modes-entry")
            ForEach(AureaPhoneDesk.countries) { c in
                Button {
                    guard !c.preparing else { return }
                    country = c
                    screen = AureaPhoneDesk.next(
                        after: .country, country: c)
                } label: {
                    HStack(spacing: 14) {
                        Text(c.flag)
                            .font(.system(size: 30))
                        VStack(alignment: .leading,
                               spacing: 2) {
                            Text(c.name).font(.headline)
                                .foregroundStyle(Theme.ink)
                            Text(c.dialCode)
                                .foregroundStyle(Theme.ink2)
                        }
                        Spacer(minLength: 0)
                        if c.preparing {
                            AureaReadablePill(
                                text: AureaPhoneDesk
                                    .preparingPill)
                        } else {
                            Text(AureaPhoneDesk
                                    .monthlyLine(c))
                                .font(.subheadline
                                    .weight(.bold))
                                .foregroundStyle(Theme.ink)
                                .multilineTextAlignment(
                                    .trailing)
                        }
                    }
                    .padding(18)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(c.preparing)
                .aureaReadableCard()
                .accessibilityIdentifier(
                    "phone-desk-country-\(c.id)")
            }
            Text(AureaPhoneDesk.countryNote)
                .font(.caption).foregroundStyle(Theme.ink2)
        }
    }

    // MARK: - Screen 3: verify intro

    private var verifyScreen: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(AureaPhoneDesk.verifyTitle)
                .font(.system(size: 30, weight: .heavy))
                .foregroundStyle(Theme.ink)
            if let country {
                Text("\(country.flag) \(country.name) "
                     + "\(country.dialCode)・"
                     + AureaPhoneDesk.monthlyLine(country))
                    .font(.headline)
                    .foregroundStyle(Theme.ink2)
                verifyRow("person.text.rectangle",
                          "本人確認書類",
                          country.needsDocuments
                            ? AureaPhoneDesk.documentNote
                            : AureaPhoneDesk
                                .documentFreeNote)
            }
            verifyRow("clock", "5分ほど",
                      "申し込みにかかる目安です。")
            verifyRow("creditcard", "クレジットカード",
                      "月額と初期費用は決済会社の安全な"
                      + "ページで支払います。")
            verifyRow("phone.arrow.up.right", "AI発信",
                      AureaPhoneDesk.callLine())
            Button("同意して始める") {
                screen = .myPage
            }
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 54)
            .foregroundStyle(Color.black)
            .background(AureaReadable.gold, in: Capsule())
            .accessibilityIdentifier("phone-desk-agree")
            Button("国を選び直す") { screen = .country }
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(Theme.ink2)
            Text(AureaPhoneDesk.verifyNote)
                .font(.caption).foregroundStyle(Theme.ink2)
        }
    }

    private func verifyRow(_ icon: String, _ title: String,
                           _ sub: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(AureaReadable.gold)
                .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).fontWeight(.bold)
                    .foregroundStyle(Theme.ink)
                Text(sub).font(.subheadline)
                    .foregroundStyle(Theme.ink2)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .aureaReadableCard()
    }

    // MARK: - Screen 4: my page

    private var myPageScreen: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("マイページ")
                .font(.system(size: 28, weight: .heavy))
                .foregroundStyle(Theme.ink)
            planCard
            callCard
            callModesSection
            VStack(spacing: 0) {
                AureaReadableRow(
                    icon: "link", title: "つながり",
                    sub: "連携サービス"
                        + "\(AureaConnectCatalog.items.count)件",
                    identifier: "phone-desk-connect",
                    action: openConnect)
                AureaReadableRow(
                    icon: "key.fill", title: "保管庫",
                    sub: "パスワード保管庫（端末内）",
                    identifier: "phone-desk-vault",
                    action: openConnect)
                AureaReadableRow(
                    icon: "creditcard.fill", title: "支払い",
                    sub: "プラン・クレジット",
                    pill: AureaPhoneDesk.preparingPill,
                    identifier: "phone-desk-pay",
                    action: openAccount)
                AureaReadableRow(
                    icon: "person.fill", title: "自分",
                    sub: "プロフィール・設定",
                    identifier: "phone-desk-profile",
                    action: openProfile)
            }
            .padding(.vertical, 4)
            .aureaReadableCard()
        }
    }

    private var planCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("無料プラン").font(.headline)
                    .foregroundStyle(Theme.ink)
                Spacer(minLength: 0)
                Text(weeklyFree?.usedPct.map {
                        "\($0)%使用済み"
                    } ?? "—")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundStyle(AureaReadable.gold)
                    .accessibilityIdentifier(
                        "phone-desk-plan-pct")
            }
            if let fraction = weeklyFree?.usedFraction {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Theme.ink.opacity(0.12))
                        Capsule()
                            .fill(AureaReadable.gold)
                            .frame(width: geo.size.width
                                * min(max(fraction, 0), 1))
                    }
                }
                .frame(height: 10)
            }
            Text(weeklyFree?.resetLine
                 ?? weeklyFree?.message
                 ?? "無料プランを確認しています…")
                .font(.caption).foregroundStyle(Theme.ink2)
        }
        .padding(18)
        .aureaReadableCard(plan: true)
    }

    private var callCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("通話時間").font(.headline)
                    .foregroundStyle(Theme.ink)
                Spacer(minLength: 0)
                // No real balance yet: dash, never invented.
                Text("残り — 分")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundStyle(Theme.ink)
                    .accessibilityIdentifier(
                        "phone-desk-call-minutes")
            }
            if let country {
                Text("選択中: \(country.flag) "
                     + "\(country.name)・"
                     + AureaPhoneDesk.monthlyLine(country))
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
            }
            Button("電話番号を取得する（準備中）") {
                screen = .country
            }
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 50)
            .foregroundStyle(Color.black)
            .background(AureaReadable.gold, in: Capsule())
            .accessibilityIdentifier("phone-desk-get-number")
        }
        .padding(18)
        .aureaReadableCard()
    }

    // MARK: - 電話の形4つ (選択入口と説明、準備中)

    private var callModesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(AureaPhoneDesk.callModeHeading)
                .font(.system(size: 22, weight: .heavy))
                .foregroundStyle(Theme.ink)
            Text(AureaPhoneDesk.callModeLead)
                .font(.subheadline)
                .foregroundStyle(Theme.ink2)
            if let callModeNotice {
                Text(callModeNotice)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AureaReadable.gold)
                    .accessibilityIdentifier(
                        "phone-desk-call-mode-notice")
            }
            ForEach(AureaPhoneDesk.callModes) { mode in
                let active = mode.id
                    == AureaPhoneDesk.callMode(id: callModeId).id
                Button {
                    callModeId = mode.id
                    callModeNotice = AureaPhoneDesk
                        .callModeSelectedText(mode)
                } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 12) {
                            Image(systemName: mode.icon)
                                .font(.system(
                                    size: 20, weight: .semibold))
                                .foregroundStyle(
                                    AureaReadable.gold)
                                .frame(width: 36, height: 36)
                            VStack(alignment: .leading,
                                   spacing: 2) {
                                Text(mode.title)
                                    .font(.headline)
                                    .foregroundStyle(Theme.ink)
                                    .multilineTextAlignment(
                                        .leading)
                                Text(mode.sub)
                                    .font(.caption)
                                    .foregroundStyle(Theme.ink2)
                            }
                            Spacer(minLength: 0)
                            AureaReadablePill(
                                text: active
                                    ? "選択中"
                                    : AureaPhoneDesk
                                        .preparingPill)
                        }
                        Text(mode.body)
                            .font(.subheadline)
                            .foregroundStyle(Theme.ink2)
                            .multilineTextAlignment(.leading)
                        Text(mode.guide)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(AureaReadable.gold)
                            .multilineTextAlignment(.leading)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity,
                           alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .aureaReadableCard()
                .overlay(
                    RoundedRectangle(
                        cornerRadius: AureaReadable.cardRadius,
                        style: .continuous)
                        .strokeBorder(
                            active ? AureaReadable.gold
                                   : Color.clear,
                            lineWidth: 2))
                .accessibilityIdentifier(
                    "phone-desk-call-mode-\(mode.id)")
                .accessibilityLabel(
                    mode.title + " " + mode.sub
                    + (active ? " 選択中" : ""))
            }
            Text(AureaPhoneDesk.callModeNote)
                .font(.caption).foregroundStyle(Theme.ink2)
        }
    }

    // MARK: - Bottom tabs (AI / チャット / 電話 / 自分)

    private var bottomTabs: some View {
        HStack(spacing: 0) {
            tab("AI", "sparkles", selected: false) { close() }
            tab("チャット", "message.fill",
                selected: false) { close() }
            tab("電話", "phone.fill", selected: true) {
                screen = .myPage
            }
            tab("自分", "person.fill",
                selected: false) { openProfile() }
        }
        .padding(.horizontal, 8)
        .padding(.top, 8).padding(.bottom, 6)
        .background(Theme.surface.opacity(0.96))
        .overlay(alignment: .top) {
            Divider()
                .overlay(AureaReadable.purple.opacity(0.3))
        }
    }

    private func tab(_ title: String, _ icon: String,
                     selected: Bool,
                     action: @escaping () -> Void)
        -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 21,
                                  weight: .semibold))
                Text(title)
                    .font(.system(size: 12, weight: .bold))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .foregroundStyle(selected
                             ? AureaReadable.gold
                             : Theme.ink2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityIdentifier("phone-desk-tab-\(title)")
    }
}
#endif
