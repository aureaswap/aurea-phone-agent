// AUREA Dive build 77: all-in-one entrances that were
// still missing (today summary, approval inbox list,
// help / safe use, service entrances). Pure logic only;
// real numbers come from the caller (on-device notices,
// work log, engine pending approval). Anything without
// a real data source stays 準備中 and no balance,
// revenue or schedule is ever fabricated. The weekly
// free quota, profile/name and official SNS items are
// owned by parallel tracks and are not duplicated here.
import Foundation

/// 今日のまとめ: schedule is not connected yet (準備中),
/// notices / approvals / today's work count are real
/// on-device values, and the remaining free quota is
/// shown as a percent only when real data is supplied.
enum AureaTodaySummary {
    static let menuLabel = "今日のまとめ"
    static let title = "今日のまとめ"
    static let scheduleLine =
        "今日の予定: 準備中（予定の連携はまだつながって"
        + "いません）"
    static let freeQuotaPreparingLine =
        "残りの無料枠: 準備中（実データがつながると"
        + "%で表示します）"

    static func lines(unreadNotices: Int,
                      pendingApprovals: Int,
                      todayWorkCount: Int,
                      emergencyStopped: Bool,
                      freeQuotaPercent: Int?) -> [String] {
        var rows = [scheduleLine]
        rows.append(unreadNotices > 0
            ? "お知らせ: 未読\(unreadNotices)件"
            : "お知らせ: 未読はありません")
        rows.append(pendingApprovals > 0
            ? "承認待ち: \(pendingApprovals)件"
                + "（承認待ち一覧で確認できます）"
            : "承認待ち: ありません")
        rows.append("今日の作業履歴: \(todayWorkCount)件")
        if let freeQuotaPercent,
           (0...100).contains(freeQuotaPercent) {
            rows.append("残りの無料枠: \(freeQuotaPercent)%")
        } else {
            rows.append(freeQuotaPreparingLine)
        }
        rows.append(emergencyStopped
            ? "状態: 緊急停止中（会話はできます）"
            : "状態: 待機中")
        return rows
    }

    /// Entries recorded on the same local day as `now`.
    static func todayCount(timestamps: [Double],
                           now: Date,
                           calendar: Calendar = .current)
        -> Int {
        timestamps.filter {
            calendar.isDate(
                Date(timeIntervalSince1970: $0),
                inSameDayAs: now)
        }.count
    }
}

/// 承認待ち一覧: the engine holds at most one pending
/// approval at a time; the list shows exactly that (or
/// the empty state). Permit / deny go through the same
/// engine gate as the approval card -- nothing runs
/// until 許可する is tapped.
enum AureaApprovalInbox {
    static let menuLabel = "承認待ち一覧"
    static let title = "承認待ち一覧"
    static let emptyMessage =
        "いま承認待ちはありません。送信・購入・削除・"
        + "署名の前には、ここに確認が出ます。"
    static let pcNote =
        "PCの作業の承認はスマホPC連動（準備中）で"
        + "受け付けます。"
    static let permitLabel = "許可する"
    static let denyLabel = "許可しない"

    static func menuLabel(pending: Int) -> String {
        pending > 0
            ? "承認待ち一覧（\(pending)件）"
            : menuLabel
    }

    static func countLine(pending: Int) -> String {
        pending > 0
            ? "承認待ち \(pending)件"
            : "承認待ち 0件"
    }
}

/// ヘルプと安全な使い方: fixed guidance only. It never
/// explains internal construction; it covers the user
/// side (approvals, emergency stop, secrets, billing
/// state, 準備中 meaning).
enum AureaHelpGuide {
    static let menuLabel = "ヘルプ"
    static let title = "ヘルプ"
    static let sections: [(heading: String, body: String)] = [
        ("承認カード",
         "送信・購入・削除・署名の前には必ず承認カード"
         + "が出ます。「許可する」を押すまで実行され"
         + "ません。迷ったら「許可しない」を押して"
         + "ください。"),
        ("緊急停止",
         "緊急停止ボタンはいつでも押せます。止めても"
         + "会話は続けられます。解除しても作業は自動"
         + "では再開しません。"),
        ("パスワードと認証コード",
         "パスワードや認証コードはチャットに入力"
         + "しないでください。必要な場合はカード内の"
         + "安全な入力欄だけを使います。"),
        ("記憶と履歴",
         "覚えていること・作業履歴・お知らせはこの"
         + "iPhoneの中だけに残り、秘密らしい文字は"
         + "伏せて保存します。いつでも消せます。"),
        ("料金と準備中",
         "「準備中」と書かれたものは、まだつながって"
         + "いないか確認中です。準備中の間は購入や"
         + "課金は行われません。残高や収益は実データ"
         + "が取れたときだけ表示します。"),
        ("困ったとき",
         "おかしいと思ったら、まず緊急停止を押して"
         + "から、承認待ち一覧と作業履歴を確認して"
         + "ください。"),
    ]
}

/// Service entrances: real official URLs only (checked
/// against the portal links). Points / orders / revenue
/// themselves are not shown in-app yet, so those rows
/// say 準備中 for the in-app display and only open the
/// official page. News / games / Swap are entrances
/// only, per the AI-main presentation.
enum AureaServiceEntrances {
    static let menuLabel = "サービス一覧"
    static let title = "サービス一覧"
    struct Entry: Equatable {
        let name: String
        let detail: String
        let url: String?
        let preparing: Bool
    }
    static let entries: [Entry] = [
        Entry(name: "ポイント・EXP・チェックイン",
              detail: "アプリ内で実データを表示します"
                  + "（ログインが必要）。",
              url: "https://aureaswap.com/rewards",
              preparing: false),
        Entry(name: "チェックイン",
              detail: "アプリ内で受け取れます"
                  + "（サービス入口から）。",
              url: "https://aureaswap.com/rewards-checkin",
              preparing: false),
        Entry(name: "専用PC",
              detail: dedicatedPcDetail,
              url: nil, preparing: true),
        Entry(name: "エージェントチーム",
              detail: "初期$4,980〜$24,800＋月額"
                  + "$980〜$4,980（準備中）",
              url: "https://aureaswap.com/ai-agent-teams",
              preparing: true),
        Entry(name: "Market 注文・売上",
              detail: "アプリ内で実データを表示します"
                  + "（ログインが必要）。",
              url: "https://market.aureaswap.com",
              preparing: false),
        Entry(name: "Works 注文・売上",
              detail: "アプリ内で実データを表示します"
                  + "（ログインが必要）。",
              url: "https://works.aureaswap.com",
              preparing: false),
        Entry(name: "アフィリエイト収益",
              detail: "アプリ内で実データを表示します"
                  + "（ログインが必要）。招待コードは"
                  + "ギフトボタンから確認できます。",
              url: "https://tools.aureaswap.com/affiliate",
              preparing: false),
        Entry(name: "自動アフィリエイトプラン",
              detail: "紹介リンク・PR表記付き下書き・"
                  + "本人承認後の共有シート（準備中）。"
                  + "自動投稿はしません。",
              url: nil, preparing: true),
        Entry(name: "News",
              detail: "公式ニュースへの入口です。",
              url: "https://news.aureaswap.com",
              preparing: false),
        Entry(name: "ゲーム",
              detail: "公式ページへの入口です。",
              url: "https://aureaswap.com/poker",
              preparing: false),
        Entry(name: "Swap",
              detail: "公式ページへの入口です。",
              url: "https://tools.aureaswap.com/swap",
              preparing: false),
    ]

    struct DedicatedPcPlan: Equatable {
        let name: String
        let initialUSD: Int
        let monthlyUSD: Int
        let credits: Int
        var line: String {
            "\(name) 初期$\(initialUSD)／月額"
                + "$\(monthlyUSD)／\(credits)クレジット"
        }
    }
    static let dedicatedPcPlans: [DedicatedPcPlan] = [
        DedicatedPcPlan(name: "Linux最小",
                        initialUSD: 49, monthlyUSD: 29,
                        credits: 10),
        DedicatedPcPlan(name: "Linux標準",
                        initialUSD: 49, monthlyUSD: 49,
                        credits: 34),
        DedicatedPcPlan(name: "Windows標準",
                        initialUSD: 99, monthlyUSD: 99,
                        credits: 100),
    ]
    static var dedicatedPcDetail: String {
        dedicatedPcPlans.map(\.line).joined(separator: "、")
            + "（準備中）"
    }
}
