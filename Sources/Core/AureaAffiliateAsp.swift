import Foundation

/// Auto-affiliate ASP guard (preparing, 2026-12-26).
/// Official rules checked: A8.net / Moshimo / afb /
/// NAINS (ex-ValueCommerce) allow self application
/// only for programs marked self-apply OK, through
/// the ASP's official self-back entry, for genuine
/// own use. Family / proxy / reward-purpose /
/// incentive-for-apply applications are excluded.
/// This never registers, clicks, or applies.
enum AureaAffiliateAsp {

    static let aspNames: [String: String] = [
        "a8": "A8.net",
        "moshimo": "もしもアフィリエイト",
        "afb": "afb",
        "nains": "NAINS AFFILIATE（旧バリューコマース）",
    ]

    struct Campaign {
        var asp: String
        var applicantIsSelf: Bool
        var selfApplyOk: Bool
        var officialEntry: Bool
        var genuineUse: Bool
        var rewardPurposeOnly = false
        var incentiveOffered = false
        var repeatApplication = false
        var resale = false
    }

    /// Exclusion reasons; empty means allowed lane.
    static func exclusionReasons(_ c: Campaign) -> [String] {
        var out: [String] = []
        if aspNames[c.asp] == nil { out.append("unknown_asp") }
        if !c.applicantIsSelf { out.append("proxy_or_family") }
        if !c.selfApplyOk { out.append("self_apply_not_allowed") }
        if !c.officialEntry { out.append("not_official_entry") }
        if !c.genuineUse { out.append("no_genuine_use") }
        if c.rewardPurposeOnly { out.append("reward_purpose_only") }
        if c.incentiveOffered { out.append("incentive_for_apply") }
        if c.repeatApplication { out.append("repeat_application") }
        if c.resale { out.append("resale") }
        return out
    }

    static func allowed(_ c: Campaign) -> Bool {
        exclusionReasons(c).isEmpty
    }

    private static let banned = [
        "必ず稼げる", "絶対に稼げる", "収入保証",
        "クリックしてください", "登録するだけで報酬",
        "家族も登録して", "友達にも登録させて",
    ]

    /// Draft must start with a PR label, no guarantees.
    static func draftReasons(_ text: String) -> [String] {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        var out: [String] = []
        let labelled = ["PR", "広告", "宣伝", "プロモーション"]
            .contains { t.hasPrefix($0) }
        if !labelled { out.append("pr_label_not_first") }
        for p in banned where t.contains(p) {
            out.append("banned_phrase")
        }
        return out
    }

    static let note =
        "本人申込OKの案件だけ、ASP公式の入口から、"
        + "自分で使うものだけ。家族・代理・報酬目的の"
        + "登録はしません（準備中）。"
}
