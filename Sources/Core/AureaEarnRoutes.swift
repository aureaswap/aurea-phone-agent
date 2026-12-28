import Foundation

/// User earn routes (2026-12-26): every way it adds up for a user
/// in one list. No amount is promised; results are real data only.
/// Preparing routes stay 準備中, approval routes need the user's
/// own confirmation before posting, applying or sending.
enum AureaEarnRoutes {
    enum Status: String {
        case preparing = "準備中"
        case available = "利用可能"
        case preparingApproval = "準備中・本人承認が必要"
    }

    struct Route: Equatable {
        let id: String
        let label: String
        let status: Status
        /// 0 manual, 1 semi-automatic, 2 mostly automatic.
        let automation: Int
        let needsApproval: Bool
    }

    static let routes: [Route] = [
        Route(id: "talk_cashback",
              label: "話すだけで貯まる学習キャッシュバック",
              status: .preparing, automation: 2,
              needsApproval: false),
        Route(id: "agent_copy_revenue",
              label: "エージェント作成・コピー収益分配",
              status: .preparing, automation: 2,
              needsApproval: false),
        Route(id: "affiliate_agents",
              label: "アフィリエイト専用エージェント",
              status: .preparingApproval, automation: 1,
              needsApproval: true),
        Route(id: "free_benefits",
              label: "無料特典サイト一覧",
              status: .preparing, automation: 0,
              needsApproval: false),
        Route(id: "workmarket",
              label: "WorkMarketで仕事を受ける",
              status: .preparingApproval, automation: 1,
              needsApproval: true),
        Route(id: "market_works",
              label: "Market / Worksに出品する",
              status: .available, automation: 1,
              needsApproval: false),
        Route(id: "points_tasks",
              label: "ポイント・タスク・チェックイン",
              status: .available, automation: 1,
              needsApproval: false),
        Route(id: "referral",
              label: "紹介（アフィリエイト）",
              status: .available, automation: 2,
              needsApproval: false),
        Route(id: "poikatsu_learning",
              label: "ポイ活型の自律学習",
              status: .preparing, automation: 1,
              needsApproval: false),
        Route(id: "community_tech",
              label: "コミュニティ投稿技術",
              status: .preparing, automation: 1,
              needsApproval: false),
    ]

    static let note =
        "受け取り額は利用・売上・審査などの実績で決まります。"
        + "保証はありません。本人承認が必要な導線は、"
        + "投稿・申込・送信の前に必ず本人が確認します。"

    static func route(_ id: String) -> Route? {
        routes.first { $0.id == id }
    }

    // MARK: - Sheet display (2026-12-27)
    // This screen is a directory: it reports each
    // route's real status and, where the route has
    // its own menu sheet, can hand over to it. It
    // never executes a route itself; approval routes
    // still need the user's confirmation in their
    // own sheet, preparing routes stay 準備中.
    static let title = "自動で貯まる導線一覧"

    static var availableCount: Int {
        routes.filter { $0.status == .available }.count
    }

    static var preparingCount: Int {
        routes.count - availableCount
    }

    /// Real counts only, from the list above.
    static var summaryLine: String {
        "全\(routes.count)導線・利用可能"
            + "\(availableCount)件・準備中"
            + "\(preparingCount)件です。"
            + "受け取り額の保証はありません。"
    }

    /// Menu item that owns this route's sheet, when
    /// one exists. nil = no sheet to hand over to.
    static func menuItemId(for route: Route) -> String? {
        switch route.id {
        case "talk_cashback", "poikatsu_learning":
            return "talkCashback"
        case "agent_copy_revenue":
            return "copyRevenue"
        case "affiliate_agents":
            return "affiliateAuto"
        case "free_benefits":
            return "freeBenefits"
        case "market_works", "workmarket":
            return "sellDesk"
        case "points_tasks":
            return "services"
        case "referral":
            return "inviteCode"
        case "community_tech":
            return "communityTech"
        default:
            return nil
        }
    }

    static func approvalText(_ route: Route) -> String {
        route.needsApproval
            ? "投稿・申込・送信の前に本人承認が必要です"
            : "本人承認なしで確認できます"
    }

    /// Executing an approval route always needs a fresh approval;
    /// preparing routes never execute yet.
    static func canExecute(
        _ route: Route, approved: Bool, emergencyStopped: Bool
    ) -> Bool {
        if emergencyStopped { return false }
        if route.status != .available { return false }
        if route.needsApproval && !approved { return false }
        return true
    }
}
