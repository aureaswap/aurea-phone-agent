import Foundation

/// Community tech sharing (2026-12-26, 準備中): users post AI
/// techniques (title / description / how-to / link / license),
/// a review gate lists them, everyone copies to use, rates and
/// comments. Unknown code is never executed in the app; posts
/// stay quarantined until isolated testing + review. Dangerous
/// code, terms violations, copyright-infringing or unlicensed
/// posts are rejected. Copying records lineage and connects to
/// the agent-copy revenue proposal (real paid revenue only).
/// Real posts: 0. Samples are marked as samples.
enum AureaCommunityTech {
    static let allowedLicenses: Set<String> = [
        "MIT", "Apache-2.0", "BSD-2-Clause", "BSD-3-Clause", "ISC",
        "CC0-1.0", "CC-BY-4.0", "Unlicense", "own-original",
    ]
    static let copyleftLicenses: Set<String> = [
        "GPL-2.0", "GPL-3.0", "AGPL-3.0", "LGPL-3.0",
        "MPL-2.0", "CC-BY-SA-4.0",
    ]
    static let noncommercial: Set<String> = [
        "CC-BY-NC-4.0", "CC-BY-NC-SA-4.0",
    ]

    struct Post {
        let title: String
        let description: String
        let howTo: String
        let link: String
        let license: String
        let author: String
        var category: String = "other"
        var status: String = "draft" // draft|published|rejected|held
        var quarantine: Bool = true
        var lineageParent: String? = nil
        var sample: Bool = false
    }

    static let samples: [Post] = [
        Post(title: "音声入力の誤変換を文脈で直す手順",
             description: "同音異義語を文脈で採点する紹介です。サンプルです。",
             howTo: "候補を直前の文で採点して選びます。サンプルです。",
             link: "https://example.com/sample-voice",
             license: "MIT", author: "sample_user_a",
             category: "voice", status: "published", sample: true),
        Post(title: "待ち時間の見せ方12種の使い分け",
             description: "読み込み表示の使い分け表です。サンプルです。",
             howTo: "1秒未満は表示なし、確定分だけ数値で出します。",
             link: "https://example.com/sample-waiting",
             license: "own-original", author: "sample_user_b",
             category: "ui", status: "published", sample: true),
    ]

    private static func danger(_ text: String) -> Bool {
        let lower = text.lowercased()
        let needles = ["rm -rf /", "private_key", "private key",
                       "seed phrase", "reverse shell", "keylogger",
                       "複数アカウント", "認証突破", "パスワードを盗"]
        if needles.contains(where: { lower.contains($0) }) { return true }
        return lower.contains("curl") && lower.contains("| sh")
    }

    /// Review gate: publish | hold_manual | reject, with reasons.
    static func review(_ post: Post) -> (String, [String]) {
        let title = post.title.trimmingCharacters(in: .whitespaces)
        let desc = post.description.trimmingCharacters(in: .whitespaces)
        let how = post.howTo.trimmingCharacters(in: .whitespaces)
        if !(2...80).contains(title.count)
            || !(10...1000).contains(desc.count)
            || !(10...2000).contains(how.count)
            || post.license.isEmpty || post.author.isEmpty {
            return ("reject", ["field_validation"])
        }
        if !post.link.isEmpty && !post.link.hasPrefix("https://") {
            return ("reject", ["link_must_be_https"])
        }
        let text = "\(post.title) \(post.description) \(post.howTo)"
        if danger(text) {
            return ("reject", ["dangerous_or_terms_violation"])
        }
        if text.contains("必ず稼げ") || text.contains("絶対儲か")
            || text.lowercased().contains("guaranteed income") {
            return ("reject", ["revenue_guarantee_claim"])
        }
        let lic = post.license.trimmingCharacters(in: .whitespaces)
        if noncommercial.contains(lic) {
            return ("hold_manual", ["noncommercial_no_paid_use"])
        }
        if copyleftLicenses.contains(lic) {
            return ("publish", ["copyleft_obligations_shown"])
        }
        if allowedLicenses.contains(lic) { return ("publish", []) }
        return ("hold_manual", ["license_unverified"])
    }

    /// Copy a published post; lineage recorded, still quarantined.
    static func copyToUse(_ post: Post, copier: String) -> Post? {
        guard post.status == "published" else { return nil }
        var copy = post
        copy = Post(title: post.title, description: post.description,
                    howTo: post.howTo, link: post.link,
                    license: post.license, author: copier,
                    category: post.category, status: "draft",
                    quarantine: true,
                    lineageParent: copier == post.author
                        ? nil : post.author,
                    sample: false)
        return copy
    }

    static func canRate(_ post: Post, stars: Int, rater: String) -> Bool {
        post.status == "published" && rater != post.author
            && (1...5).contains(stars)
    }

    /// Emergency stop blocks posting / copying / rating entirely.
    static func gate(emergencyStopped: Bool) -> Bool { !emergencyStopped }
}

extension AureaCommunityTech {
    static let title = "みんなの最新技術"
    static let preparing = "準備中"
    static let note =
        "AIの最新技術を投稿して、みんなで使える場所です。"
        + "実在の投稿はまだ0件で、表示中はサンプルです（準備中）。"
        + "下書きはこの端末内にだけ保存し、審査点検をその場で実行します。"
        + "送信・公開はまだしません。未知のコードは実行しません。"

    /// On-device draft (the user's own real input, never
    /// sent). Stored as JSON in UserDefaults by the view.
    struct Draft: Codable, Equatable, Identifiable {
        var id: String
        var title: String
        var description: String
        var howTo: String
        var link: String
        var license: String
        var lineageParent: String?
        var verdict: String
    }

    static func makeDraft(
        id: String, title: String, description: String,
        howTo: String, link: String, license: String,
        author: String, lineageParent: String? = nil,
        emergencyStopped: Bool
    ) -> Draft? {
        guard gate(emergencyStopped: emergencyStopped) else {
            return nil
        }
        let post = Post(
            title: title, description: description,
            howTo: howTo, link: link, license: license,
            author: author, lineageParent: lineageParent)
        let (verdict, _) = review(post)
        return Draft(
            id: id, title: title, description: description,
            howTo: howTo, link: link, license: license,
            lineageParent: lineageParent, verdict: verdict)
    }

    static func verdictLine(_ verdict: String) -> String {
        switch verdict {
        case "publish":
            return "審査点検：掲載できる形です（公開は準備中）"
        case "hold_manual":
            return "審査点検：手動確認で保留になる形です"
        default:
            return "審査点検：このままでは掲載できません"
        }
    }

    static func encodeDrafts(_ drafts: [Draft]) -> String {
        guard let data = try? JSONEncoder().encode(drafts),
              let text = String(data: data, encoding: .utf8)
        else { return "[]" }
        return text
    }

    static func decodeDrafts(_ text: String) -> [Draft] {
        guard let data = text.data(using: .utf8),
              let drafts = try? JSONDecoder()
                  .decode([Draft].self, from: data)
        else { return [] }
        return drafts
    }
}
