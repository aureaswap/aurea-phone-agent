import Foundation

/// Plan upgrade screen receptacle (2026-12-24): plan
/// comparison + application flow, ready except payment.
/// Mirror of Android PlanUpgrade.kt.
///
/// Facts and Japanese copy mirror the live web /credits
/// monthly-plan section (aurea-portal/monthly-plans.js):
/// Light $9/10cr, Standard $29/34cr (おすすめ),
/// Pro $79/100cr, plus the build-94 special plan
/// AUREA All-in (setup $99 + $249/month, 300cr and the
/// bundle below; user order 2026-12-24). Credits are
/// added monthly, unused stay in
/// the balance, cancel anytime, overage is pay-as-you-go,
/// paid credits also work for the premium tier.
///
/// The flow ends at an on-device 申込希望 record. It is
/// NOT a contract and NOT a payment: subscriptions are
/// still 準備中 until charging goes live (owner decision).
/// Nothing is sent anywhere from here; the UI layer
/// persists Wish.encoded locally and shows Step.message.
/// Real weekly-free percent / paid balance come from
/// AureaAccount.weeklyFreeState() / creditBalanceState()
/// (credit_weekly_free_state / credit_balance RPCs) and
/// are rendered only when real (AureaCreditsPlan).
enum AureaPlanUpgrade {
    static let title = "プランをアップグレード（準備中）"
    static let lead =
        "毎月の金額を固定したい方向け。"
        + "有料クレジットはプレミアムティアにも使えます。"
    static let commonNote =
        "クレジットは毎月付与され、未使用分は残高に残ります。"
        + "解約はいつでも可能で、残高を超えた分は従量課金です。"
        + "定期課金は準備中で、決済はまだ開始していません。"
    static let recommendedLabel = "おすすめ"
    /// UserDefaults key for the on-device wish record.
    static let wishDefaultsKey = "aurea.planWish.v1"
    static let chooseLabel = "このプランを選ぶ（準備中）"
    static let confirmLabel = "申込希望を記録する（準備中）"
    static let signInMessage =
        "プランを選ぶ前にサインインしてください。"
        + "サインインすると残高と今週の無料枠も見えます。"
    static let specialBadge = "特別プラン"
    static let specialNote =
        "AUREA All-inの各特典は準備中のものを含み、"
        + "提供開始時期は未定です。"
        + "決済はまだ開始していません。"
    /// One-line special-plan summary for the profile card.
    static let specialLine =
        "特別プラン AUREA All-in（準備中）"
        + "初期費用$99・月額$249・毎月300クレジット"
    static let recordedMessage =
        "申込希望をこの端末に記録しました（準備中）。"
        + "契約・決済はまだ行われていません。"
        + "受付が始まったら、ここからそのまま申し込めます。"

    /// One comparison row; price/credits from
    /// AureaCreditsPlan.plans.
    struct Row: Equatable {
        let plan: AureaCreditsPlan.Plan
        let description: String
        let recommended: Bool
        /// Bundle contents beyond the monthly credits
        /// (AUREA All-in only; empty for plain plans).
        var features: [String] = []

        var badge: String? {
            if plan.isSpecial {
                return AureaPlanUpgrade.specialBadge
            }
            return recommended
                ? AureaPlanUpgrade.recommendedLabel : nil
        }
        /// Effective price per credit, e.g. $0.85. The
        /// special plan bundles a server and a phone
        /// number, so a per-credit figure would mislead.
        var effectivePriceText: String {
            if plan.isSpecial {
                return "専用サーバー・電話番号など込み"
            }
            let value = Double(plan.priceUSD)
                / Double(plan.credits)
            return "1クレジットあたり約 $"
                + String(format: "%.2f", value)
        }
        var headline: String {
            plan.name + (badge.map { "（\($0)）" } ?? "")
        }
        var priceText: String { "$\(plan.priceUSD)/月" }
        var setupText: String? {
            plan.isSpecial
                ? "初期費用 $\(plan.setupFeeUSD)"
                    + "（申込時のみ・準備中）"
                : nil
        }
        var creditsText: String {
            "毎月 \(plan.credits) クレジット"
        }
        var cardText: String {
            var lines = [headline, priceText]
            if let setupText { lines.append(setupText) }
            lines += [creditsText, effectivePriceText,
                      description]
            lines += features.map { "・" + $0 }
            if plan.isSpecial {
                lines.append(AureaPlanUpgrade.specialNote)
            }
            return lines.joined(separator: "\n")
        }
    }

    /// AUREA All-in bundle (credits are creditsText).
    /// Every item stays 準備中 until it actually runs;
    /// nothing here is a payment or a start date.
    static let specialFeatures: [String] = [
        "専用PCサーバー（Windows標準）",
        "エージェント専用電話番号・日本050"
            + "（通話月300分まで込み）",
        "リアルタイム翻訳16言語",
        "画面共有",
        "スマホPC連動",
        "連携コネクタ",
        "自動出品・販売デスク",
        "エージェントチーム",
        "優先サポート",
    ]

    // Descriptions are the web /credits ja copy, unchanged.
    static let rows: [Row] = [
        Row(plan: AureaCreditsPlan.plans[0],
            description: "まず試したい方、たまに使う方に。",
            recommended: false),
        Row(plan: AureaCreditsPlan.plans[1],
            description:
                "毎日の利用に。チャット・API・埋め込みまで。",
            recommended: true),
        Row(plan: AureaCreditsPlan.plans[2],
            description:
                "たくさん使う方、APIで製品を作る方に。",
            recommended: false),
        Row(plan: AureaCreditsPlan.plans[3],
            description:
                "専用サーバーと電話番号までまとめた特別プラン。",
            recommended: false,
            features: specialFeatures),
    ]

    static func row(forPlanName name: String) -> Row? {
        rows.first { $0.plan.name == name }
    }

    static var comparisonText: String {
        title + "\n" + lead + "\n"
            + rows.map(\.cardText).joined(separator: "\n")
            + "\n" + commonNote
    }

    /// Confirmation summary shown before recording a wish.
    static func confirmText(_ row: Row) -> String {
        var lines = ["\(row.plan.name)プラン",
         "支払い: \(row.priceText)（準備中・まだ請求されません）"]
        if let setupText = row.setupText {
            lines.append(setupText
                + "（まだ請求されません）")
        }
        lines += ["付与: \(row.creditsText)",
                  row.effectivePriceText]
        lines += row.features.map { "・" + $0 }
        if row.plan.isSpecial {
            lines.append(specialNote)
        }
        lines.append(commonNote)
        return lines.joined(separator: "\n")
    }

    /// On-device application wish. Local record only;
    /// `encoded` is what the UI persists, `decode`
    /// validates against the decided plans.
    struct Wish: Equatable {
        let planName: String
        let recordedAtEpochMs: Int64
        var encoded: String {
            "\(planName)|\(recordedAtEpochMs)"
        }
        var statusText: String {
            "\(planName)プランの申込希望を記録済み（準備中）"
        }
    }

    static func decodeWish(_ text: String?) -> Wish? {
        guard let text else { return nil }
        let parts = text.split(
            separator: "|", omittingEmptySubsequences: false)
        guard parts.count == 2,
              row(forPlanName: String(parts[0])) != nil,
              let at = Int64(parts[1]), at > 0 else {
            return nil
        }
        return Wish(planName: String(parts[0]),
                    recordedAtEpochMs: at)
    }

    enum Step: Equatable {
        case compare(wish: Wish?)
        case signInRequired(Row)
        case confirm(Row)
        case recorded(Wish)

        var message: String {
            switch self {
            case .compare(let wish):
                return wish?.statusText
                    ?? "プランを選んでください（準備中）"
            case .signInRequired:
                return AureaPlanUpgrade.signInMessage
            case .confirm(let row):
                return AureaPlanUpgrade.confirmText(row)
            case .recorded:
                return AureaPlanUpgrade.recordedMessage
            }
        }
    }

    /// Selecting a plan: sign-in first, like web /credits.
    static func select(
        _ row: Row, signedIn: Bool) -> Step {
        signedIn ? .confirm(row) : .signInRequired(row)
    }

    /// Confirming records the wish on-device only.
    /// No contract, no charge, no external send.
    static func confirm(
        _ row: Row, nowEpochMs: Int64) -> Step {
        .recorded(Wish(planName: row.plan.name,
                       recordedAtEpochMs: nowEpochMs))
    }

    /// 準備中 pill for the upgrade entrance. It can only
    /// come off when subscription charging is actually
    /// live; display of real percent/balance is separate
    /// (AureaCreditsPlan) and needs no pill once the RPC
    /// answers for a registered account.
    static func upgradePill(paymentLive: Bool) -> String? {
        paymentLive ? nil : "準備中"
    }
}
