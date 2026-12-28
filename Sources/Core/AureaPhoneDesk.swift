// AUREA Dive build 107: phone desk in-app screens
// (preparing). Country catalog, USD prices and copy for
// the login / country / verify-intro / my-page screens.
// No dial, charge or document retention happens from
// these screens; real call E2E and line contracts are
// still pending, so every surface keeps 準備中.
import Foundation

struct AureaPhoneCountry: Identifiable, Equatable {
    let id: String          // ISO code
    let flag: String
    let name: String
    let dialCode: String
    let monthlyUSD: Double? // nil = preparing
    let needsDocuments: Bool
    var preparing: Bool { monthlyUSD == nil }
}

enum AureaPhoneDesk {
    static let brandName = "AUREA Dive"
    static let brandBadge = "DIVE"
    static let preparingPill = "準備中"
    static let menuLabel = "電話（準備中）"
    static let setupUSD = 9.80
    static let callCreditsPerMin = 0.25
    static let inboundCreditsPerMin = 0.20
    static let smsSendCreditsPerSegment = 0.05
    static let smsReceiveCreditsPerSegment = 0.04

    static let loginLead =
        "予定合わせも電話も支払いも、話しかけるだけで"
        + "代わりに動きます"
    static let countryTitle = "どの国の電話番号を取得しますか？"
    static let countryLead =
        "選んだ国で、料金と、申し込みに必要なものが"
        + "変わります。"
    static let countryNote =
        "本人確認・住所書類が必要な国があります。"
        + "申込受付のみで、回線契約・実番号発行までは"
        + "課金しません。"
    static let verifyTitle = "申し込みの前に確認してください"
    static let verifyNote =
        "実通話の確認が終わるまで準備中表示です。"
        + "番号が発行できない場合は請求しません。"
    static let documentNote =
        "この国では確認があります。"
        + "写真・記載データは保持しません。"
    static let documentFreeNote = "この国では原則不要です。"

    static let countries: [AureaPhoneCountry] = [
        .init(id: "JP", flag: "🇯🇵", name: "日本",
              dialCode: "+81", monthlyUSD: 15.80,
              needsDocuments: true),
        .init(id: "US", flag: "🇺🇸", name: "アメリカ",
              dialCode: "+1", monthlyUSD: 5.80,
              needsDocuments: false),
        .init(id: "CA", flag: "🇨🇦", name: "カナダ",
              dialCode: "+1", monthlyUSD: 5.80,
              needsDocuments: false),
        .init(id: "GB", flag: "🇬🇧", name: "イギリス",
              dialCode: "+44", monthlyUSD: 9.80,
              needsDocuments: false),
        .init(id: "KR", flag: "🇰🇷", name: "韓国",
              dialCode: "+82", monthlyUSD: nil,
              needsDocuments: true),
        // Germany / France: not offered (resale
        // prohibited), so no price is shown.
        .init(id: "DE", flag: "🇩🇪", name: "ドイツ",
              dialCode: "+49", monthlyUSD: nil,
              needsDocuments: true),
        .init(id: "FR", flag: "🇫🇷", name: "フランス",
              dialCode: "+33", monthlyUSD: nil,
              needsDocuments: true),
        .init(id: "AU", flag: "🇦🇺", name: "オーストラリア",
              dialCode: "+61", monthlyUSD: 9.80,
              needsDocuments: true),
        .init(id: "MX", flag: "🇲🇽", name: "メキシコ",
              dialCode: "+52", monthlyUSD: 25.80,
              needsDocuments: true),
        .init(id: "BR", flag: "🇧🇷", name: "ブラジル",
              dialCode: "+55", monthlyUSD: 39.80,
              needsDocuments: true),
        .init(id: "HK", flag: "🇭🇰", name: "香港",
              dialCode: "+852", monthlyUSD: 39.80,
              needsDocuments: true),
    ]

    static func country(id: String) -> AureaPhoneCountry? {
        countries.first { $0.id == id }
    }

    /// "$15.80" style; USD only, never JPY.
    static func usd(_ value: Double) -> String {
        String(format: "$%.2f", value)
    }

    static func monthlyLine(_ country: AureaPhoneCountry)
        -> String {
        guard let monthly = country.monthlyUSD else {
            return preparingPill
        }
        return "月額 \(usd(monthly))・初期 \(usd(setupUSD))"
    }

    /// Metered rates (decided values, display only;
    /// real dialing/charging still preparing).
    static func rateLine() -> String {
        func credits(_ value: Double) -> String {
            String(format: "%.2f", value)
        }
        return "AI発信 \(credits(callCreditsPerMin))"
            + "クレジット/分・着信 "
            + "\(credits(inboundCreditsPerMin))"
            + "クレジット/分・SMS送信 "
            + "\(credits(smsSendCreditsPerSegment))"
            + "クレジット/通・SMS受信 "
            + "\(credits(smsReceiveCreditsPerSegment))"
            + "クレジット/通・従量制（通話は1分単位・切り上げ）。"
    }

    static func callLine() -> String {
        rateLine()
        + "台本を確認して承認した時だけ発信します。"
    }

    /// My-page numbers are shown only from real replies;
    /// unknown values render as a dash, never invented.
    static func unknownDash(_ value: String?) -> String {
        guard let value, !value.isEmpty else { return "—" }
        return value
    }

    // MARK: - 電話の形 (call modes, 準備中)
    // 勝手に自分の番号を名乗ってサーバーからかける
    // ことはできない (なりすまし防止)。できる形は
    // この4つだけ。選択は端末内保存のみで、実発信・
    // 契約・課金はここから起きない。
    static let callModeDefaultsKey = "phoneDeskCallMode"
    static let callModeHeading = "電話の形を選ぶ"
    static let callModeLead =
        "自分の番号でできる形と、専用番号の形があります。"
        + "勝手に自分の番号を名乗ってサーバーから"
        + "かけることはできません（なりすまし防止）。"
    static let callModeNote =
        "選んだ形はこの端末に保存されます。"
        + "実発信・契約は準備中で、ここで選んでも"
        + "電話はかからず、課金もされません。"

    struct CallMode: Identifiable, Equatable {
        let id: String
        let icon: String
        let title: String
        let sub: String
        let body: String
        let guide: String
    }

    static let callModes: [CallMode] = [
        .init(
            id: "own_device", icon: "iphone",
            title: "スマホ本体からかける",
            sub: "自分の番号が表示されます",
            body: "本人がタップして発信します。AIは台本と"
                + "文字表示で補助します。通話の音をAIが"
                + "直接受け取って代わりに話す形は、"
                + "端末の制限で未対応です。",
            guide: "相手と台本を確認 → 発信は本人がタップ"
                + " → 通話中は文字で補助"),
        .init(
            id: "forwarding", icon: "arrow.turn.up.right",
            title: "転送で受ける",
            sub: "自分の番号にかかってきた電話",
            body: "普段の番号から専用番号へ転送すると、"
                + "AIが代わりに出ます。転送設定は本人が"
                + "通信会社側で行います。",
            guide: "通信会社で転送を設定 → 会議中などに"
                + "AIが代わりに出る → 文字で確認"),
        .init(
            id: "verified_caller_id",
            icon: "person.text.rectangle",
            title: "事業者の回線で自分の番号を表示",
            sub: "持ち主確認と契約が前提",
            body: "番号の持ち主確認と事業者契約が前提です。"
                + "携帯番号の表示は事業者によって"
                + "できない場合があります。かけ直しで"
                + "つながる確保も必要です。",
            guide: "持ち主確認 → 事業者契約 → 表示できるか"
                + "確認してから使う"),
        .init(
            id: "dedicated", icon: "phone.fill",
            title: "専用番号でかける",
            sub: "AI専用番号が表示されます",
            body: "既存の形です。冒頭でAIであることを"
                + "伝えます。台本を確認して承認した時だけ"
                + "発信します。AI発信 \(callCreditsPerMin)クレジット/分・従量制。",
            guide: "国を選ぶ → 台本を確認して承認"
                + " → AIが発信"),
    ]

    static func callMode(id: String?) -> CallMode {
        callModes.first { $0.id == id } ?? callModes[3]
    }

    static func callModeSelectedText(_ mode: CallMode)
        -> String {
        "「\(mode.title)」を選びました。"
            + "実発信・契約は準備中です。"
    }

    enum Screen: String, CaseIterable {
        case login, country, verify, myPage
    }

    /// Forward flow of the four screens; verify needs a
    /// chosen (non-preparing) country first.
    static func next(after screen: Screen,
                     country: AureaPhoneCountry?) -> Screen {
        switch screen {
        case .login: return .country
        case .country:
            guard let country, !country.preparing else {
                return .country
            }
            return .verify
        case .verify: return .myPage
        case .myPage: return .myPage
        }
    }
}
