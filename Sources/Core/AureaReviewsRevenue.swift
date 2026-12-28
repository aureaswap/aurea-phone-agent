import Foundation

/// Reviews / copies / revenue (2026-12-27, 準備中): display
/// rules for agent reviews, unique copy counts and creator
/// revenue. Real data only — 0 stays 0, samples are labelled,
/// no revenue-guarantee wording. There is no production API
/// for this yet (measured 2026-12-27: /api/preparing/status
/// has no reviews/copies/revenue field), so the screen shows
/// the real zero state plus the on-device split calculator
/// using the PROPOSAL rates in AureaAgentCopyRevenue.
/// Payout itself never happens in the app.
enum AureaReviewsRevenue {
    static let title = "レビュー・コピー数・収益"
    static let preparing = "準備中"
    static let note =
        "レビュー・コピー数・収益は実データだけを表示します。"
        + "公開済みエージェントの実績はまだ0件です（準備中）。"
        + "下の試算は提案料率での計算例で、実際の付与ではありません。"

    struct Summary: Equatable {
        var reviews = 0
        var copies = 0
        var revenueCredits = 0
        var creatorCount = 0
    }

    /// Real zero state until a backend returns real rows.
    static let realSummary = Summary()

    /// Small-group suppression: with fewer than 5 creators
    /// the total revenue is hidden so no individual's
    /// revenue can be inferred.
    static let minCreatorsToShowTotal = 5
    static func totalRevenueLine(_ s: Summary) -> String {
        if s.creatorCount < minCreatorsToShowTotal {
            return "みんなの収益合計：作成者が少ない間は表示しません"
        }
        return "みんなの収益合計：\(s.revenueCredits)クレジット"
    }

    /// One review per person per agent, never your own,
    /// reported reviews stay hidden until checked.
    static func canReview(
        agentCreatorId: String, reviewerId: String,
        alreadyReviewed: Bool, stars: Int,
        emergencyStopped: Bool
    ) -> Bool {
        !emergencyStopped && !alreadyReviewed
            && reviewerId != agentCreatorId
            && !reviewerId.isEmpty
            && (1...5).contains(stars)
    }

    /// Copy counts are unique people; your own copy and
    /// bot copies never count, and copies alone pay 0.
    static func countedCopies(
        copierIds: [String], creatorId: String
    ) -> Int {
        Set(copierIds.filter { $0 != creatorId && !$0.isEmpty })
            .count
    }

    static let rules: [(String, String)] = [
        ("レビュー",
         "星1〜5＋コメント。1人1エージェント1件で、自分のものは評価できません"),
        ("コピー数",
         "タップ数ではなく人数です。自分のコピーは数えず、コピーだけでは収益は発生しません"),
        ("収益",
         "返金後の実支払いだけが分配対象です。無料クレジット・ポイントは対象外です"),
        ("みんなの収益合計",
         "作成者が5人未満の間は、個人が推測できないよう合計も表示しません"),
        ("料率",
         "作成者50％／系譜20％／プラットフォーム30％は提案で、未確定です"),
    ]
}
