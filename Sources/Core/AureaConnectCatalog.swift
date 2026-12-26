// AUREA Dive build 82: connect catalog (連携) in the
// reference layout (title, Browse/Installed tabs,
// group headings, icon tile + name + desc + state
// button, search), rebuilt in AUREA navy/gold/green
// with no copied assets. Catalog data mirrors the
// production as measured 2026-12-24 (102 items:
// 25 available / 27 key-connectable / 50 preparing;
// vault became available, Amazon / Uber Eats /
// Indeed became key-connectable).
// Build 102 (user order 2026-12-24): settings live
// inside the smartphone AI only. No item sends the
// user to a web page to configure it; the detail
// sheet enables / records the connection in-app
// after consent (key items also need the user's
// own key entered in the secure field, which is
// never stored). "Connected" is an on-device
// record only; nothing is marked connected
// automatically, and preparing items never can.
import Foundation

struct AureaConnectItem: Identifiable, Equatable {
    let id: String
    let name: String
    let mark: String
    let desc: String
    let category: String
    let state: AureaConnectState
    let path: String?

    /// Connectable now (directly or with the user's key).
    var available: Bool { state != .preparing }

    /// Official page for this connection, if any.
    var pageURL: String? {
        guard let path else { return nil }
        return AureaConnectCatalog.siteBase + path
    }
}

enum AureaConnectState: Equatable {
    case available, key, preparing
}

enum AureaConnectRowState: Equatable {
    case available, key, connected, preparing

    /// Japanese UI label (the app's current UI
    /// language); other languages come from
    /// AureaConnectLabels below.
    var buttonLabel: String {
        AureaConnectLabels.label(self, lang: "ja")
    }
}

/// Connector button labels in the 16 supported
/// languages (same set as the web dictionaries).
/// Unknown languages fall back to Japanese, the
/// app's current UI language.
enum AureaConnectLabels {
    static let languages = [
        "en", "ja", "zh-cn", "zh-tw", "ko", "es",
        "fr", "de", "pt", "ru", "ar", "hi", "id",
        "vi", "th", "tr",
    ]

    private static let table:
        [String: [AureaConnectRowState: String]] = [
        "en": [.available: "Connect",
               .key: "Connect with key",
               .connected: "✓ Connected",
               .preparing: "Preparing"],
        "ja": [.available: "接続する",
               .key: "キーで接続",
               .connected: "✓ 接続済み",
               .preparing: "準備中"],
        "zh-cn": [.available: "连接",
                  .key: "用密钥连接",
                  .connected: "✓ 已连接",
                  .preparing: "准备中"],
        "zh-tw": [.available: "連接",
                  .key: "用金鑰連接",
                  .connected: "✓ 已連接",
                  .preparing: "準備中"],
        "ko": [.available: "연결하기",
               .key: "키로 연결",
               .connected: "✓ 연결됨",
               .preparing: "준비 중"],
        "es": [.available: "Conectar",
               .key: "Conectar con clave",
               .connected: "✓ Conectado",
               .preparing: "En preparación"],
        "fr": [.available: "Connecter",
               .key: "Connecter avec une clé",
               .connected: "✓ Connecté",
               .preparing: "En préparation"],
        "de": [.available: "Verbinden",
               .key: "Mit Schlüssel verbinden",
               .connected: "✓ Verbunden",
               .preparing: "In Vorbereitung"],
        "pt": [.available: "Conectar",
               .key: "Conectar com chave",
               .connected: "✓ Conectado",
               .preparing: "Em preparação"],
        "ru": [.available: "Подключить",
               .key: "Подключить по ключу",
               .connected: "✓ Подключено",
               .preparing: "Готовится"],
        "ar": [.available: "اتصال",
               .key: "الاتصال بالمفتاح",
               .connected: "✓ متصل",
               .preparing: "قيد التحضير"],
        "hi": [.available: "कनेक्ट करें",
               .key: "कुंजी से कनेक्ट करें",
               .connected: "✓ कनेक्टेड",
               .preparing: "तैयारी में"],
        "id": [.available: "Hubungkan",
               .key: "Hubungkan dengan kunci",
               .connected: "✓ Terhubung",
               .preparing: "Sedang disiapkan"],
        "vi": [.available: "Kết nối",
               .key: "Kết nối bằng khóa",
               .connected: "✓ Đã kết nối",
               .preparing: "Đang chuẩn bị"],
        "th": [.available: "เชื่อมต่อ",
               .key: "เชื่อมต่อด้วยคีย์",
               .connected: "✓ เชื่อมต่อแล้ว",
               .preparing: "กำลังเตรียม"],
        "tr": [.available: "Bağlan",
               .key: "Anahtarla bağlan",
               .connected: "✓ Bağlandı",
               .preparing: "Hazırlanıyor"],
    ]

    static func label(
        _ state: AureaConnectRowState, lang: String
    ) -> String {
        table[lang]?[state]
            ?? table["ja"]?[state] ?? ""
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
        + "設定・解除はこのスマホAIの中で行います。"
    static let consentText =
        "このスマホAIの中で連携を有効化することに"
        + "同意します。パスワードはチャットに"
        + "入力しないでください。"
    static let completeLabel =
        "このスマホで有効化する"
    static let keyFieldLabel =
        "キー／トークン（保存されません）"
    static let disconnectLabel = "解除する"
    static let preparingNotice =
        "この連携は準備中です。"
        + "まだ接続できません。"
    static let keyNotice =
        "キー入力で接続できます。キーはこの画面の"
        + "安全な入力欄に入れてください。"
        + "入力したキーは保存されません。"

    /// Core 102 + expansion 1,082 (all preparing,
    /// AureaConnectCatalogExtra) = 1,184, matching the
    /// web catalog counts (build 107).
    static let items: [AureaConnectItem] =
        itemsPart1 + itemsPart2 + itemsPart3 + itemsPart4
        + extraItems

    private static let itemsPart1: [AureaConnectItem] = [
        AureaConnectItem(id: "gmail", name: "Gmail", mark: "M",
              desc: "メールの検索・閲覧・下書き・送信", category: "Google",
              state: .key, path: "/ai-agent-workspace"),
        AureaConnectItem(id: "calendar", name: "Googleカレンダー", mark: "31",
              desc: "予定の確認・追加・変更", category: "Google",
              state: .key, path: "/ai-agent-workspace"),
        AureaConnectItem(id: "drive", name: "Googleドライブ", mark: "△",
              desc: "ファイルの検索・閲覧・整理", category: "Google",
              state: .key, path: "/connectors"),
        AureaConnectItem(id: "docs", name: "Googleドキュメント", mark: "≡",
              desc: "文書の閲覧・作成・編集", category: "Google",
              state: .key, path: "/connectors"),
        AureaConnectItem(id: "sheets", name: "Googleスプレッドシート", mark: "▦",
              desc: "表の閲覧・集計・更新", category: "Google",
              state: .key, path: "/connectors"),
        AureaConnectItem(id: "slides", name: "Googleスライド", mark: "▭",
              desc: "資料の閲覧・作成・編集", category: "Google",
              state: .key, path: "/connectors"),
        AureaConnectItem(id: "youtube", name: "YouTube", mark: "▶",
              desc: "チャンネルの所有確認と紐づけ", category: "SNS・動画",
              state: .available, path: "/settings"),
        AureaConnectItem(id: "x", name: "X", mark: "X",
              desc: "アカウントの所有確認と紐づけ", category: "SNS・動画",
              state: .available, path: "/settings"),
        AureaConnectItem(id: "telegram", name: "Telegram", mark: "✈",
              desc: "アカウントの所有確認と紐づけ", category: "SNS・動画",
              state: .available, path: "/settings"),
        AureaConnectItem(id: "instagram", name: "Instagram", mark: "◎",
              desc: "アカウントの所有確認と紐づけ", category: "SNS・動画",
              state: .available, path: "/settings"),
        AureaConnectItem(id: "threads", name: "Threads", mark: "@",
              desc: "アカウントの所有確認と紐づけ", category: "SNS・動画",
              state: .available, path: "/settings"),
        AureaConnectItem(id: "tiktok", name: "TikTok", mark: "♪",
              desc: "アカウントの所有確認と紐づけ", category: "SNS・動画",
              state: .available, path: "/settings"),
        AureaConnectItem(id: "note", name: "note", mark: "N",
              desc: "アカウントの所有確認と紐づけ", category: "SNS・動画",
              state: .available, path: "/settings"),
        AureaConnectItem(id: "line", name: "LINE", mark: "L",
              desc: "LINEで会話・通知を受け取る", category: "SNS・動画",
              state: .key, path: "/agent-notifications"),
        AureaConnectItem(id: "github", name: "GitHub", mark: "GH",
              desc: "リポジトリの閲覧・変更提案", category: "仕事・会議",
              state: .available, path: "/ai-agent-workspace"),
        AureaConnectItem(id: "googlemaps", name: "Googleマップ", mark: "⌖",
              desc: "場所検索・経路・お店探し", category: "Google",
              state: .key, path: "/connectors"),
        AureaConnectItem(id: "hotpepper", name: "ホットペッパー", mark: "H",
              desc: "お店探し・予約の下調べ", category: "お店・旅行・移動",
              state: .key, path: "/connectors"),
        AureaConnectItem(id: "tabelog", name: "食べログ", mark: "食",
              desc: "お店探し・口コミの下調べ", category: "お店・旅行・移動",
              state: .preparing, path: nil),
        AureaConnectItem(id: "gurunavi", name: "ぐるなび", mark: "ぐ",
              desc: "お店探し・予約の下調べ", category: "お店・旅行・移動",
              state: .preparing, path: nil),
        AureaConnectItem(id: "jalan", name: "じゃらん", mark: "じ",
              desc: "宿・旅行の予約の下調べ", category: "お店・旅行・移動",
              state: .preparing, path: nil),
        AureaConnectItem(id: "rakutentravel", name: "楽天トラベル", mark: "R",
              desc: "宿・旅行の予約の下調べ", category: "お店・旅行・移動",
              state: .key, path: "/connectors"),
        AureaConnectItem(id: "yahooauction", name: "ヤフオク", mark: "Y",
              desc: "出品・入札の連携", category: "買い物・生活",
              state: .preparing, path: nil),
        AureaConnectItem(id: "yahoo", name: "Yahoo!", mark: "Y",
              desc: "Yahoo!サービスの連携", category: "買い物・生活",
              state: .key, path: "/connectors"),
        AureaConnectItem(id: "paypaybank", name: "PayPay銀行", mark: "P",
              desc: "残高・入出金の確認", category: "お金・ポイント",
              state: .preparing, path: nil),
        AureaConnectItem(id: "mizuho", name: "みずほ銀行", mark: "み",
              desc: "残高・入出金の確認", category: "お金・ポイント",
              state: .preparing, path: nil),
        AureaConnectItem(id: "bank", name: "銀行", mark: "B",
              desc: "残高・入出金の確認", category: "お金・ポイント",
              state: .preparing, path: nil),
    ]

    private static let itemsPart2: [AureaConnectItem] = [
        AureaConnectItem(id: "suica", name: "Suica", mark: "S",
              desc: "残高・利用履歴の確認", category: "お店・旅行・移動",
              state: .preparing, path: nil),
        AureaConnectItem(id: "ekinet", name: "えきねっと", mark: "え",
              desc: "きっぷ予約の下調べ", category: "お店・旅行・移動",
              state: .preparing, path: nil),
        AureaConnectItem(id: "ana", name: "ANA", mark: "A",
              desc: "航空券・マイルの連携", category: "お店・旅行・移動",
              state: .preparing, path: nil),
        AureaConnectItem(id: "jal", name: "JAL", mark: "J",
              desc: "航空券・マイルの連携", category: "お店・旅行・移動",
              state: .preparing, path: nil),
        AureaConnectItem(id: "ubereats", name: "Uber Eats", mark: "U",
              desc: "加盟店APIキーで店舗を確認", category: "お店・旅行・移動",
              state: .key, path: "/connectors"),
        AureaConnectItem(id: "demaecan", name: "出前館", mark: "出",
              desc: "出前の注文の下調べ", category: "お店・旅行・移動",
              state: .preparing, path: nil),
        AureaConnectItem(id: "cookpad", name: "クックパッド", mark: "ク",
              desc: "レシピ検索・保存", category: "買い物・生活",
              state: .preparing, path: nil),
        AureaConnectItem(id: "kurashiru", name: "クラシル", mark: "ク",
              desc: "レシピ検索・保存", category: "買い物・生活",
              state: .preparing, path: nil),
        AureaConnectItem(id: "zozotown", name: "ZOZOTOWN", mark: "Z",
              desc: "買い物・注文の連携", category: "買い物・生活",
              state: .preparing, path: nil),
        AureaConnectItem(id: "uniqlo", name: "ユニクロ", mark: "U",
              desc: "買い物・注文の連携", category: "買い物・生活",
              state: .preparing, path: nil),
        AureaConnectItem(id: "nitori", name: "ニトリ", mark: "ニ",
              desc: "買い物・注文の連携", category: "買い物・生活",
              state: .preparing, path: nil),
        AureaConnectItem(id: "muji", name: "無印良品", mark: "無",
              desc: "買い物・注文の連携", category: "買い物・生活",
              state: .preparing, path: nil),
        AureaConnectItem(id: "seveneleven", name: "セブン-イレブン", mark: "7",
              desc: "アプリ・クーポンの連携", category: "買い物・生活",
              state: .preparing, path: nil),
        AureaConnectItem(id: "lawson", name: "ローソン", mark: "L",
              desc: "アプリ・クーポンの連携", category: "買い物・生活",
              state: .preparing, path: nil),
        AureaConnectItem(id: "familymart", name: "ファミリーマート", mark: "F",
              desc: "アプリ・クーポンの連携", category: "買い物・生活",
              state: .preparing, path: nil),
        AureaConnectItem(id: "dpoint", name: "dポイント", mark: "d",
              desc: "ポイント残高の確認", category: "お金・ポイント",
              state: .preparing, path: nil),
        AureaConnectItem(id: "rakutenpoint", name: "楽天ポイント", mark: "R",
              desc: "ポイント残高の確認", category: "お金・ポイント",
              state: .preparing, path: nil),
        AureaConnectItem(id: "vpoint", name: "Vポイント", mark: "V",
              desc: "ポイント残高の確認", category: "お金・ポイント",
              state: .preparing, path: nil),
        AureaConnectItem(id: "rakuma", name: "ラクマ", mark: "ラ",
              desc: "出品・購入の連携", category: "買い物・生活",
              state: .preparing, path: nil),
        AureaConnectItem(id: "jimoty", name: "ジモティー", mark: "ジ",
              desc: "出品・譲渡の連携", category: "買い物・生活",
              state: .preparing, path: nil),
        AureaConnectItem(id: "suumo", name: "SUUMO", mark: "S",
              desc: "物件探しの下調べ", category: "住まい・仕事探し",
              state: .preparing, path: nil),
        AureaConnectItem(id: "homes", name: "HOME'S", mark: "H",
              desc: "物件探しの下調べ", category: "住まい・仕事探し",
              state: .preparing, path: nil),
        AureaConnectItem(id: "rikunabi", name: "リクナビ", mark: "リ",
              desc: "求人探し・応募の下調べ", category: "住まい・仕事探し",
              state: .preparing, path: nil),
        AureaConnectItem(id: "mynavi", name: "マイナビ", mark: "マ",
              desc: "求人探し・応募の下調べ", category: "住まい・仕事探し",
              state: .preparing, path: nil),
        AureaConnectItem(id: "indeed", name: "Indeed", mark: "I",
              desc: "パートナーAPIキーで求人を検索", category: "住まい・仕事探し",
              state: .key, path: "/connectors"),
        AureaConnectItem(id: "townwork", name: "タウンワーク", mark: "タ",
              desc: "求人探し・応募の下調べ", category: "住まい・仕事探し",
              state: .preparing, path: nil),
    ]

    private static let itemsPart3: [AureaConnectItem] = [
        AureaConnectItem(id: "coconala", name: "ココナラ", mark: "コ",
              desc: "出品・相談の連携", category: "住まい・仕事探し",
              state: .preparing, path: nil),
        AureaConnectItem(id: "lancers", name: "ランサーズ", mark: "ラ",
              desc: "案件・提案の連携", category: "住まい・仕事探し",
              state: .preparing, path: nil),
        AureaConnectItem(id: "crowdworks", name: "クラウドワークス", mark: "ク",
              desc: "案件・提案の連携", category: "住まい・仕事探し",
              state: .preparing, path: nil),
        AureaConnectItem(id: "metamask", name: "MetaMask", mark: "🦊",
              desc: "ウォレット接続・残高確認", category: "ウォレット・取引所",
              state: .available, path: "/settings"),
        AureaConnectItem(id: "trustwallet", name: "Trust Wallet", mark: "🛡",
              desc: "ウォレット接続・残高確認", category: "ウォレット・取引所",
              state: .available, path: "/settings"),
        AureaConnectItem(id: "phantom", name: "Phantom", mark: "👻",
              desc: "ウォレット接続・残高確認", category: "ウォレット・取引所",
              state: .available, path: nil),
        AureaConnectItem(id: "walletconnect", name: "WalletConnect", mark: "⇄",
              desc: "QRでウォレット接続", category: "ウォレット・取引所",
              state: .available, path: nil),
        AureaConnectItem(id: "coinbasewallet", name: "Coinbase Wallet", mark: "C",
              desc: "ウォレット接続・残高確認", category: "ウォレット・取引所",
              state: .available, path: "/settings"),
        AureaConnectItem(id: "okxwallet", name: "OKX Wallet", mark: "O",
              desc: "ウォレット接続・残高確認", category: "ウォレット・取引所",
              state: .available, path: "/settings"),
        AureaConnectItem(id: "binance", name: "Binance", mark: "B",
              desc: "残高・取引履歴の確認", category: "ウォレット・取引所",
              state: .preparing, path: nil),
        AureaConnectItem(id: "bybit", name: "Bybit", mark: "B",
              desc: "残高・取引履歴の確認", category: "ウォレット・取引所",
              state: .preparing, path: nil),
        AureaConnectItem(id: "bitflyer", name: "bitFlyer", mark: "b",
              desc: "残高・取引履歴の確認", category: "ウォレット・取引所",
              state: .preparing, path: nil),
        AureaConnectItem(id: "coincheck", name: "Coincheck", mark: "c",
              desc: "残高・取引履歴の確認", category: "ウォレット・取引所",
              state: .preparing, path: nil),
        AureaConnectItem(id: "wallet", name: "ウォレット", mark: "◇",
              desc: "残高・ポイント・特典とつなぐ", category: "ウォレット・取引所",
              state: .available, path: "/settings"),
        AureaConnectItem(id: "googlelogin", name: "Googleログイン", mark: "G",
              desc: "ウォレットなしでログイン", category: "Google",
              state: .available, path: "/settings"),
        AureaConnectItem(id: "agentmail", name: "エージェントメール", mark: "@",
              desc: "あなた本人のアドレスをこのカードとプロフィール・設定・チャットに表示", category: "AUREA",
              state: .available, path: "/profile"),
        AureaConnectItem(id: "notify", name: "通知", mark: "♪",
              desc: "承認待ちと完了だけ通知（内容は伏字）", category: "AUREA",
              state: .available, path: "/agent-notifications"),
        AureaConnectItem(id: "agentpc", name: "エージェント専用PCサーバー", mark: "▦",
              desc: "1人1台の作業PC。ブラウザ・ファイル・作業履歴・記憶が一続き", category: "AUREA",
              state: .preparing, path: "/ai-phone-agent#agent-pc-server"),
        AureaConnectItem(id: "phonepc", name: "スマホとPCの連動", mark: "⇄",
              desc: "スマホで承認、PCで実行", category: "AUREA",
              state: .preparing, path: "/ai-phone-agent"),
        AureaConnectItem(id: "screenshare", name: "画面共有", mark: "▣",
              desc: "画面を見せながら操作を頼む", category: "AUREA",
              state: .preparing, path: "/ai-phone-agent"),
        AureaConnectItem(id: "vault", name: "パスワード保管庫", mark: "🔒",
              desc: "暗号化して端末間で同期（既定OFF）", category: "AUREA",
              state: .available, path: "/settings"),
        AureaConnectItem(id: "agentnetwork", name: "相手のAUREAとの実接続", mark: "⇄",
              desc: "招待・承認・空き時間だけ共有", category: "AUREA",
              state: .available, path: "/ai-agent-workspace"),
        AureaConnectItem(id: "apikey", name: "AI APIキー", mark: "⚿",
              desc: "自分のアプリからAUREA AIを使う", category: "AUREA",
              state: .available, path: "/ai-api"),
        AureaConnectItem(id: "credits", name: "AIクレジット", mark: "◆",
              desc: "使った分だけ後から発生", category: "AUREA",
              state: .available, path: "/credits"),
        AureaConnectItem(id: "newsletter", name: "メールマガジン", mark: "✉",
              desc: "お知らせをメールで受け取る", category: "AUREA",
              state: .available, path: "/newsletter"),
        AureaConnectItem(id: "voice", name: "音声会話", mark: "🎙",
              desc: "声で話して、声で返事（自然で人間らしい声）", category: "AUREA",
              state: .available, path: "/chat"),
    ]

    private static let itemsPart4: [AureaConnectItem] = [
        AureaConnectItem(id: "offline", name: "オフラインAI", mark: "◌",
              desc: "ネット接続なしでPC上で自律実行", category: "AUREA",
              state: .preparing, path: "/ai-offline"),
        AureaConnectItem(id: "watch", name: "ウォッチAI", mark: "⌚",
              desc: "腕時計から声で頼む", category: "AUREA",
              state: .preparing, path: "/ai-phone-agent"),
        AureaConnectItem(id: "windowsagent", name: "Windows AI", mark: "⊞",
              desc: "PCを自動操作して仕事を進める", category: "AUREA",
              state: .preparing, path: "/ai-windows-agent"),
        AureaConnectItem(id: "phoneai", name: "スマホAI", mark: "▯",
              desc: "スマホの中で会話・操作・承認", category: "AUREA",
              state: .preparing, path: "/ai-phone-agent"),
        AureaConnectItem(id: "health", name: "健康連動", mark: "♥",
              desc: "健康データとつなぐ", category: "AUREA",
              state: .preparing, path: "/settings"),
        AureaConnectItem(id: "paypay", name: "PayPay", mark: "P",
              desc: "PayPayで支払い・受け取り", category: "お金・ポイント",
              state: .preparing, path: nil),
        AureaConnectItem(id: "kakao", name: "Kakao", mark: "K",
              desc: "KakaoTalk・Kakao Pay連携", category: "SNS・動画",
              state: .key, path: "/connectors"),
        AureaConnectItem(id: "discord", name: "Discord", mark: "D",
              desc: "Bot・Webhookで通知と会話", category: "SNS・動画",
              state: .key, path: "/connectors"),
        AureaConnectItem(id: "facebook", name: "Facebook", mark: "f",
              desc: "アカウントの所有確認と紐づけ", category: "SNS・動画",
              state: .available, path: "/settings"),
        AureaConnectItem(id: "slack", name: "Slack", mark: "#",
              desc: "チャンネルへ通知・会話", category: "仕事・会議",
              state: .key, path: "/connectors"),
        AureaConnectItem(id: "notion", name: "Notion", mark: "N",
              desc: "ページ・データベースの閲覧と更新", category: "仕事・会議",
              state: .key, path: "/connectors"),
        AureaConnectItem(id: "zoom", name: "Zoom", mark: "Z",
              desc: "会議に参加して要約・タスク化", category: "仕事・会議",
              state: .key, path: "/connectors"),
        AureaConnectItem(id: "meet", name: "Google Meet", mark: "▷",
              desc: "会議に参加して要約・タスク化", category: "Google",
              state: .key, path: "/connectors"),
        AureaConnectItem(id: "dropbox", name: "Dropbox", mark: "▽",
              desc: "ファイルの検索・閲覧・整理", category: "仕事・会議",
              state: .key, path: "/connectors"),
        AureaConnectItem(id: "rakuten", name: "楽天", mark: "R",
              desc: "楽天サービスの連携", category: "買い物・生活",
              state: .key, path: "/connectors"),
        AureaConnectItem(id: "amazon", name: "Amazon", mark: "a",
              desc: "出品者向けAPIキーで連携", category: "買い物・生活",
              state: .key, path: "/connectors"),
        AureaConnectItem(id: "mercari", name: "メルカリ", mark: "m",
              desc: "出品・購入の連携", category: "買い物・生活",
              state: .preparing, path: nil),
        AureaConnectItem(id: "pixiv", name: "pixiv", mark: "p",
              desc: "作品・投稿の連携", category: "SNS・動画",
              state: .preparing, path: nil),
        AureaConnectItem(id: "spotify", name: "Spotify", mark: "♫",
              desc: "プレイリスト・再生の連携", category: "音楽",
              state: .key, path: "/connectors"),
        AureaConnectItem(id: "applemusic", name: "Apple Music", mark: "♬",
              desc: "プレイリスト・再生の連携", category: "音楽",
              state: .key, path: "/connectors"),
        AureaConnectItem(id: "chatwork", name: "Chatwork", mark: "C",
              desc: "チャットへ通知・会話", category: "仕事・会議",
              state: .key, path: "/connectors"),
        AureaConnectItem(id: "freee", name: "freee", mark: "F",
              desc: "会計・請求の連携", category: "仕事・会議",
              state: .key, path: "/connectors"),
        AureaConnectItem(id: "moneyforward", name: "マネーフォワード", mark: "M",
              desc: "家計・会計の連携", category: "仕事・会議",
              state: .key, path: "/connectors"),
        AureaConnectItem(id: "partner", name: "提携先（自由入力）", mark: "⇄",
              desc: "提携先サイトとつなぐ", category: "AUREA",
              state: .preparing, path: "/settings"),
    ]

    static var availableCount: Int {
        items.filter { $0.state == .available }.count
    }
    static var keyCount: Int {
        items.filter { $0.state == .key }.count
    }
    static var preparingCount: Int {
        items.filter { $0.state == .preparing }.count
    }
    /// Computed from the catalog itself so the
    /// header can never drift from the real counts
    /// (1,184 = 25 available / 27 key / 1,132
    /// preparing at build 107).
    static var countsLine: String {
        "\(items.count)件・利用可能\(availableCount)件"
            + "・キーで接続\(keyCount)件"
            + "・準備中\(preparingCount)件"
            + "・ロゴ\(AureaConnectLogos.count)件"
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
        if item.state == .preparing { return .preparing }
        if connected.contains(item.id) { return .connected }
        return item.state == .key ? .key : .available
    }

    /// Only connectable items (available or key) can
    /// be recorded as connected; preparing never can.
    static func canMarkConnected(
        _ item: AureaConnectItem
    ) -> Bool {
        item.available
    }

    /// In-app enabling requires consent; key items
    /// also need the user's key typed into the secure
    /// field (format-checked only, never stored).
    static func canEnableInApp(
        _ item: AureaConnectItem,
        consent: Bool, keyEntered: Bool
    ) -> Bool {
        guard canMarkConnected(item), consent
        else { return false }
        return item.state == .key ? keyEntered : true
    }

    static func keyLooksValid(_ key: String) -> Bool {
        let k = key.trimmingCharacters(
            in: .whitespacesAndNewlines)
        return k.count >= 4 && k.count <= 4096
            && !k.contains(where: { $0.isWhitespace })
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
