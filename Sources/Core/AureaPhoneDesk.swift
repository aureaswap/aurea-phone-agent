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
    static let menuLabel = "電話デスク（準備中）"
    static let setupUSD = 4.90
    static let callCredits = 0.5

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
              dialCode: "+81", monthlyUSD: 7.90,
              needsDocuments: true),
        .init(id: "US", flag: "🇺🇸", name: "アメリカ",
              dialCode: "+1", monthlyUSD: 2.90,
              needsDocuments: false),
        .init(id: "CA", flag: "🇨🇦", name: "カナダ",
              dialCode: "+1", monthlyUSD: 2.90,
              needsDocuments: false),
        .init(id: "GB", flag: "🇬🇧", name: "イギリス",
              dialCode: "+44", monthlyUSD: 4.90,
              needsDocuments: false),
        .init(id: "KR", flag: "🇰🇷", name: "韓国",
              dialCode: "+82", monthlyUSD: nil,
              needsDocuments: true),
        .init(id: "DE", flag: "🇩🇪", name: "ドイツ",
              dialCode: "+49", monthlyUSD: 2.90,
              needsDocuments: true),
        .init(id: "FR", flag: "🇫🇷", name: "フランス",
              dialCode: "+33", monthlyUSD: 2.90,
              needsDocuments: true),
        .init(id: "AU", flag: "🇦🇺", name: "オーストラリア",
              dialCode: "+61", monthlyUSD: 4.90,
              needsDocuments: true),
        .init(id: "HK", flag: "🇭🇰", name: "香港",
              dialCode: "+852", monthlyUSD: 19.90,
              needsDocuments: true),
    ]

    static func country(id: String) -> AureaPhoneCountry? {
        countries.first { $0.id == id }
    }

    /// "$7.90" style; USD only, never JPY.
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

    static func callLine() -> String {
        "1通話 \(callCredits)クレジット。"
        + "台本を確認して承認した時だけ発信します。"
    }

    /// My-page numbers are shown only from real replies;
    /// unknown values render as a dash, never invented.
    static func unknownDash(_ value: String?) -> String {
        guard let value, !value.isEmpty else { return "—" }
        return value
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
