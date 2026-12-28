import Foundation

/// Free benefits directory (2026-12-26, 準備中, PR): referral offers
/// confirmed in official terms on 2026-12-26 only. No external link
/// is set, so every offer stays in preparation with no sign-up
/// button. Uber personal referral codes are never listed: official
/// rules prohibit public posting. Full list: /free-benefits.
enum AureaFreeBenefits {
    struct Offer {
        let id: String
        let name: String
        let publicListing: String  // conditional | info_only | prohibited
        var link: String? = nil    // nil = 準備中・リンク未設定
        var preparing: Bool { link == nil }
    }
    static let checkedOn = "2026-12-26"
    static let prLabel = "PR"
    static let offers: [Offer] = [
        Offer(id: "aurea_affiliate", name: "AUREA Affiliate",
              publicListing: "conditional"),
        Offer(id: "mercari_invite", name: "Mercari invite",
              publicListing: "conditional"),
        Offer(id: "paypay_referral", name: "PayPay referral",
              publicListing: "info_only"),
        Offer(id: "uber_eats_restaurant", name: "Uber Eats restaurant referral",
              publicListing: "info_only"),
        Offer(id: "asp_selfback", name: "A8.net / Moshimo / afb self-back",
              publicListing: "info_only"),
        Offer(id: "wise_referral", name: "Wise referral",
              publicListing: "info_only"),
        Offer(id: "revolut_referral", name: "Revolut referral",
              publicListing: "info_only"),
        Offer(id: "uber_personal", name: "Uber personal referral",
              publicListing: "prohibited"),
    ]
    static func listable(_ o: Offer) -> Bool {
        o.publicListing != "prohibited"
    }
    static func signUpShown(_ o: Offer) -> Bool {
        listable(o) && o.link != nil
    }

    // MARK: - Sheet display (2026-12-27)
    // Measured live 2026-12-27: https://aureaswap.com/
    // free-benefits returns 200, every offer still
    // リンク未設定・準備中 (only official help links).
    // So the sheet lists offers honestly with no
    // sign-up button and no invented benefit amount;
    // a sign-up action appears only when a real link
    // is set in `offers` above.
    static let title = "無料特典"
    static let preparing = "準備中"
    static let pageURL = "https://aureaswap.com/free-benefits"
    static let note =
        "紹介リンク経由の登録で特典がもらえる案件を、"
        + "公式規約で確認できた範囲だけまとめています"
        + "（PR・広告を含みます）。紹介リンクはまだ"
        + "設定されていないため、登録ボタンは出ません。"
        + "特典の内容と条件は各公式ページで確認して"
        + "ください。"
    static let checkedLine =
        "公式規約の確認日: " + checkedOn

    /// Offers shown in the sheet: prohibited ones
    /// (public posting banned by official rules)
    /// never appear.
    static var displayOffers: [Offer] {
        offers.filter(listable)
    }

    static func statusText(_ o: Offer) -> String {
        if signUpShown(o) { return "利用可能" }
        return preparing + "・リンク未設定"
    }

    static func listingText(_ o: Offer) -> String {
        switch o.publicListing {
        case "conditional":
            return "条件付きで掲載可（公式規約で確認済み）"
        case "info_only":
            return "情報のみ掲載（紹介リンクは出しません）"
        default:
            return "掲載しません"
        }
    }

    /// Real counts only, from the list above.
    static var summaryLine: String {
        let shown = displayOffers.count
        let ready = displayOffers.filter(signUpShown).count
        return "掲載 \(shown)件・登録リンク設定済み "
            + "\(ready)件・残りは準備中です。"
    }
    static let labels: [String: String] = [
        "en": "Free Benefits Directory (PR, in preparation)",
        "ja": "無料特典サイト一覧（PR・準備中）",
        "ko": "무료 특전 사이트 목록 (PR·준비 중)",
        "zh-cn": "免费特典网站一览（PR・准备中）",
        "zh-tw": "免費特典網站一覽（PR・準備中）",
        "es": "Directorio de beneficios gratuitos (PR, en preparación)",
        "pt": "Diretório de benefícios gratuitos (PR, em preparação)",
        "fr": "Annuaire des avantages gratuits (PR, en préparation)",
        "de": "Verzeichnis kostenloser Vorteile (PR, in Vorbereitung)",
        "ru": "Каталог бесплатных бонусов (PR, в подготовке)",
        "ar": "دليل المزايا المجانية (PR، قيد التحضير)",
        "hi": "मुफ़्त लाभ निर्देशिका (PR, तैयारी में)",
        "id": "Direktori Manfaat Gratis (PR, dalam persiapan)",
        "th": "สารบบสิทธิประโยชน์ฟรี (PR, กำลังเตรียมการ)",
        "vi": "Danh mục ưu đãi miễn phí (PR, đang chuẩn bị)",
        "tr": "Ücretsiz Avantaj Dizini (PR, hazırlanıyor)",
    ]
}
