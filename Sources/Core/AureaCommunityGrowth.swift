import Foundation

/// Community growth (2026-12-26, 準備中): gallery of everyone's
/// creations, weekly ranking, today's pick, creator profiles,
/// copies/reviews/revenue, invite, share card, events, beginner entry.
/// Real data only — empty stays empty, 0 shown as 0. No fabricated
/// users or numbers, no revenue-guarantee wording.
enum AureaCommunityGrowth {
    struct Work {
        let id: String
        let creatorId: String
        var published = false
        var reviewed = false
        var copies = 0
        var reviews = 0
    }

    static func gallery(_ works: [Work]) -> [Work] {
        works.filter { $0.published && $0.reviewed }
    }

    /// Participants only (join button pressed).
    static func weeklyRanking(
        _ entries: [(creatorId: String, joined: Bool,
                     copies: Int, reviews: Int, revenueCredits: Int)]
    ) -> [(creatorId: String, copies: Int, reviews: Int,
           revenueCredits: Int)] {
        entries.filter { $0.joined }
            .sorted { ($0.copies + $0.reviews) > ($1.copies + $1.reviews) }
            .map { ($0.creatorId, $0.copies, $0.reviews, $0.revenueCredits) }
    }

    static func inviteLink(code: String) -> String? {
        let ok = code.range(
            of: "^[A-Za-z0-9_-]{4,32}$", options: .regularExpression) != nil
        return ok ? "https://aureaswap.com/?ref=\(code)" : nil
    }

    static func shareCard(title: String) -> String? {
        let t = String(title.trimmingCharacters(in: .whitespaces)
            .prefix(80))
        if t.isEmpty || t.contains("必ず稼げる") { return nil }
        return "PR | \(t)\nhttps://aureaswap.com/ai-phone-agent"
    }

    static func eventJoin(joined: Bool, emergencyStopped: Bool,
                          signedIn: Bool) -> String {
        if emergencyStopped { return "blocked_emergency_stop" }
        if !signedIn { return "blocked_not_signed_in" }
        return joined ? "joined_preparing" : "not_joined"
    }

    static let beginnerSteps = ["talk", "copy_one", "publish_yours"]
    static let emptyGalleryLine = "公開された作品はまだありません（0件）"
}

extension AureaCommunityGrowth {
    static let title = "作品ギャラリー"
    static let preparing = "準備中"
    static let note =
        "審査済み・公開済みの作品だけを飾ります。"
        + "公開作品はまだ0件です（準備中）。"
        + "招待リンクとシェア文はこの画面で実際に作れます。"
        + "投稿は本人が行い、自動送信はしません。"

    /// Today's pick rotates over real published works only;
    /// with 0 works there is no pick (never sample-filled).
    static func todaysPick(
        _ works: [Work], epochDay: Int
    ) -> Work? {
        let shown = gallery(works)
        guard !shown.isEmpty else { return nil }
        return shown[abs(epochDay) % shown.count]
    }

    static let realWorks: [Work] = []
}
