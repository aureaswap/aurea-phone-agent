// Auto affiliate plan in-app (2026-12-26, 準備中):
// own referral link (real code only; otherwise an
// explicit sample that cannot be shared), a post
// draft whose PR label is forced to the front and
// re-added at share time, the person's own approval
// before the OS share sheet, and real results only.
// Nothing posts automatically and no income is
// guaranteed. Emergency stop blocks sharing.
import Foundation

enum AureaAutoAffiliate {
    static let id = "auto_affiliate"
    static let title = "自動アフィリエイトプラン"
    static let preparing = "準備中"
    static let prPrefix = "PR "
    static let sampleLink =
        "https://aureaswap.com/ai?ref=SAMPLE"
    static let note =
        "紹介リンクと投稿下書きを用意します。"
        + "投稿は自動では行わず、内容を確認して"
        + "本人が承認したときだけ共有シートを開きます。"
    static let noGuarantee =
        "収益は保証されません。成果・報酬は条件により"
        + "変動し、発生しない場合もあります。"
    static let approveLabel =
        "内容を確認しました。本人が投稿します"
    static let shareLabel = "承認して共有シートを開く"
    static let generateLabel = "投稿下書きを作る"
    static let resultsPreparing =
        "実績・報酬：準備中"
        + "（実データが取得できるまで数字は表示しません）"
    static let emergencyLine =
        "緊急停止中です。共有はしません。"

    /// 16言語ラベル（画面は既存画面と同じく日本語表示）。
    static let labels: [String: String] = [
        "en": "Auto affiliate plan",
        "ja": "自動アフィリエイトプラン",
        "zh-cn": "自动联盟计划",
        "zh-tw": "自動聯盟計劃",
        "ko": "자동 제휴 플랜",
        "es": "Plan de afiliación automática",
        "fr": "Plan d'affiliation automatique",
        "de": "Automatischer Affiliate-Plan",
        "pt": "Plano de afiliado automático",
        "ru": "План автоматического партнёрства",
        "ar": "خطة الشراكة التلقائية",
        "hi": "ऑटो एफिलिएट प्लान",
        "id": "Rencana afiliasi otomatis",
        "vi": "Kế hoạch liên kết tự động",
        "th": "แผนพันธมิตรอัตโนมัติ",
        "tr": "Otomatik ortaklık planı",
    ]

    struct LinkState: Equatable {
        var link: String
        var isSample: Bool
        var line: String
    }

    /// Real issued link only; anything else is a
    /// clearly marked sample (never shareable).
    static func linkState(
        realLink: String?, signedIn: Bool
    ) -> LinkState {
        if let realLink,
           realLink.hasPrefix("https://aureaswap.com/"),
           !realLink.contains("SAMPLE") {
            return LinkState(
                link: realLink, isSample: false,
                line: "紹介リンク：" + realLink)
        }
        let reason = signedIn
            ? "実コードがまだ発行されていません"
            : "ログインが必要です"
        return LinkState(
            link: sampleLink, isSample: true,
            line: "紹介リンク：準備中（" + reason + "）。"
                + "サンプル表示：" + sampleLink
                + "（サンプルのため共有できません）")
    }

    private static let banned = [
        "必ず稼げる", "絶対に稼げる", "収入保証",
        "収益保証", "クリックしてください",
        "登録するだけで報酬", "家族も登録して",
        "友達にも登録させて",
    ]

    static func draftReasons(_ text: String) -> [String] {
        var out: [String] = []
        if !text.hasPrefix(prPrefix) {
            out.append("pr_label_not_first")
        }
        for phrase in banned where text.contains(phrase) {
            out.append("banned_phrase")
        }
        if text.trimmingCharacters(
            in: .whitespacesAndNewlines).count
            <= prPrefix.count {
            out.append("empty_draft")
        }
        return out
    }

    /// Force the PR label to the front: any leading
    /// PR/広告/宣伝/プロモーション the person typed or
    /// deleted is normalised, so the shared text can
    /// never lose the label.
    static func normalizeDraft(_ raw: String) -> String {
        var text = raw.trimmingCharacters(
            in: .whitespacesAndNewlines)
        var stripped = true
        while stripped {
            stripped = false
            for label in ["【PR】", "[PR]", "PR", "広告",
                          "宣伝", "プロモーション"] {
                if text.hasPrefix(label) {
                    text = String(text.dropFirst(label.count))
                        .trimmingCharacters(
                            in: .whitespacesAndNewlines)
                    stripped = true
                }
            }
        }
        return prPrefix + text
    }

    /// Draft from a topic the person typed. Returns
    /// nil when the topic carries a banned claim.
    static func makeDraft(
        topic: String, link: LinkState
    ) -> String? {
        let clean = topic
            .components(separatedBy: .newlines)
            .joined(separator: " ")
            .trimmingCharacters(
                in: .whitespacesAndNewlines)
        let head = clean.isEmpty
            ? "AUREA AIを使っています。気になる方はこちらからどうぞ。"
            : String(clean.prefix(140))
        let sampleMark = link.isSample
            ? "（サンプル下書き・実コード発行前）" : ""
        let draft = normalizeDraft(
            head + sampleMark + "\n" + link.link)
        return draftReasons(draft).isEmpty ? draft : nil
    }

    enum ShareGate: Equatable {
        case blockedEmergencyStop
        case blockedSampleLink
        case blockedInvalidDraft
        case blockedNoApproval
        case ready
    }

    static func shareGate(
        emergencyStopped: Bool, approved: Bool,
        link: LinkState, draft: String
    ) -> ShareGate {
        if emergencyStopped { return .blockedEmergencyStop }
        if link.isSample { return .blockedSampleLink }
        if !draftReasons(normalizeDraft(draft)).isEmpty {
            return .blockedInvalidDraft
        }
        if !approved { return .blockedNoApproval }
        return .ready
    }

    static func gateNotice(_ gate: ShareGate) -> String {
        switch gate {
        case .blockedEmergencyStop: return emergencyLine
        case .blockedSampleLink:
            return "サンプルリンクのため共有できません（準備中）。"
                + "実コードが発行されると共有できます。"
        case .blockedInvalidDraft:
            return "下書きを確認してください。"
                + "収益を保証する表現は使えません。"
        case .blockedNoApproval:
            return "本人の承認が必要です。自動投稿はしません。"
        case .ready:
            return "承認済みです。共有シートで投稿先を選んでください。"
        }
    }

    /// Text actually handed to the share sheet: the
    /// PR label is re-added here, so editing it out
    /// of the draft cannot remove it.
    static func shareText(_ draft: String) -> String {
        normalizeDraft(draft)
    }

    /// Real results only; without real data the line
    /// carries no numbers at all.
    static func resultsLines(
        _ state: AureaServiceHub.AffiliateState?
    ) -> [String] {
        guard let state, state.available else {
            return [resultsPreparing]
        }
        return AureaServiceHub.affiliateLines(state)
    }
}
