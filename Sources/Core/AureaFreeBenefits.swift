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
