import Foundation

/// Dedicated affiliate agents (preparing, 2026-12-26).
/// TikTok / A8.net / X / Moshimo and more: drafts, offer
/// picking, real-result aggregation, improvement ideas.
/// Posting and applications need owner approval; every
/// draft starts with a PR label. No auto operation, no
/// self-application, no reward-purpose registration,
/// no income guarantee. Categories only (incl. note/
/// Brain/YouTube, no separation): AUREA creates the
/// categories, users create and publish the agents.
enum AureaAffiliateAgents {
    struct Agent { var id: String; var name: String }
    static let agents: [Agent] = [
        Agent(id: "tiktok", name: "TikTok"),
        Agent(id: "a8", name: "A8.net"),
        Agent(id: "x", name: "X"),
        Agent(id: "moshimo", name: "もしもアフィリエイト"),
        Agent(id: "instagram", name: "Instagram"),
        Agent(id: "coconala", name: "ココナラ"),
        Agent(id: "lancers", name: "ランサーズ"),
        Agent(id: "crowdworks", name: "クラウドワークス"),
        Agent(id: "amazon", name: "Amazonアソシエイト"),
        Agent(id: "rakuten", name: "楽天アフィリエイト"),
        Agent(id: "afb", name: "afb"),
        Agent(id: "nains", name: "NAINS AFFILIATE"),
        Agent(id: "note", name: "note"),
        Agent(id: "brain", name: "Brain"),
        Agent(id: "youtube", name: "YouTube"),
    ]
    static func canProvide(_ id: String) -> Bool {
        agents.contains { $0.id == id }
    }
    static func actionAllowed(_ id: String, ownerApproved: Bool,
                              emergencyStop: Bool) -> Bool {
        canProvide(id) && ownerApproved && !emergencyStop
    }
    static let note =
        "下書き・案件選定・実績集計・改善提案まで。"
        + "投稿・申込は本人承認後、PR表記必須（準備中）。"
        + "カテゴリーはAUREAが用意し、エージェントはユーザーが作って公開・コピー収益分配できます。"
}
