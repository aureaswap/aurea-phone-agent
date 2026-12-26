// 本人確認 -> 番号発行 (準備中, 2026-12-26).
// The user verifies their own identity and the
// dedicated number is issued to that user.
// Platform use needs no identity check; this is
// only what telecom law / the carrier requires,
// done on the carrier's screen. Document images
// are not stored by AUREA. Plain identity/number
// data: encrypted at rest, operator admin screen
// only, every view audit-logged, never public.
import Foundation

enum AureaPhoneKycProvision {
    enum Status: String, CaseIterable {
        case none, verifying, issued, active
        var label: String {
            switch self {
            case .none: return "未申込"
            case .verifying: return "確認中"
            case .issued: return "発行済み"
            case .active: return "利用中"
            }
        }
    }
    struct Plan { let country: String; let dial: String
        let type: String; let monthlyUSD: Double
        let docsRequired: Bool }
    static let initialUSD = 9.80
    static let plans: [Plan] = [
        .init(country: "JP", dial: "+81", type: "050", monthlyUSD: 15.80, docsRequired: true),
        .init(country: "US", dial: "+1", type: "local", monthlyUSD: 5.80, docsRequired: false),
        .init(country: "CA", dial: "+1", type: "local", monthlyUSD: 5.80, docsRequired: false),
        .init(country: "GB", dial: "+44", type: "mobile", monthlyUSD: 9.80, docsRequired: true),
        .init(country: "AU", dial: "+61", type: "local", monthlyUSD: 9.80, docsRequired: true),
        .init(country: "MX", dial: "+52", type: "local", monthlyUSD: 25.80, docsRequired: true),
        .init(country: "BR", dial: "+55", type: "mobile", monthlyUSD: 39.80, docsRequired: true),
        .init(country: "HK", dial: "+852", type: "local", monthlyUSD: 39.80, docsRequired: true),
    ]
    static let title = "本人確認して番号を受け取る"
    static let lead = "使うご本人が本人確認をして受け取る形です。"
        + "AUREAの利用自体に本人確認は要りません。確認は回線会社側で行い、"
        + "書類画像をAUREAに保存しません。"
    static let steps = ["国と料金を選ぶ", "この画面で申し込む",
        "回線会社の画面で本人確認をする",
        "確認が済むと番号が発行され、フォーム自動入力にも保存されます"]
    static let consent = "本人確認を回線会社側で行うことに同意します。"
        + "確認情報と番号は暗号化して保存し、運営の管理画面でのみ、"
        + "閲覧記録付きで扱います。公開ページには出しません。"
    private static let key = "aurea-phone-kyc-status-v1"
    static var status: Status {
        get { Status(rawValue: UserDefaults.standard.string(forKey: key) ?? "") ?? .none }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: key) }
    }
    /// Application only: no charge, no number issued.
    static func apply(country: String, consent: Bool) -> Bool {
        guard consent, plans.contains(where: { $0.country == country })
        else { return false }
        status = .verifying
        return true
    }
}
