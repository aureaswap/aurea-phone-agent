// Menu chat delegate (2026-12-27): "メニューでできる
// ことをチャットで指示するとAIが代わりにやる".
// Pure on-device intent matching over the top-left
// menu catalog (AureaMenuLabels.items, 52 items).
// The server chat alone only explains procedures
// (measured 2026-12-27: チェックイン/通知一覧/
// 緊急停止 all returned how-to text, mode=model),
// so the device resolves menu instructions itself:
//   open      -> open the sheet now, report result
//   approval  -> confirm card first (send / pay /
//                contract / delete / credential)
//   preparing -> honest 準備中 state, sheet/alert
//                only, never claim execution
//   emergency -> stop immediately, no approval
// Questions ("〜とは", "〜できる？") without an
// execute verb fall through to normal chat.
import Foundation

enum AureaMenuChatDelegate {
    enum Mode: Equatable {
        case open
        case approval
        case preparing
        case emergency
    }

    struct Match: Equatable {
        let itemId: String
        let mode: Mode
    }

    /// Items whose next step sends, pays, contracts,
    /// deletes, shares location, or takes a credential.
    /// Approval card is required before opening.
    static let approvalIds: Set<String> = [
        "credits", "sellDesk", "affiliateAuto",
        "bulkAccount", "phoneDesk", "friends",
        "openRooms", "locationShare", "phoneCleanup",
        "connector", "cloudWindows", "shared",
        "lineMessage", "gpuSharing", "commandTower",
        "schedule",
    ]

    /// Keyword triggers per menu item id. Longest
    /// keyword wins so 通知一覧 beats お知らせ etc.
    /// Every AureaMenuLabels item id must appear.
    static let keywords: [(id: String, words: [String])] = [
        ("talkCashback", ["話して貯まる", "学習キャッシュバック", "キャッシュバック"]),
        ("earnRoutes", ["自動で貯まる", "貯まる導線"]),
        ("affiliateAuto", ["自動アフィリエイト", "アフィリエイト専用"]),
        ("freeBenefits", ["無料特典"]),
        ("copyRevenue", ["コピー収益"]),
        ("gpuSharing", ["GPU貸し借り", "GPUを貸", "GPUを借"]),
        ("sellDesk", ["販売デスク", "出品して", "売って"]),
        ("credits", ["クレジット", "有料プラン", "プランに加入", "チャージして"]),
        ("inviteCode", ["招待コード", "招待リンク"]),
        ("autoLearn", ["自律学習", "学習の進み", "学習状況"]),
        ("commandTower", ["司令塔"]),
        ("agentInbox", ["入力待ち", "承認待ちの入力"]),
        ("agentNotifications", ["通知一覧", "通知を見", "通知を確認"]),
        ("cloudWindows", ["クラウドWindows", "クラウドPC"]),
        ("agentFleet", ["エージェントごとのPC", "複数PC", "複数ブラウザ", "PC・ブラウザ割り当て"]),
        ("bulkAccount", ["アカウント一括", "一括作成", "アカウントを作って"]),
        ("connector", ["コネクター", "コネクタ", "連携して", "連携設定"]),
        ("services", ["サービス一覧", "サービスを見", "チェックイン", "ポイント受け取", "ポイントを確認", "ポイント残高"]),
        ("schedule", ["予定と代行", "予定を入れて", "リマインダー", "予約して"]),
        ("features", ["機能一覧", "できること一覧"]),
        ("phoneDesk", ["電話して", "電話をかけて", "発信して"]),
        ("browserAi", ["ブラウザでAI", "ブラウザAI"]),
        ("quickTalk", ["すぐ話す", "音声で話", "声で話"]),
        ("workLog", ["作業履歴", "やったこと一覧"]),
        ("phonePc", ["スマホとPC", "PC連携", "パソコン連携"]),
        ("complexOps", ["複雑な指示", "計画して実行"]),
        ("friends", ["友達", "メッセージ送って", "メッセージを送"]),
        ("openRooms", ["オープンチャット", "公開チャット"]),
        ("userIdSearch", ["ユーザーID検索", "IDで検索", "相手を検索", "ユーザーを探", "電話番号で検索", "メールで検索", "ID・電話番号・メール"]),
        ("communityTech", ["みんなの最新技術", "最新技術を見", "技術を投稿"]),
        ("gallery", ["作品ギャラリー", "ギャラリー", "みんなの作品"]),
        ("reviewsRevenue", ["レビュー・コピー数", "コピー数と収益", "レビューと収益", "コピー数を見"]),
        ("shared", ["みんなで共有", "共有スペース"]),
        ("lineMessage", ["LINEからメッセージ", "LINEで送", "LINEに送"]),
        ("locationShare", ["位置情報を共有", "位置共有", "居場所を共有"]),
        ("today", ["今日のまとめ", "今日の予定", "今日やること"]),
        ("notices", ["お知らせ"]),
        ("phoneCleanup", ["容量クリーンアップ", "容量を空け", "ストレージ整理", "容量整理"]),
        ("usefulTools", ["便利ツール", "便利機能"]),
        ("memory", ["記憶を見", "覚えてること", "メモリー"]),
        ("summary", ["要約して", "まとめて"]),
        ("voiceMemo", ["音声メモ", "録音して"]),
        ("help", ["ヘルプ", "使い方を教えて"]),
        ("profile", ["プロフィール"]),
        ("place", ["位置情報を見", "今いる場所"]),
        ("setup", ["初期設定", "セットアップ"]),
        ("detailsHistory", ["詳細と履歴", "操作履歴"]),
        ("appStore", ["公式アプリ", "アプリの更新", "アップデート確認"]),
        ("approvalSafety", ["承認と安全", "安全設定", "承認設定"]),
        ("approvals", ["承認待ち一覧", "承認待ちを見"]),
        ("screenShare", ["画面共有"]),
        ("emergencyStop", ["緊急停止", "全部止めて", "すぐ止めて"]),
    ]

    private static let executeVerbs = [
        "して", "やって", "開いて", "見せて", "お願い",
        "始めて", "止めて", "送って", "確認して",
        "教えて", "出して", "進めて", "受け取って",
        "チェックイン", "open", "show", "start",
        "stop", "send", "do it", "please",
    ]

    private static let questionOnly = [
        "とは", "って何", "ってなに", "できる？",
        "できますか", "可能？", "意味", "違い",
    ]

    static func mode(for itemId: String) -> Mode {
        if itemId == "emergencyStop" { return .emergency }
        if approvalIds.contains(itemId) { return .approval }
        if AureaMenuLabels.item(itemId)?.preparing == true {
            return .preparing
        }
        return .open
    }

    /// Resolve a chat instruction to a menu item.
    /// Returns nil for ordinary conversation and for
    /// pure questions about a feature.
    static func parse(_ raw: String) -> Match? {
        let text = raw.trimmingCharacters(
            in: .whitespacesAndNewlines)
        guard !text.isEmpty, text.count <= 200 else {
            return nil
        }
        let lower = text.lowercased()
        let hasVerb = executeVerbs.contains {
            lower.contains($0)
        }
        let isQuestion = questionOnly.contains {
            text.contains($0)
        }
        // "緊急停止して" must always work, even short.
        // Everything else needs an execute verb, and a
        // pure question never triggers execution.
        var best: (id: String, length: Int)? = nil
        for entry in keywords {
            for word in entry.words
            where lower.contains(word.lowercased()) {
                if best == nil
                    || word.count > best!.length {
                    best = (entry.id, word.count)
                }
            }
        }
        guard let hit = best else { return nil }
        if hit.id == "emergencyStop" {
            return Match(itemId: hit.id, mode: .emergency)
        }
        guard hasVerb, !isQuestion else { return nil }
        return Match(itemId: hit.id, mode: mode(for: hit.id))
    }

    /// Plan card text shown in chat before/with the
    /// action. Honest about preparing and approval.
    static func planText(_ match: Match) -> String {
        let name = AureaMenuLabels.item(match.itemId)
            .map { AureaMenuLabels.displayLabel($0) }
            ?? match.itemId
        switch match.mode {
        case .emergency:
            return "緊急停止します。実行中の作業を止めました。"
                + "再開するときは「再開して」と送ってください。"
        case .open:
            return "了解。「\(name)」を代わりに開きます。"
                + "\n計画: 開く → 内容を確認 → 結果をここに報告"
                + "\n開きました。次にやりたいことをそのまま送ってください。"
        case .approval:
            let preparing = AureaMenuLabels
                .item(match.itemId)?.preparing == true
            return "了解。「\(name)」の段取りを進めます。"
                + "\n計画: 内容確認 → あなたの承認 → 実行 → 結果報告"
                + "\n送信・支払い・契約・削除は、承認カードで"
                + "許可されるまで実行しません。"
                + (preparing
                   ? "\nこの機能は準備中です。許可後も画面を開く"
                     + "ところまでで、実送信・実課金はしません。"
                   : "")
        case .preparing:
            return "「\(name)」は準備中です。"
                + "今できる範囲で画面を開きますが、"
                + "実行できたとは言いません。"
                + "\n次の一手: 画面で状態を確認するか、"
                + "別の作業を送ってください。"
        }
    }

    static let approveLabel = "許可する"
    static let denyLabel = "許可しない"
    static let deniedText =
        "許可されなかったので実行しませんでした。"
    static let emergencyBlockedText =
        "緊急停止中です。実行しません。"
    static let approvedText =
        "許可ありがとう。画面を開きました。"
        + "送信・支払い・削除の最終ボタンは、"
        + "内容を確認してから押してください。"
}
