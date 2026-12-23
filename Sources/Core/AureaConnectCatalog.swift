// AUREA Dive build 82: connect catalog (連携) in the
// reference layout (title, Browse/Installed tabs,
// group headings, icon tile + name + desc + state
// button, search), rebuilt in AUREA navy/gold/green
// with no copied assets. Catalog data mirrors
// aurea-connect-plugins-2026-12-24/catalog.json
// (102 items: 21 available / 81 preparing).
// "Connected" here is an on-device record only: the
// user opens the official page after consenting and
// taps 連携が完了した themselves; nothing is marked
// connected automatically, and preparing items can
// never be marked connected.
import Foundation

struct AureaConnectItem: Identifiable, Equatable {
    let id: String
    let name: String
    let mark: String
    let desc: String
    let category: String
    let available: Bool
    let path: String?

    /// Official page for this connection, if any.
    var pageURL: String? {
        guard let path else { return nil }
        return AureaConnectCatalog.siteBase + path
    }
}

enum AureaConnectRowState: Equatable {
    case available, connected, preparing

    var buttonLabel: String {
        switch self {
        case .available: return "Connect"
        case .connected: return "✓ Connected"
        case .preparing: return "準備中"
        }
    }
}

enum AureaConnectCatalog {
    static let title = "コネクタ"
    static let browseTab = "探す"
    static let installedTab = "接続済み"
    static let siteBase = "https://aureaswap.com"
    static let storageKey = "aurea.connect.connectedIDs"
    static let recordNotice =
        "接続済みの表示はこのiPhoneの中だけの記録です。"
        + "実際の連携状態は連携ページ側で確認してください。"
    static let consentText =
        "連携ページで本人が手続きすることに同意します。"
        + "パスワードはチャットに入力しないでください。"
    static let completeLabel =
        "連携が完了した"
    static let openPageLabel =
        "連携ページを開く"
    static let disconnectLabel = "解除する"
    static let preparingNotice =
        "この連携は準備中です。"
        + "まだ接続できません。"

    static let items: [AureaConnectItem] = [
        .init(id: "gmail", name: "Gmail", mark: "M",
              desc: "メールの検索・閲覧・下書き・送信", category: "Google",
              available: false, path: "/ai-agent-workspace"),
        .init(id: "calendar", name: "Googleカレンダー", mark: "31",
              desc: "予定の確認・追加・変更", category: "Google",
              available: false, path: "/ai-agent-workspace"),
        .init(id: "drive", name: "Googleドライブ", mark: "△",
              desc: "ファイルの検索・閲覧・整理", category: "Google",
              available: false, path: nil),
        .init(id: "docs", name: "Googleドキュメント", mark: "≡",
              desc: "文書の閲覧・作成・編集", category: "Google",
              available: false, path: nil),
        .init(id: "sheets", name: "Googleスプレッドシート", mark: "▦",
              desc: "表の閲覧・集計・更新", category: "Google",
              available: false, path: nil),
        .init(id: "slides", name: "Googleスライド", mark: "▭",
              desc: "資料の閲覧・作成・編集", category: "Google",
              available: false, path: nil),
        .init(id: "youtube", name: "YouTube", mark: "▶",
              desc: "チャンネルの所有確認と紐づけ", category: "SNS・動画",
              available: true, path: "/settings"),
        .init(id: "x", name: "X", mark: "X",
              desc: "アカウントの所有確認と紐づけ", category: "SNS・動画",
              available: true, path: "/settings"),
        .init(id: "telegram", name: "Telegram", mark: "✈",
              desc: "アカウントの所有確認と紐づけ", category: "SNS・動画",
              available: true, path: "/settings"),
        .init(id: "instagram", name: "Instagram", mark: "◎",
              desc: "アカウントの所有確認と紐づけ", category: "SNS・動画",
              available: true, path: "/settings"),
        .init(id: "threads", name: "Threads", mark: "@",
              desc: "アカウントの所有確認と紐づけ", category: "SNS・動画",
              available: true, path: "/settings"),
        .init(id: "tiktok", name: "TikTok", mark: "♪",
              desc: "アカウントの所有確認と紐づけ", category: "SNS・動画",
              available: true, path: "/settings"),
        .init(id: "note", name: "note", mark: "N",
              desc: "アカウントの所有確認と紐づけ", category: "SNS・動画",
              available: true, path: "/settings"),
        .init(id: "line", name: "LINE", mark: "L",
              desc: "LINEで会話・通知を受け取る", category: "SNS・動画",
              available: false, path: "/agent-notifications"),
        .init(id: "github", name: "GitHub", mark: "GH",
              desc: "リポジトリの閲覧・変更提案", category: "仕事・会議",
              available: false, path: "/ai-agent-workspace"),
        .init(id: "googlemaps", name: "Googleマップ", mark: "⌖",
              desc: "場所検索・経路・お店探し", category: "Google",
              available: false, path: nil),
        .init(id: "hotpepper", name: "ホットペッパー", mark: "H",
              desc: "お店探し・予約の下調べ", category: "お店・旅行・移動",
              available: false, path: nil),
        .init(id: "tabelog", name: "食べログ", mark: "食",
              desc: "お店探し・口コミの下調べ", category: "お店・旅行・移動",
              available: false, path: nil),
        .init(id: "gurunavi", name: "ぐるなび", mark: "ぐ",
              desc: "お店探し・予約の下調べ", category: "お店・旅行・移動",
              available: false, path: nil),
        .init(id: "jalan", name: "じゃらん", mark: "じ",
              desc: "宿・旅行の予約の下調べ", category: "お店・旅行・移動",
              available: false, path: nil),
        .init(id: "rakutentravel", name: "楽天トラベル", mark: "R",
              desc: "宿・旅行の予約の下調べ", category: "お店・旅行・移動",
              available: false, path: nil),
        .init(id: "yahooauction", name: "ヤフオク", mark: "Y",
              desc: "出品・入札の連携", category: "買い物・生活",
              available: false, path: nil),
        .init(id: "yahoo", name: "Yahoo!", mark: "Y",
              desc: "Yahoo!サービスの連携", category: "買い物・生活",
              available: false, path: nil),
        .init(id: "paypaybank", name: "PayPay銀行", mark: "P",
              desc: "残高・入出金の確認", category: "お金・ポイント",
              available: false, path: nil),
        .init(id: "mizuho", name: "みずほ銀行", mark: "み",
              desc: "残高・入出金の確認", category: "お金・ポイント",
              available: false, path: nil),
        .init(id: "bank", name: "銀行", mark: "B",
              desc: "残高・入出金の確認", category: "お金・ポイント",
              available: false, path: nil),
        .init(id: "suica", name: "Suica", mark: "S",
              desc: "残高・利用履歴の確認", category: "お店・旅行・移動",
              available: false, path: nil),
        .init(id: "ekinet", name: "えきねっと", mark: "え",
              desc: "きっぷ予約の下調べ", category: "お店・旅行・移動",
              available: false, path: nil),
        .init(id: "ana", name: "ANA", mark: "A",
              desc: "航空券・マイルの連携", category: "お店・旅行・移動",
              available: false, path: nil),
        .init(id: "jal", name: "JAL", mark: "J",
              desc: "航空券・マイルの連携", category: "お店・旅行・移動",
              available: false, path: nil),
        .init(id: "ubereats", name: "Uber Eats", mark: "U",
              desc: "出前の注文の下調べ", category: "お店・旅行・移動",
              available: false, path: nil),
        .init(id: "demaecan", name: "出前館", mark: "出",
              desc: "出前の注文の下調べ", category: "お店・旅行・移動",
              available: false, path: nil),
        .init(id: "cookpad", name: "クックパッド", mark: "ク",
              desc: "レシピ検索・保存", category: "買い物・生活",
              available: false, path: nil),
        .init(id: "kurashiru", name: "クラシル", mark: "ク",
              desc: "レシピ検索・保存", category: "買い物・生活",
              available: false, path: nil),
        .init(id: "zozotown", name: "ZOZOTOWN", mark: "Z",
              desc: "買い物・注文の連携", category: "買い物・生活",
              available: false, path: nil),
        .init(id: "uniqlo", name: "ユニクロ", mark: "U",
              desc: "買い物・注文の連携", category: "買い物・生活",
              available: false, path: nil),
        .init(id: "nitori", name: "ニトリ", mark: "ニ",
              desc: "買い物・注文の連携", category: "買い物・生活",
              available: false, path: nil),
        .init(id: "muji", name: "無印良品", mark: "無",
              desc: "買い物・注文の連携", category: "買い物・生活",
              available: false, path: nil),
        .init(id: "seveneleven", name: "セブン-イレブン", mark: "7",
              desc: "アプリ・クーポンの連携", category: "買い物・生活",
              available: false, path: nil),
        .init(id: "lawson", name: "ローソン", mark: "L",
              desc: "アプリ・クーポンの連携", category: "買い物・生活",
              available: false, path: nil),
        .init(id: "familymart", name: "ファミリーマート", mark: "F",
              desc: "アプリ・クーポンの連携", category: "買い物・生活",
              available: false, path: nil),
        .init(id: "dpoint", name: "dポイント", mark: "d",
              desc: "ポイント残高の確認", category: "お金・ポイント",
              available: false, path: nil),
        .init(id: "rakutenpoint", name: "楽天ポイント", mark: "R",
              desc: "ポイント残高の確認", category: "お金・ポイント",
              available: false, path: nil),
        .init(id: "vpoint", name: "Vポイント", mark: "V",
              desc: "ポイント残高の確認", category: "お金・ポイント",
              available: false, path: nil),
        .init(id: "rakuma", name: "ラクマ", mark: "ラ",
              desc: "出品・購入の連携", category: "買い物・生活",
              available: false, path: nil),
        .init(id: "jimoty", name: "ジモティー", mark: "ジ",
              desc: "出品・譲渡の連携", category: "買い物・生活",
              available: false, path: nil),
        .init(id: "suumo", name: "SUUMO", mark: "S",
              desc: "物件探しの下調べ", category: "住まい・仕事探し",
              available: false, path: nil),
        .init(id: "homes", name: "HOME'S", mark: "H",
              desc: "物件探しの下調べ", category: "住まい・仕事探し",
              available: false, path: nil),
        .init(id: "rikunabi", name: "リクナビ", mark: "リ",
              desc: "求人探し・応募の下調べ", category: "住まい・仕事探し",
              available: false, path: nil),
        .init(id: "mynavi", name: "マイナビ", mark: "マ",
              desc: "求人探し・応募の下調べ", category: "住まい・仕事探し",
              available: false, path: nil),
        .init(id: "indeed", name: "Indeed", mark: "I",
              desc: "求人探し・応募の下調べ", category: "住まい・仕事探し",
              available: false, path: nil),
        .init(id: "townwork", name: "タウンワーク", mark: "タ",
              desc: "求人探し・応募の下調べ", category: "住まい・仕事探し",
              available: false, path: nil),
        .init(id: "coconala", name: "ココナラ", mark: "コ",
              desc: "出品・相談の連携", category: "住まい・仕事探し",
              available: false, path: nil),
        .init(id: "lancers", name: "ランサーズ", mark: "ラ",
              desc: "案件・提案の連携", category: "住まい・仕事探し",
              available: false, path: nil),
        .init(id: "crowdworks", name: "クラウドワークス", mark: "ク",
              desc: "案件・提案の連携", category: "住まい・仕事探し",
              available: false, path: nil),
        .init(id: "metamask", name: "MetaMask", mark: "🦊",
              desc: "ウォレット接続・残高確認", category: "ウォレット・取引所",
              available: true, path: "/settings"),
        .init(id: "trustwallet", name: "Trust Wallet", mark: "🛡",
              desc: "ウォレット接続・残高確認", category: "ウォレット・取引所",
              available: true, path: "/settings"),
        .init(id: "phantom", name: "Phantom", mark: "👻",
              desc: "ウォレット接続・残高確認", category: "ウォレット・取引所",
              available: false, path: nil),
        .init(id: "walletconnect", name: "WalletConnect", mark: "⇄",
              desc: "QRでウォレット接続", category: "ウォレット・取引所",
              available: false, path: nil),
        .init(id: "coinbasewallet", name: "Coinbase Wallet", mark: "C",
              desc: "ウォレット接続・残高確認", category: "ウォレット・取引所",
              available: true, path: "/settings"),
        .init(id: "okxwallet", name: "OKX Wallet", mark: "O",
              desc: "ウォレット接続・残高確認", category: "ウォレット・取引所",
              available: true, path: "/settings"),
        .init(id: "binance", name: "Binance", mark: "B",
              desc: "残高・取引履歴の確認", category: "ウォレット・取引所",
              available: false, path: nil),
        .init(id: "bybit", name: "Bybit", mark: "B",
              desc: "残高・取引履歴の確認", category: "ウォレット・取引所",
              available: false, path: nil),
        .init(id: "bitflyer", name: "bitFlyer", mark: "b",
              desc: "残高・取引履歴の確認", category: "ウォレット・取引所",
              available: false, path: nil),
        .init(id: "coincheck", name: "Coincheck", mark: "c",
              desc: "残高・取引履歴の確認", category: "ウォレット・取引所",
              available: false, path: nil),
        .init(id: "wallet", name: "ウォレット", mark: "◇",
              desc: "残高・ポイント・特典とつなぐ", category: "ウォレット・取引所",
              available: true, path: "/settings"),
        .init(id: "googlelogin", name: "Googleログイン", mark: "G",
              desc: "ウォレットなしでログイン", category: "Google",
              available: true, path: "/settings"),
        .init(id: "agentmail", name: "エージェントメール", mark: "@",
              desc: "あなた本人のアドレスをこのカードとプロフィール・設定・チャットに表示", category: "AUREA",
              available: true, path: "/profile"),
        .init(id: "notify", name: "通知", mark: "♪",
              desc: "承認待ちと完了だけ通知（内容は伏字）", category: "AUREA",
              available: true, path: "/agent-notifications"),
        .init(id: "agentpc", name: "エージェント専用PCサーバー", mark: "▦",
              desc: "1人1台の作業PC。ブラウザ・ファイル・作業履歴・記憶が一続き", category: "AUREA",
              available: false, path: "/ai-phone-agent#agent-pc-server"),
        .init(id: "phonepc", name: "スマホとPCの連動", mark: "⇄",
              desc: "スマホで承認、PCで実行", category: "AUREA",
              available: false, path: "/ai-phone-agent"),
        .init(id: "screenshare", name: "画面共有", mark: "▣",
              desc: "画面を見せながら操作を頼む", category: "AUREA",
              available: false, path: "/ai-phone-agent"),
        .init(id: "vault", name: "パスワード保管庫", mark: "🔒",
              desc: "暗号化して端末間で同期（既定OFF）", category: "AUREA",
              available: false, path: "/settings"),
        .init(id: "agentnetwork", name: "相手のAUREAとの実接続", mark: "⇄",
              desc: "招待・承認・空き時間だけ共有", category: "AUREA",
              available: true, path: "/ai-agent-workspace"),
        .init(id: "apikey", name: "AI APIキー", mark: "⚿",
              desc: "自分のアプリからAUREA AIを使う", category: "AUREA",
              available: true, path: "/ai-api"),
        .init(id: "credits", name: "AIクレジット", mark: "◆",
              desc: "使った分だけ後から発生", category: "AUREA",
              available: true, path: "/credits"),
        .init(id: "newsletter", name: "メールマガジン", mark: "✉",
              desc: "お知らせをメールで受け取る", category: "AUREA",
              available: true, path: "/newsletter"),
        .init(id: "voice", name: "音声会話", mark: "🎙",
              desc: "声で話して、声で返事（自然で人間らしい声）", category: "AUREA",
              available: true, path: "/chat"),
        .init(id: "offline", name: "オフラインAI", mark: "◌",
              desc: "ネット接続なしでPC上で自律実行", category: "AUREA",
              available: false, path: "/ai-offline"),
        .init(id: "watch", name: "ウォッチAI", mark: "⌚",
              desc: "腕時計から声で頼む", category: "AUREA",
              available: false, path: "/ai-phone-agent"),
        .init(id: "windowsagent", name: "Windows AI", mark: "⊞",
              desc: "PCを自動操作して仕事を進める", category: "AUREA",
              available: false, path: "/ai-windows-agent"),
        .init(id: "phoneai", name: "スマホAI", mark: "▯",
              desc: "スマホの中で会話・操作・承認", category: "AUREA",
              available: false, path: "/ai-phone-agent"),
        .init(id: "health", name: "健康連動", mark: "♥",
              desc: "健康データとつなぐ", category: "AUREA",
              available: false, path: "/settings"),
        .init(id: "paypay", name: "PayPay", mark: "P",
              desc: "PayPayで支払い・受け取り", category: "お金・ポイント",
              available: false, path: nil),
        .init(id: "kakao", name: "Kakao", mark: "K",
              desc: "KakaoTalk・Kakao Pay連携", category: "SNS・動画",
              available: false, path: nil),
        .init(id: "discord", name: "Discord", mark: "D",
              desc: "Bot・Webhookで通知と会話", category: "SNS・動画",
              available: false, path: nil),
        .init(id: "facebook", name: "Facebook", mark: "f",
              desc: "アカウントの所有確認と紐づけ", category: "SNS・動画",
              available: true, path: "/settings"),
        .init(id: "slack", name: "Slack", mark: "#",
              desc: "チャンネルへ通知・会話", category: "仕事・会議",
              available: false, path: nil),
        .init(id: "notion", name: "Notion", mark: "N",
              desc: "ページ・データベースの閲覧と更新", category: "仕事・会議",
              available: false, path: nil),
        .init(id: "zoom", name: "Zoom", mark: "Z",
              desc: "会議に参加して要約・タスク化", category: "仕事・会議",
              available: false, path: nil),
        .init(id: "meet", name: "Google Meet", mark: "▷",
              desc: "会議に参加して要約・タスク化", category: "Google",
              available: false, path: nil),
        .init(id: "dropbox", name: "Dropbox", mark: "▽",
              desc: "ファイルの検索・閲覧・整理", category: "仕事・会議",
              available: false, path: nil),
        .init(id: "rakuten", name: "楽天", mark: "R",
              desc: "楽天サービスの連携", category: "買い物・生活",
              available: false, path: nil),
        .init(id: "amazon", name: "Amazon", mark: "a",
              desc: "注文・出品の連携", category: "買い物・生活",
              available: false, path: nil),
        .init(id: "mercari", name: "メルカリ", mark: "m",
              desc: "出品・購入の連携", category: "買い物・生活",
              available: false, path: nil),
        .init(id: "pixiv", name: "pixiv", mark: "p",
              desc: "作品・投稿の連携", category: "SNS・動画",
              available: false, path: nil),
        .init(id: "spotify", name: "Spotify", mark: "♫",
              desc: "プレイリスト・再生の連携", category: "音楽",
              available: false, path: nil),
        .init(id: "applemusic", name: "Apple Music", mark: "♬",
              desc: "プレイリスト・再生の連携", category: "音楽",
              available: false, path: nil),
        .init(id: "chatwork", name: "Chatwork", mark: "C",
              desc: "チャットへ通知・会話", category: "仕事・会議",
              available: false, path: nil),
        .init(id: "freee", name: "freee", mark: "F",
              desc: "会計・請求の連携", category: "仕事・会議",
              available: false, path: nil),
        .init(id: "moneyforward", name: "マネーフォワード", mark: "M",
              desc: "家計・会計の連携", category: "仕事・会議",
              available: false, path: nil),
        .init(id: "partner", name: "提携先（自由入力）", mark: "⇄",
              desc: "提携先サイトとつなぐ", category: "AUREA",
              available: false, path: "/settings"),
    ]

    static var availableCount: Int {
        items.filter(\.available).count
    }
    static var preparingCount: Int {
        items.count - availableCount
    }

    /// Categories in first-appearance order.
    static var categories: [String] {
        var seen: [String] = []
        for item in items where !seen.contains(item.category) {
            seen.append(item.category)
        }
        return seen
    }

    static func item(id: String) -> AureaConnectItem? {
        items.first { $0.id == id }
    }

    static func rowState(
        _ item: AureaConnectItem,
        connected: Set<String>
    ) -> AureaConnectRowState {
        if !item.available { return .preparing }
        return connected.contains(item.id)
            ? .connected : .available
    }

    /// Only available items with an official page can
    /// be recorded as connected; preparing never can.
    static func canMarkConnected(
        _ item: AureaConnectItem
    ) -> Bool {
        item.available && item.pageURL != nil
    }

    /// Marking requires consent checked AND the page
    /// opened first; the user taps complete themselves.
    static func canComplete(
        _ item: AureaConnectItem,
        consent: Bool, pageOpened: Bool
    ) -> Bool {
        canMarkConnected(item) && consent && pageOpened
    }

    static func updatedConnected(
        _ current: Set<String>,
        item: AureaConnectItem, mark: Bool
    ) -> Set<String> {
        var next = current
        if mark {
            if canMarkConnected(item) {
                next.insert(item.id)
            }
        } else {
            next.remove(item.id)
        }
        return next
    }

    static func matches(
        _ item: AureaConnectItem, query: String
    ) -> Bool {
        let q = query.trimmingCharacters(
            in: .whitespacesAndNewlines)
        if q.isEmpty { return true }
        let needle = q.lowercased()
        return item.name.lowercased().contains(needle)
            || item.desc.lowercased().contains(needle)
            || item.category.lowercased()
                .contains(needle)
            || item.id.lowercased().contains(needle)
    }

    /// Grouped rows for a tab: browse shows everything,
    /// installed shows only recorded connections.
    static func grouped(
        query: String, connectedOnly: Bool,
        connected: Set<String>
    ) -> [(category: String, items: [AureaConnectItem])] {
        categories.compactMap { category in
            let rows = items.filter {
                $0.category == category
                    && matches($0, query: query)
                    && (!connectedOnly
                        || rowState($0, connected: connected)
                            == .connected)
            }
            return rows.isEmpty
                ? nil : (category: category, items: rows)
        }
    }

    // On-device record encoding (ids are plain ASCII).
    static func encodeConnected(
        _ connected: Set<String>
    ) -> String {
        connected.sorted().joined(separator: ",")
    }

    /// Unknown or preparing ids are dropped on load so
    /// a stale record can never fake a connection.
    static func decodeConnected(
        _ raw: String
    ) -> Set<String> {
        Set(raw.split(separator: ",").map(String.init)
            .filter { id in
                item(id: id).map(canMarkConnected)
                    ?? false
            })
    }
}
