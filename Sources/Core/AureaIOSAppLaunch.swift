import Foundation

/// iOS honest capability (2026-12-26 user report):
/// iOS cannot auto-tap other apps. Screen sharing lets
/// AUREA *see* and guide; the only direct action is
/// opening another app via its URL scheme, after the
/// user's approval on a confirm card. Android
/// (accessibility) and Windows can really operate.
enum AureaIOSAppLaunch {
    struct Target: Equatable, Identifiable {
        let id: String
        let name: String
        let urlString: String
        var url: URL? { URL(string: urlString) }
    }

    static let capabilityNote =
        "iPhoneでは、画面共有でAIが画面を見て、次に押す場所を案内できます。"
        + "他のアプリを自動でタップすることはiOSの仕様でできません。"
        + "できるのは、承認後にTelegramなどのアプリを開くことまでです。"
        + "Android（ユーザー補助）とWindowsでは実際に操作できます。"

    static let watchingStatus = "画面を見ています"
    static let idleStatus = "画面共有（見る・案内）"

    private static let apps: [(keys: [String], target: Target)] = [
        (["telegram", "テレグラム"],
         Target(id: "telegram", name: "Telegram",
                urlString: "tg://")),
        (["line", "ライン"],
         Target(id: "line", name: "LINE",
                urlString: "line://")),
        (["instagram", "インスタ"],
         Target(id: "instagram", name: "Instagram",
                urlString: "instagram://app")),
        (["youtube", "ユーチューブ"],
         Target(id: "youtube", name: "YouTube",
                urlString: "youtube://")),
        (["xを", "twitter", "ツイッター"],
         Target(id: "x", name: "X",
                urlString: "twitter://")),
        (["safari", "サファリ"],
         Target(id: "safari", name: "Safari",
                urlString: "https://aureaswap.com")),
        (["マップ", "地図"],
         Target(id: "maps", name: "マップ",
                urlString: "maps://")),
        (["メール"],
         Target(id: "mail", name: "メール",
                urlString: "mailto:")),
    ]

    private static let verbs = [
        "開いて", "開け", "起動", "動かして", "操作して",
        "見て", "行って", "出して",
    ]

    /// Parse "テレグラム動かして" style instructions.
    /// Questions about an app ("Telegramって何") do not
    /// match: a launch verb is required.
    static func parse(_ text: String) -> Target? {
        let lower = text.lowercased()
        guard verbs.contains(where: { lower.contains($0) })
        else { return nil }
        for app in apps
        where app.keys.contains(where: { lower.contains($0) }) {
            return app.target
        }
        return nil
    }

    static func confirmCardText(_ target: Target) -> String {
        "\(target.name)を開きますか？\n"
            + "iPhoneでは開いた先を自動でタップできません。"
            + "開いたら画面共有のまま戻ってきて、"
            + "「次どこ押す？」と聞いてください。"
            + "画面を見て押す場所を案内します。"
    }

    static func openedText(_ target: Target) -> String {
        "\(target.name)を開きました。"
            + "中で押す場所が分からなければ、"
            + "AUREA Diveに戻って「次どこ押す？」と"
            + "聞いてください。共有中の画面を見て案内します。"
    }

    static let approveLabel = "開く"
    static let cancelLabel = "やめる"
    static let cancelledText = "開くのをやめました。"
    static let emergencyStoppedText =
        "緊急停止中なのでアプリを開きません。"
}
