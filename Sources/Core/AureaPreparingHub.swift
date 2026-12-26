// Preparing hub (2026-12-25): one in-app entrance +
// approval gate for the server receivers that are
// live in production but not yet verified end-to-end
// on a real device with a real account. Every entry
// stays 準備中 and the gate never returns an execute
// decision: at most .readyPreparing. No secret value
// is accepted, stored or echoed here.
import Foundation

enum AureaPreparingHub {
    static let title = "準備中の機能"
    static let note =
        "サーバー側の受け皿は用意できています。"
        + "実機と実アカウントでの確認が終わるまで"
        + "すべて準備中で、実行はしません。"
    static let approveLabel = "許可する"
    static let denyLabel = "許可しない"
    static let approvalTitle = "承認が必要です"

    struct Item: Equatable {
        let id: String
        let label: String
        let statusEndpoint: String
        var preparing: Bool = true
    }

    static let items: [Item] = [
        Item(id: "screen_share", label: "画面共有",
             statusEndpoint: "/api/screen-share/status"),
        Item(id: "vault_sync", label: "パスワード保管庫の同期",
             statusEndpoint: "/api/vault/sync"),
        Item(id: "connectors", label: "連携コネクタ（1,184件）",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "translation", label: "リアルタイム翻訳",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "attach_read", label: "画像・動画の読み取り",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "voice_duplex", label: "音声の全二重会話",
             statusEndpoint: "/api/ai/v1/voice/command-plan"),
        Item(id: "cross_device", label: "端末をまたぐ実行",
             statusEndpoint: "/api/ai/v1/agent/task-plan"),
        Item(id: "site_cli", label: "サイトCLI",
             statusEndpoint: "/api/ai/v1/browser/site-cli-plan"),
        Item(id: "task_plan", label: "汎用エージェント（計画）",
             statusEndpoint: "/api/ai/v1/agent/task-plan"),
        Item(id: "memory_import", label: "メモリ引き継ぎ",
             statusEndpoint: "/api/memory-import/status"),
        Item(id: "sales_agent", label: "営業エージェント",
             statusEndpoint: "/api/sales-agent/status"),
        Item(id: "app_cli", label: "アプリCLI",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "special_login",
             label: "特殊なログイン（ウォレット署名）",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "friends", label: "友達・メッセージ",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "open_rooms", label: "オープンチャット",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "user_id_search", label: "ユーザーID・検索",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "agent_coord", label: "相手のAIと調整",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "family_watch", label: "家族の見守り",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "voice_clone", label: "自分の声の分身",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "memory_lend", label: "記憶の貸し出し",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "offline_emergency", label: "オフライン緊急AI",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "shopping_agent", label: "買い物の代理",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "documents_agent", label: "書類の代理",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "memories", label: "思い出の整理",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "work_double", label: "仕事の分身",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "room_3d", label: "3Dの部屋で集まる",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "cloud_windows", label: "クラウドWindows",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "agent_inbox", label: "入力待ち・承認",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "agent_notifications", label: "通知一覧",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "talk_cashback",
             label: "話して貯まる・キャッシュバック",
             statusEndpoint: "/api/learning-cashback/summary"),
        Item(id: "command_tower", label: "司令塔",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "bulk_account_wizard", label: "アカウント一括作成",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "affiliate_asp", label: "自動アフィリエイト（ASP）",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "auto_affiliate",
             label: "自動アフィリエイトプラン",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "poikatsu_learning",
             label: "毎日話して貯まる・ポイ活学習",
             statusEndpoint: "/api/learning-cashback/summary"),
        Item(id: "free_benefits", label: "無料特典サイト一覧",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "affiliate_agents",
             label: "エージェントカテゴリー（みんなが提供）",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "agent_copy_revenue",
             label: "エージェントのコピー収益分配",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "community_tech",
             label: "みんなの最新技術（投稿・共有）",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "agent_reviews_revenue",
             label: "レビュー・コピー数・みんなの収益",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "community_growth",
             label: "みんなの作品ギャラリー",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "gpu_sharing",
             label: "みんなのGPU貸し借り市場",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "earn_routes",
             label: "自動で貯まる・受け取る導線の一覧",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "phone_cleanup",
             label: "容量クリーンアップ",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "useful_tools",
             label: "毎日の便利ツール",
             statusEndpoint: "/api/preparing/status"),
        Item(id: "usage_display",
             label: "利用枠・学習・収益の表示",
             statusEndpoint: "/api/preparing/status"),
    ]

    static func item(_ id: String) -> Item? {
        items.first { $0.id == id }
    }

    static func statusLine(
        _ item: Item, receiverConnected: Bool?
    ) -> String {
        switch receiverConnected {
        case .some(true):
            return item.label + "：準備中"
                + "（受け皿接続済み・実機確認待ち）"
        case .some(false):
            return item.label + "：準備中（受け皿未接続）"
        case .none:
            return item.label + "：準備中（状態未確認）"
        }
    }

    enum Gate: Equatable {
        case blockedEmergencyStop
        case blockedNotSignedIn
        case blockedNoConsent
        case blockedNoApproval
        case readyPreparing
    }

    static func gate(
        signedIn: Bool, consent: Bool,
        perActionApproved: Bool,
        emergencyStopped: Bool
    ) -> Gate {
        if emergencyStopped { return .blockedEmergencyStop }
        if !signedIn { return .blockedNotSignedIn }
        if !consent { return .blockedNoConsent }
        if !perActionApproved { return .blockedNoApproval }
        return .readyPreparing
    }

    static func gateNotice(_ gate: Gate) -> String {
        switch gate {
        case .blockedEmergencyStop:
            return "緊急停止中です。実行しません。"
        case .blockedNotSignedIn:
            return "ログインが必要です（準備中）。"
        case .blockedNoConsent:
            return "内容を確認して同意してください（準備中）。"
        case .blockedNoApproval:
            return "1回ごとの承認が必要です（準備中）。"
        case .readyPreparing:
            return "承認の準備ができました。"
                + "実機確認が終わるまで実行はしません（準備中）。"
        }
    }

    static func approvalSummary(
        _ item: Item, detail: String
    ) -> String {
        let clean = detail
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        let capped = clean.count > 120
            ? String(clean.prefix(120)) + "…" : clean
        return approvalTitle + "：" + item.label
            + (capped.isEmpty ? "" : " — " + capped)
    }
}
