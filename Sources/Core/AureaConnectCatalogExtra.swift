// Connector catalog expansion, pruned 2026-12-27 to
// match the web catalog (connectors-catalog.json,
// total 528 = 37 available / 27 key-connectable /
// 464 preparing). 464 catalog entries embedded in-app
// so the smartphone AI connector screen matches the
// web counts offline. 452 entries are .preparing and
// can never be recorded as connected until device
// verification completes; 12 entries carry a trailing
// "|ok" (key-free public read verified on the web,
// account actions still preparing) and are .available.
// Format per line: id|name|mark|desc|category[|ok].
// Pruned by
// aurea-connectors-528-mobile-2026-12-27/prune_mobile.py;
// do not hand-edit.
import Foundation

extension AureaConnectCatalog {
    static let extraItems: [AureaConnectItem] =
        extraRaw.split(separator: "\n").compactMap { line in
            let p = line.split(
                separator: "|", omittingEmptySubsequences: false)
            guard p.count == 5 || p.count == 6
            else { return nil }
            return AureaConnectItem(
                id: String(p[0]), name: String(p[1]),
                mark: String(p[2]), desc: String(p[3]),
                category: String(p[4]),
                state: p.count == 6 && p[5] == "ok"
                    ? .available : .preparing,
                path: nil)
        }

    private static let extraRaw = """
xb1a88c4df1|東京メトロ|東|時刻表・運行情報・駅情報と連携（公式APIあり・準備中）|旅行・交通
xcccf3cb1fd|都営交通|都|時刻表・運行情報・駅情報と連携（公式APIあり・準備中）|旅行・交通
x7490240819|大阪メトロ|大|時刻表・運行情報・駅情報と連携（公式APIあり・準備中）|旅行・交通
x551d1cc923|IIJmio|I|料金・データ残量・契約情報と連携（公式経路確認中・準備中）|通信・携帯
xb85471ae97|LAPRAS|L|エンジニア経歴と求人提案を連携（公式経路確認中・準備中）|求人・転職・副業
xfa02d0773e|地理院地図|地|国土地理院の地図表示を連携（キー不要の公開読み取り・アカウント操作は準備中）|行政・公共|ok
x3cca282f23|e-Stat|e|政府統計データの取得を連携（公式APIあり・準備中）|行政・公共
x4af26436ae|Reddit|R|投稿・コメント・コミュニティ連携（公式APIあり・準備中）|SNS
xa45a799497|Pinterest|P|ピン・ボード・商品カタログ連携（公式APIあり・準備中）|SNS
xe8ea5fe2a6|Twitch|T|ライブ配信・チャット・視聴連携（公式APIあり・準備中）|動画配信
xf10ef44fc6|Vimeo|V|動画投稿・埋め込み・管理連携（公式APIあり・準備中）|動画配信
x6cd1c95845|Dailymotion|D|動画投稿・再生・収益連携（公式APIあり・準備中）|動画配信
x8720319e34|SoundCloud|S|楽曲投稿・再生・フォロー連携（公式APIあり・準備中）|音楽
xfcbb6c222e|Deezer|D|プレイリスト・再生履歴連携（公式APIあり・準備中）|音楽
xd404968ea9|Medium|M|記事投稿・フォロー・購読連携（公式APIあり・準備中）|メディア
xaf069f8fc0|Tumblr|T|投稿・フォロー・ブログ連携（公式APIあり・準備中）|SNS
xd8951096e3|Mastodon|M|投稿・フォロー・タイムライン連携（公式APIあり・準備中）|SNS
xdaf16c03e6|Bluesky|B|投稿・フォロー・フィード連携（キー不要の公開読み取り・アカウント操作は準備中）|SNS|ok
x8c5ec4edfe|Kick|K|ライブ配信・チャット連携（公式APIあり・準備中）|動画配信
xac0a18006d|eBay|e|出品・注文・在庫管理連携（公式APIあり・準備中）|EC
x181d9489c3|Etsy|E|ショップ出品・注文管理連携（公式APIあり・準備中）|EC
x1b0cfd6935|Best Buy|B|商品検索・価格・店舗在庫連携（公式APIあり・準備中）|EC
x1b5fd5919e|Mercado Libre|M|出品・注文・決済管理連携（公式APIあり・準備中）|EC
xacecf65d9d|Yelp|Y|店舗検索・口コミ情報連携（公式APIあり・準備中）|飲食・デリバリー
x559ef5544c|PayPal|P|決済・送金・請求連携（公式APIあり・準備中）|決済
x4d08ec5874|Stripe|S|決済・サブスク・請求連携（公式APIあり・準備中）|決済
x82810cb971|Square|S|店舗決済・注文・在庫連携（公式APIあり・準備中）|決済
x3515dc3dfe|Kraken|K|相場・取引・入出金連携（公式APIあり・準備中）|暗号資産取引所
xddba2c9277|Gemini|G|相場・取引・入出金連携（公式APIあり・準備中）|暗号資産取引所
x8ff48b5a73|Bitstamp|B|相場・取引・入出金連携（公式APIあり・準備中）|暗号資産取引所
x2a9a8510ad|Bitfinex|B|相場・取引・入出金連携（公式APIあり・準備中）|暗号資産取引所
xdc9ebaa8d4|KuCoin|K|相場・取引・入出金連携（公式APIあり・準備中）|暗号資産取引所
xba9c0b0c83|Gate.io|G|相場・取引・入出金連携（公式APIあり・準備中）|暗号資産取引所
x5a7d499550|MEXC|M|相場・取引・入出金連携（公式APIあり・準備中）|暗号資産取引所
xb1557d23fe|HTX|H|相場・取引・入出金連携（公式APIあり・準備中）|暗号資産取引所
x4e1efaac1c|Bitget|B|相場・取引・入出金連携（公式APIあり・準備中）|暗号資産取引所
x92087cafa9|Crypto.com|C|相場・取引・カード連携（公式APIあり・準備中）|暗号資産取引所
x5d1dc1cf57|Uphold|U|暗号資産・法定通貨の交換連携（公式APIあり・準備中）|暗号資産取引所
x1aa2f31ee7|Ledger|L|ハードウェアウォレット連携（公式APIあり・準備中）|暗号資産ウォレット
x12fa6221b5|Trezor|T|ハードウェアウォレット連携（公式APIあり・準備中）|暗号資産ウォレット
xae414e5985|Keplr|K|Cosmos系残高・送受信連携（公式APIあり・準備中）|暗号資産ウォレット
x8274d355a5|Zerion|Z|DeFi残高・ポートフォリオ連携（公式APIあり・準備中）|暗号資産ウォレット
x08b73ca0d7|Klarna|K|後払い決済・分割払い連携（公式APIあり・準備中）|決済
xcf9a329122|Affirm|A|分割払い決済・審査連携（公式APIあり・準備中）|決済
x1cf7af1e6a|Afterpay|A|後払い決済・分割払い連携（公式APIあり・準備中）|決済
x18fa48648e|Google Pay|G|決済・カード・送金連携（公式APIあり・準備中）|決済
x4ebc18247e|Steam|S|ゲーム購入・ライブラリ連携（公式APIあり・準備中）|ゲーム
x914788b160|Epic Games Store|E|ゲーム購入・ライブラリ連携（公式APIあり・準備中）|ゲーム
x288e674ac3|Xbox|X|実績・フレンド・ライブラリ連携（公式APIあり・準備中）|ゲーム
xd292a349f3|Battle.net|B|ゲーム購入・フレンド連携（公式APIあり・準備中）|ゲーム
x35d304ede0|GOG.com|G|ゲーム購入・ライブラリ連携（公式APIあり・準備中）|ゲーム
x9cda3ac633|itch.io|i|ゲーム販売・購入・配布連携（公式APIあり・準備中）|ゲーム
x51bb451ecc|Roblox|R|アバター・ゲーム・フレンド連携（公式APIあり・準備中）|ゲーム
x9e995bee1a|Riot Games|R|戦績・ランク・フレンド連携（公式APIあり・準備中）|ゲーム
xd4c74a7957|Supercell ID|S|ゲーム進行・フレンド連携（公式APIあり・準備中）|ゲーム
xcf88c6cb9e|Chess.com|C|対局・レーティング連携（キー不要の公開読み取り・アカウント操作は準備中）|ゲーム|ok
x03592ba9ca|Lichess|L|対局・レーティング連携（公式APIあり・準備中）|ゲーム
xf1416844b9|Minecraft|M|ワールド・スキン・サーバー連携（公式APIあり・準備中）|ゲーム
x1950c50c10|The New York Times|T|記事検索・購読連携（公式APIあり・準備中）|ニュース
xa1aa118a4b|The Guardian|T|記事検索・ニュース配信連携（公式APIあり・準備中）|ニュース
x57565de097|TechCrunch|T|テック記事・イベント連携（キー不要の公開読み取り・アカウント操作は準備中）|ニュース|ok
xc4714b30f3|Fitbit|F|歩数・睡眠・心拍データ連携（公式APIあり・準備中）|健康・フィットネス
xc13d939bc3|Strava|S|ランニング・サイクリング記録連携（公式APIあり・準備中）|健康・フィットネス
x08991236f2|Oura|O|睡眠・回復・心拍データ連携（公式APIあり・準備中）|健康・フィットネス
xa36503795d|WHOOP|W|回復・睡眠・負荷データ連携（公式APIあり・準備中）|健康・フィットネス
x2c65383a46|Withings|W|体重・血圧・睡眠データ連携（公式APIあり・準備中）|健康・フィットネス
xe796b3c159|edX|e|オンライン講座・修了証連携（公式APIあり・準備中）|教育
x5f4b3e9b1f|Salesforce|S|顧客・商談・営業活動と連携（公式APIあり・準備中）|CRM・営業
xad896bb8d0|HubSpot|H|顧客・商談・営業活動と連携（公式APIあり・準備中）|CRM・営業
x7f46742d38|Pipedrive|P|顧客・商談・営業活動と連携（公式APIあり・準備中）|CRM・営業
xba08f9bf88|Zoho CRM|Z|顧客・商談・営業活動と連携（公式APIあり・準備中）|CRM・営業
x90e3419951|Microsoft Dynamics 365 Sales|M|顧客・商談・営業活動と連携（公式APIあり・準備中）|CRM・営業
x3bc68bf4ad|SAP Sales Cloud|S|顧客・商談・営業活動と連携（公式APIあり・準備中）|CRM・営業
x2523613692|Oracle CX Sales|O|顧客・商談・営業活動と連携（公式APIあり・準備中）|CRM・営業
xb6eb43ada6|SugarCRM|S|顧客・商談・営業活動と連携（公式APIあり・準備中）|CRM・営業
xeaab11ebaf|Insightly|I|顧客・商談・営業活動と連携（公式APIあり・準備中）|CRM・営業
x392696b691|Copper|C|顧客・商談・営業活動と連携（公式APIあり・準備中）|CRM・営業
xbbfa773e5a|Close|C|顧客・商談・営業活動と連携（公式APIあり・準備中）|CRM・営業
xb939110a1e|Freshsales|F|顧客・商談・営業活動と連携（公式APIあり・準備中）|CRM・営業
xf37e10421d|monday Sales CRM|m|顧客・商談・営業活動と連携（公式APIあり・準備中）|CRM・営業
xea6b144121|Nimble|N|顧客・商談・営業活動と連携（公式APIあり・準備中）|CRM・営業
xeda8bc2427|Keap|K|顧客・商談・営業活動と連携（公式APIあり・準備中）|CRM・営業
x312644914c|Zendesk Sell|Z|顧客・商談・営業活動と連携（公式APIあり・準備中）|CRM・営業
x62c48f41aa|Capsule CRM|C|顧客・商談・営業活動と連携（公式APIあり・準備中）|CRM・営業
xac4792cfd4|Streak|S|顧客・商談・営業活動と連携（公式APIあり・準備中）|CRM・営業
x44fa4628d8|Folk|F|顧客・商談・営業活動と連携（公式APIあり・準備中）|CRM・営業
xacf64504d7|Attio|A|顧客・商談・営業活動と連携（公式APIあり・準備中）|CRM・営業
x573ba1fa2d|Mazrica Sales|M|顧客・商談・営業活動と連携（公式APIあり・準備中）|CRM・営業
xf01eaf131a|Senses|S|顧客・商談・営業活動と連携（公式APIあり・準備中）|CRM・営業
x8ca4b4d74e|GENIEE SFA/CRM|G|顧客・商談・営業活動と連携（公式APIあり・準備中）|CRM・営業
xaf7899241a|Mailchimp|M|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
xbf18489f1f|Klaviyo|K|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
x9131f1cf66|Braze|B|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
x08ca6a3da9|Iterable|I|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
xc197ff0ae0|Customer.io|C|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
x4fbef9bd60|SendGrid|S|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
x16066075c5|Mailgun|M|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
x0dba1ac573|Constant Contact|C|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
x3d28f7c2b3|Campaign Monitor|C|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
xe81c99fb9f|GetResponse|G|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
x91bf6f557e|Kit|K|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
x02ec81e8f5|ActiveCampaign|A|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
x8d0b80bf56|Adobe Marketo Engage|A|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
x28c937424a|Salesforce Account Engagement|S|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
x283da44ada|Oracle Eloqua|O|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
x14076a7d38|Google Ads|G|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
x54a00eaa94|Meta Ads|M|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
xa3d8e4825d|TikTok Ads Manager|T|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
xbcd327d172|LinkedIn Campaign Manager|L|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
x83e4a1797a|Yahoo!広告|Y|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
xbe7b6a2224|LINE公式アカウント|L|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
xeb58085a4b|Hootsuite|H|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
x2be5f64b36|Buffer|B|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
x96cec48e2a|Sprout Social|S|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
x56e2f5d363|Later|L|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
x52a4445aeb|Brandwatch|B|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
x5125802181|Mention|M|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
x8d45c306a1|Agorapulse|A|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
x83e1511863|KARTE|K|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
x14fa1d08c6|Repro|R|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
x69233ab22d|Benchmark Email|B|配信・広告・SNS運用データと連携（公式APIあり・準備中）|マーケティング・広告・SNS運用
xf4e6ab2330|Zendesk Support|Z|問い合わせ・チケット・対応履歴と連携（公式APIあり・準備中）|サポート・ヘルプデスク
xac33c6c246|Freshdesk|F|問い合わせ・チケット・対応履歴と連携（公式APIあり・準備中）|サポート・ヘルプデスク
x978a1b1ce2|Intercom|I|問い合わせ・チケット・対応履歴と連携（公式APIあり・準備中）|サポート・ヘルプデスク
xd3e8e83797|Help Scout|H|問い合わせ・チケット・対応履歴と連携（公式APIあり・準備中）|サポート・ヘルプデスク
xdd19f98875|Front|F|問い合わせ・チケット・対応履歴と連携（公式APIあり・準備中）|サポート・ヘルプデスク
x0779c8f8cf|Gorgias|G|問い合わせ・チケット・対応履歴と連携（公式APIあり・準備中）|サポート・ヘルプデスク
x6a7346d316|LiveAgent|L|問い合わせ・チケット・対応履歴と連携（公式APIあり・準備中）|サポート・ヘルプデスク
x38a0ae8795|Zoho Desk|Z|問い合わせ・チケット・対応履歴と連携（公式APIあり・準備中）|サポート・ヘルプデスク
x67dd51e64c|Salesforce Service Cloud|S|問い合わせ・チケット・対応履歴と連携（公式APIあり・準備中）|サポート・ヘルプデスク
x071f90bb93|Jira Service Management|J|問い合わせ・チケット・対応履歴と連携（公式APIあり・準備中）|サポート・ヘルプデスク
x1bc9debee4|HappyFox|H|問い合わせ・チケット・対応履歴と連携（公式APIあり・準備中）|サポート・ヘルプデスク
x69fa744695|Crisp|C|問い合わせ・チケット・対応履歴と連携（公式APIあり・準備中）|サポート・ヘルプデスク
x47920bf89d|Kustomer|K|問い合わせ・チケット・対応履歴と連携（公式APIあり・準備中）|サポート・ヘルプデスク
x625122c4c0|チャネルトーク|チ|問い合わせ・チケット・対応履歴と連携（公式APIあり・準備中）|サポート・ヘルプデスク
x23dd4dbfcd|Re:lation|R|問い合わせ・チケット・対応履歴と連携（公式APIあり・準備中）|サポート・ヘルプデスク
x4876f7b9e7|Drift|D|問い合わせ・チケット・対応履歴と連携（公式APIあり・準備中）|サポート・ヘルプデスク
x768d1ae8ee|SupportBee|S|問い合わせ・チケット・対応履歴と連携（公式APIあり・準備中）|サポート・ヘルプデスク
xbf267a6993|Kayako|K|問い合わせ・チケット・対応履歴と連携（公式APIあり・準備中）|サポート・ヘルプデスク
xae519dbaec|SAP SuccessFactors|S|人事・勤怠・採用データと連携（公式APIあり・準備中）|HR・勤怠・採用
x928ef41f7f|Oracle HCM Cloud|O|人事・勤怠・採用データと連携（公式APIあり・準備中）|HR・勤怠・採用
x9637e93d05|BambooHR|B|人事・勤怠・採用データと連携（公式APIあり・準備中）|HR・勤怠・採用
x0f244bef23|Deel|D|人事・勤怠・採用データと連携（公式APIあり・準備中）|HR・勤怠・採用
xc21ab34592|Personio|P|人事・勤怠・採用データと連携（公式APIあり・準備中）|HR・勤怠・採用
xf5b30142b8|HiBob|H|人事・勤怠・採用データと連携（公式APIあり・準備中）|HR・勤怠・採用
x03f923bd0d|Lattice|L|人事・勤怠・採用データと連携（公式APIあり・準備中）|HR・勤怠・採用
xcec295b913|Culture Amp|C|人事・勤怠・採用データと連携（公式APIあり・準備中）|HR・勤怠・採用
xc1286dff8e|Greenhouse|G|人事・勤怠・採用データと連携（公式APIあり・準備中）|HR・勤怠・採用
x94243f70f0|Lever|L|人事・勤怠・採用データと連携（公式APIあり・準備中）|HR・勤怠・採用
xabfcafb5d0|Workable|W|人事・勤怠・採用データと連携（公式APIあり・準備中）|HR・勤怠・採用
x47377161ec|SmartRecruiters|S|人事・勤怠・採用データと連携（公式APIあり・準備中）|HR・勤怠・採用
x43b2df2c45|Ashby|A|人事・勤怠・採用データと連携（公式APIあり・準備中）|HR・勤怠・採用
x95d105b68e|SmartHR|S|人事・勤怠・採用データと連携（公式APIあり・準備中）|HR・勤怠・採用
x40a714ef09|HRMOS|H|人事・勤怠・採用データと連携（公式APIあり・準備中）|HR・勤怠・採用
x165bf00dc0|HERP Hire|H|人事・勤怠・採用データと連携（公式APIあり・準備中）|HR・勤怠・採用
x69e3589d2e|KING OF TIME|K|人事・勤怠・採用データと連携（公式APIあり・準備中）|HR・勤怠・採用
x2638dfff9a|AKASHI|A|人事・勤怠・採用データと連携（公式APIあり・準備中）|HR・勤怠・採用
x1796091579|カオナビ|カ|人事・勤怠・採用データと連携（公式APIあり・準備中）|HR・勤怠・採用
xa64fa3d2fe|TeamSpirit|T|人事・勤怠・採用データと連携（公式APIあり・準備中）|HR・勤怠・採用
x26dda5cf3d|QuickBooks Online|Q|会計・請求・経費・給与データと連携（公式APIあり・準備中）|会計・請求・経費・給与
x0bef840ac2|Xero|X|会計・請求・経費・給与データと連携（公式APIあり・準備中）|会計・請求・経費・給与
xb8ebdd6574|Sage Accounting|S|会計・請求・経費・給与データと連携（公式APIあり・準備中）|会計・請求・経費・給与
x288721bde0|Zoho Books|Z|会計・請求・経費・給与データと連携（公式APIあり・準備中）|会計・請求・経費・給与
x052411b961|FreshBooks|F|会計・請求・経費・給与データと連携（公式APIあり・準備中）|会計・請求・経費・給与
xfd66898490|BILL|B|会計・請求・経費・給与データと連携（公式APIあり・準備中）|会計・請求・経費・給与
x96eea79bd1|Ramp|R|会計・請求・経費・給与データと連携（公式APIあり・準備中）|会計・請求・経費・給与
x568327b94b|Brex|B|会計・請求・経費・給与データと連携（公式APIあり・準備中）|会計・請求・経費・給与
x33b2d6e00c|Expensify|E|会計・請求・経費・給与データと連携（公式APIあり・準備中）|会計・請求・経費・給与
x686b92caf8|SAP Concur|S|会計・請求・経費・給与データと連携（公式APIあり・準備中）|会計・請求・経費・給与
xaea1275b25|Rydoo|R|会計・請求・経費・給与データと連携（公式APIあり・準備中）|会計・請求・経費・給与
x43f17de53e|弥生会計オンライン|弥|会計・請求・経費・給与データと連携（公式APIあり・準備中）|会計・請求・経費・給与
x1680ec1b3b|TOKIUM|T|会計・請求・経費・給与データと連携（公式APIあり・準備中）|会計・請求・経費・給与
x04e8c333f6|バクラク請求書|バ|会計・請求・経費・給与データと連携（公式APIあり・準備中）|会計・請求・経費・給与
xf41d488aac|バクラク経費精算|バ|会計・請求・経費・給与データと連携（公式APIあり・準備中）|会計・請求・経費・給与
x03cc35fda4|invox受取請求書|i|会計・請求・経費・給与データと連携（公式APIあり・準備中）|会計・請求・経費・給与
x3c52c9d24d|ジョブカン会計|ジ|会計・請求・経費・給与データと連携（公式APIあり・準備中）|会計・請求・経費・給与
x6658faa378|ジョブカン給与計算|ジ|会計・請求・経費・給与データと連携（公式APIあり・準備中）|会計・請求・経費・給与
x6e8c375a0d|Misoca|M|会計・請求・経費・給与データと連携（公式APIあり・準備中）|会計・請求・経費・給与
x4bd06e67a1|請求管理ロボ|請|会計・請求・経費・給与データと連携（公式APIあり・準備中）|会計・請求・経費・給与
x409f352731|Asana|A|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
x529d4b6891|Trello|T|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
xab29046dd6|monday Work Management|m|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
x2e082fd28a|ClickUp|C|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
x4f7955360c|Wrike|W|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
xf5443b3881|Smartsheet|S|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
x43d6232212|Basecamp|B|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
xd1f2c905b6|Teamwork|T|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
xcf122fbfd7|Airtable|A|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
x9a4760902a|Coda|C|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
xbaf5fd2cf3|Confluence|C|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
xb1eecd4cb2|Jira Software|J|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
xaf502f2b37|Linear|L|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
xe2012dea31|Shortcut|S|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
xe04215f3da|Productboard|P|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
x4f7add5021|Miro|M|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
x9f7e3a9656|Mural|M|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
x5535054229|FigJam|F|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
x38341dfbbc|Lucidchart|L|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
x2be02b419d|Microsoft Teams|M|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
x4b591c6aa2|Webex|W|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
xe934e4c8cd|GoTo Meeting|G|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
x956df66aa2|Whereby|W|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
x0d7a676ca0|Calendly|C|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
x1f02e50d51|kintone|k|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
x1fe3af46d3|Backlog|B|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
x357ac817a5|Jooto|J|タスク・文書・会議・予定と連携（公式APIあり・準備中）|プロジェクト管理・ドキュメント・会議
x2ec24a3cee|Shopify|S|商品・注文・在庫・POSデータと連携（公式APIあり・準備中）|EC構築・店舗運営
x8ebf711612|WooCommerce|W|商品・注文・在庫・POSデータと連携（公式APIあり・準備中）|EC構築・店舗運営
xfbf0fad810|Adobe Commerce|A|商品・注文・在庫・POSデータと連携（公式APIあり・準備中）|EC構築・店舗運営
x59314abf19|BigCommerce|B|商品・注文・在庫・POSデータと連携（公式APIあり・準備中）|EC構築・店舗運営
xef15eb629c|Wix|W|商品・注文・在庫・POSデータと連携（公式APIあり・準備中）|EC構築・店舗運営
x610f0664cf|Squarespace|S|商品・注文・在庫・POSデータと連携（公式APIあり・準備中）|EC構築・店舗運営
xa3b357a3e3|BASE|B|商品・注文・在庫・POSデータと連携（公式APIあり・準備中）|EC構築・店舗運営
x8406f68746|STORES|S|商品・注文・在庫・POSデータと連携（公式APIあり・準備中）|EC構築・店舗運営
xc4c3a9c9cd|カラーミーショップ|カ|商品・注文・在庫・POSデータと連携（公式APIあり・準備中）|EC構築・店舗運営
x70509d35bd|MakeShop|M|商品・注文・在庫・POSデータと連携（公式APIあり・準備中）|EC構築・店舗運営
x6dbcd7a70f|Ecwid|E|商品・注文・在庫・POSデータと連携（公式APIあり・準備中）|EC構築・店舗運営
xad45a1cb1f|スマレジ|ス|商品・注文・在庫・POSデータと連携（公式APIあり・準備中）|EC構築・店舗運営
x73b1fbe758|ユビレジ|ユ|商品・注文・在庫・POSデータと連携（公式APIあり・準備中）|EC構築・店舗運営
x98d391f3ea|Clover|C|商品・注文・在庫・POSデータと連携（公式APIあり・準備中）|EC構築・店舗運営
x3babbd03de|Toast|T|商品・注文・在庫・POSデータと連携（公式APIあり・準備中）|EC構築・店舗運営
xf559c3bb62|Lightspeed Retail|L|商品・注文・在庫・POSデータと連携（公式APIあり・準備中）|EC構築・店舗運営
x5271b5f646|futureshop|f|商品・注文・在庫・POSデータと連携（公式APIあり・準備中）|EC構築・店舗運営
x85d22d18f8|TableCheck|T|予約・来店・店舗スケジュールと連携（公式APIあり・準備中）|予約・店舗
xb19cc657fb|Square Appointments|S|予約・来店・店舗スケジュールと連携（公式APIあり・準備中）|予約・店舗
xaee0f8d6a3|Acuity Scheduling|A|予約・来店・店舗スケジュールと連携（公式APIあり・準備中）|予約・店舗
x376eb265c0|SimplyBook.me|S|予約・来店・店舗スケジュールと連携（公式APIあり・準備中）|予約・店舗
x7dc203831c|トレタ|ト|予約・来店・店舗スケジュールと連携（公式APIあり・準備中）|予約・店舗
xbb6d7e5230|Tableau|T|指標・ダッシュボード・行動データと連携（公式APIあり・準備中）|分析・BI
x5bb2e5ec91|Microsoft Power BI|M|指標・ダッシュボード・行動データと連携（公式APIあり・準備中）|分析・BI
x7371b7379f|Looker|L|指標・ダッシュボード・行動データと連携（公式APIあり・準備中）|分析・BI
xa90a4c61b0|Domo|D|指標・ダッシュボード・行動データと連携（公式APIあり・準備中）|分析・BI
x7ab70f65aa|Sisense|S|指標・ダッシュボード・行動データと連携（公式APIあり・準備中）|分析・BI
x14471c2ef4|Qlik Sense|Q|指標・ダッシュボード・行動データと連携（公式APIあり・準備中）|分析・BI
x8f14f1c4e1|ThoughtSpot|T|指標・ダッシュボード・行動データと連携（公式APIあり・準備中）|分析・BI
x15b948e105|Amplitude|A|指標・ダッシュボード・行動データと連携（公式APIあり・準備中）|分析・BI
xa932c04f1f|Mixpanel|M|指標・ダッシュボード・行動データと連携（公式APIあり・準備中）|分析・BI
x977169a2f5|Heap|H|指標・ダッシュボード・行動データと連携（公式APIあり・準備中）|分析・BI
xcc7d6c8115|Hotjar|H|指標・ダッシュボード・行動データと連携（公式APIあり・準備中）|分析・BI
x04c04dfd51|Google Analytics|G|指標・ダッシュボード・行動データと連携（公式APIあり・準備中）|分析・BI
xf27eda0d1a|Okta|O|認証・端末・セキュリティ状態と連携（公式APIあり・準備中）|セキュリティ
x7b9b186394|Auth0|A|認証・端末・セキュリティ状態と連携（公式APIあり・準備中）|セキュリティ
x95eb4c2821|OneLogin|O|認証・端末・セキュリティ状態と連携（公式APIあり・準備中）|セキュリティ
xdf3d3e9712|Duo Security|D|認証・端末・セキュリティ状態と連携（公式APIあり・準備中）|セキュリティ
x923e6cbbfd|1Password Business|1|認証・端末・セキュリティ状態と連携（公式APIあり・準備中）|セキュリティ
x4665cc8996|Bitwarden|B|認証・端末・セキュリティ状態と連携（公式APIあり・準備中）|セキュリティ
x4260616816|CrowdStrike Falcon|C|認証・端末・セキュリティ状態と連携（公式APIあり・準備中）|セキュリティ
xaa14d93786|SentinelOne|S|認証・端末・セキュリティ状態と連携（公式APIあり・準備中）|セキュリティ
xa3d56fbaf4|Zscaler|Z|認証・端末・セキュリティ状態と連携（公式APIあり・準備中）|セキュリティ
xa4eda3b22b|Vanta|V|認証・端末・セキュリティ状態と連携（公式APIあり・準備中）|セキュリティ
x5699645ea8|Zapier|Z|ワークフロー自動化とアプリ連携（公式APIあり・準備中）|自動化・連携プラットフォーム
xa94431ee22|Make|M|ワークフロー自動化とアプリ連携（公式APIあり・準備中）|自動化・連携プラットフォーム
xef8f9f5d3f|Workato|W|ワークフロー自動化とアプリ連携（公式APIあり・準備中）|自動化・連携プラットフォーム
xd50452dfbe|Tray.ai|T|ワークフロー自動化とアプリ連携（公式APIあり・準備中）|自動化・連携プラットフォーム
x3c82f05cae|Microsoft Power Automate|M|ワークフロー自動化とアプリ連携（公式APIあり・準備中）|自動化・連携プラットフォーム
x7ce8a0863e|IFTTT|I|ワークフロー自動化とアプリ連携（公式APIあり・準備中）|自動化・連携プラットフォーム
xb69a8d8e93|n8n|n|ワークフロー自動化とアプリ連携（公式APIあり・準備中）|自動化・連携プラットフォーム
xf3d824103a|Pipedream|P|ワークフロー自動化とアプリ連携（公式APIあり・準備中）|自動化・連携プラットフォーム
xa17e774ae1|Integrately|I|ワークフロー自動化とアプリ連携（公式APIあり・準備中）|自動化・連携プラットフォーム
xf13b27d7be|Yoom|Y|ワークフロー自動化とアプリ連携（公式APIあり・準備中）|自動化・連携プラットフォーム
xaa08ee1815|Amazon EC2|A|仮想サーバーを作成・管理（公式APIあり・準備中）|クラウド/AWS
x7b11a42340|Amazon S3|A|オブジェクトストレージを操作（公式APIあり・準備中）|クラウド/AWS
x0b7a6b9bc5|AWS Lambda|A|サーバーレス関数を実行（公式APIあり・準備中）|クラウド/AWS
x49524aa56e|Amazon RDS|A|マネージドDBを管理（公式APIあり・準備中）|クラウド/AWS
x54863632d1|Amazon DynamoDB|A|NoSQLテーブルを操作（公式APIあり・準備中）|クラウド/AWS
x921f7c7009|Amazon CloudFront|A|CDN配信を設定・管理（公式APIあり・準備中）|クラウド/AWS
x0c16f93c12|Amazon Route 53|A|DNSレコードを管理（公式APIあり・準備中）|クラウド/AWS
xd2d2d3568b|Amazon ECS|A|コンテナをデプロイ・管理（公式APIあり・準備中）|クラウド/AWS
x817fe35201|Amazon EKS|A|Kubernetesを運用・管理（公式APIあり・準備中）|クラウド/AWS
xdbc1bcaf94|Amazon SNS|A|通知トピックへ配信（公式APIあり・準備中）|クラウド/AWS
xdc4a2c61a5|Amazon SQS|A|メッセージキューを操作（公式APIあり・準備中）|クラウド/AWS
x4e0edde019|Amazon SES|A|メールを送信・管理（公式APIあり・準備中）|クラウド/AWS
xeeac5ed1e1|Amazon Redshift|A|データウェアハウスを照会（公式APIあり・準備中）|クラウド/AWS
x5f2af888b0|Amazon OpenSearch Service|A|検索・分析基盤を操作（公式APIあり・準備中）|クラウド/AWS
x271419c9c6|AWS IAM|A|ユーザーと権限を管理（公式APIあり・準備中）|クラウド/AWS
x9dae94b56d|Amazon CloudWatch|A|メトリクスとログを監視（公式APIあり・準備中）|クラウド/AWS
x21762b2ace|Amazon Bedrock|A|生成AIモデルを呼び出し（公式APIあり・準備中）|クラウド/AWS
xee9efa1dab|Amazon SageMaker|A|機械学習モデルを構築・運用（公式APIあり・準備中）|クラウド/AWS
x6a7272ca66|Amazon Rekognition|A|画像・動画を解析（公式APIあり・準備中）|クラウド/AWS
x9ada411df0|Amazon Polly|A|テキストを音声へ変換（公式APIあり・準備中）|クラウド/AWS
x569a0eaa60|Amazon Transcribe|A|音声をテキストへ変換（公式APIあり・準備中）|クラウド/AWS
x567ac15035|Amazon Translate|A|テキストを多言語翻訳（公式APIあり・準備中）|クラウド/AWS
xd5552aa3d3|Amazon Cognito|A|ユーザー認証を実装（公式APIあり・準備中）|クラウド/AWS
x06f1e23803|Amazon EventBridge|A|イベント連携を構築（公式APIあり・準備中）|クラウド/AWS
xdc5790dd12|Azure Virtual Machines|A|仮想マシンを作成・管理（公式APIあり・準備中）|クラウド/Azure
xe57bf7674d|Azure App Service|A|Webアプリをデプロイ（公式APIあり・準備中）|クラウド/Azure
x41f40f58a6|Azure Functions|A|サーバーレス関数を実行（公式APIあり・準備中）|クラウド/Azure
x32c53839a3|Azure Blob Storage|A|オブジェクトを保存・取得（公式APIあり・準備中）|クラウド/Azure
x52ddbffb6c|Azure SQL Database|A|SQLデータベースを管理（公式APIあり・準備中）|クラウド/Azure
xbd3ce15a6b|Azure Cosmos DB|A|分散NoSQLを操作（公式APIあり・準備中）|クラウド/Azure
x8a7717123a|Azure Kubernetes Service|A|Kubernetesを運用・管理（公式APIあり・準備中）|クラウド/Azure
x3909b5bb79|Azure DevOps|A|CI/CDと作業管理を連携（公式APIあり・準備中）|クラウド/Azure
x7dd44a3ac9|Azure Monitor|A|メトリクスとログを監視（公式APIあり・準備中）|クラウド/Azure
x2dec4dcad8|Azure OpenAI Service|A|生成AIモデルを呼び出し（公式APIあり・準備中）|クラウド/Azure
xf85a32577d|Azure AI Speech|A|音声認識・合成を実行（公式APIあり・準備中）|クラウド/Azure
xa551b4e654|Azure AI Vision|A|画像を解析・認識（公式APIあり・準備中）|クラウド/Azure
x0543228fe8|Azure AI Translator|A|テキストを多言語翻訳（公式APIあり・準備中）|クラウド/Azure
x5ee69e5707|Azure Machine Learning|A|MLモデルを構築・運用（公式APIあり・準備中）|クラウド/Azure
x9bfa003f2e|Azure Event Hubs|A|イベントストリームを受信（公式APIあり・準備中）|クラウド/Azure
x735697cd38|Microsoft Entra ID|M|IDとアクセスを管理（公式APIあり・準備中）|クラウド/Azure
xd1f877ebab|Google Compute Engine|G|仮想マシンを作成・管理（公式APIあり・準備中）|クラウド/GCP
xb595ff97ac|Google Kubernetes Engine|G|Kubernetesを運用・管理（公式APIあり・準備中）|クラウド/GCP
xc0c4f4b1ef|Google Cloud Run|G|コンテナをデプロイ・実行（公式APIあり・準備中）|クラウド/GCP
x082b8894c8|Google Cloud Functions|G|サーバーレス関数を実行（公式APIあり・準備中）|クラウド/GCP
xeb9df2d051|Google Cloud Storage|G|オブジェクトを保存・取得（公式APIあり・準備中）|クラウド/GCP
xd1bdeb66da|BigQuery|B|大規模データをSQL分析（公式APIあり・準備中）|クラウド/GCP
xb332f7cbb4|Google Cloud SQL|G|マネージドDBを管理（公式APIあり・準備中）|クラウド/GCP
x11d6f3c3ba|Google Cloud Spanner|G|分散SQLを操作（公式APIあり・準備中）|クラウド/GCP
xdd5f9f3f4d|Cloud Firestore|C|ドキュメントDBを操作（公式APIあり・準備中）|クラウド/GCP
x8b75e5609a|Google Cloud Pub/Sub|G|メッセージを配信・購読（公式APIあり・準備中）|クラウド/GCP
x02dbf58ef7|Vertex AI|V|生成AI・MLモデルを運用（公式APIあり・準備中）|クラウド/GCP
x800bde2136|Google Cloud Vision API|G|画像を解析・認識（公式APIあり・準備中）|クラウド/GCP
xb8c9edff91|Google Cloud Speech-to-Text|G|音声をテキストへ変換（公式APIあり・準備中）|クラウド/GCP
x8f6cdcc2e0|Google Cloud Text-to-Speech|G|テキストを音声へ変換（公式APIあり・準備中）|クラウド/GCP
x425682761e|Google Cloud Translation|G|テキストを多言語翻訳（公式APIあり・準備中）|クラウド/GCP
xafe5fa2994|Google Cloud Monitoring|G|メトリクスを監視・通知（公式APIあり・準備中）|クラウド/GCP
x9ed3183e85|DigitalOcean|D|クラウド資源を作成・管理（公式APIあり・準備中）|クラウド/ホスティング
xa6c36832ad|Akamai Cloud|A|仮想サーバーを作成・管理（公式APIあり・準備中）|クラウド/ホスティング
x0c90797619|Vultr|V|クラウドサーバーを管理（公式APIあり・準備中）|クラウド/ホスティング
xe67bd3f2a1|Hetzner Cloud|H|仮想サーバーを作成・管理（公式APIあり・準備中）|クラウド/ホスティング
x6c029694ff|OVHcloud|O|クラウド資源を作成・管理（公式APIあり・準備中）|クラウド/ホスティング
x93753141ad|Oracle Cloud Infrastructure|O|クラウド資源を作成・管理（公式APIあり・準備中）|クラウド/ホスティング
x241580eb60|IBM Cloud|I|クラウド資源を作成・管理（公式APIあり・準備中）|クラウド/ホスティング
xe69cb77ef6|Alibaba Cloud|A|クラウド資源を作成・管理（公式APIあり・準備中）|クラウド/ホスティング
xe7ce8d0551|Cloudflare Workers|C|エッジ関数をデプロイ（公式APIあり・準備中）|クラウド/ホスティング
x4a7b27e96b|Vercel|V|Webアプリをデプロイ・管理（公式APIあり・準備中）|クラウド/ホスティング
x1bd711a21d|Netlify|N|サイトをデプロイ・管理（公式APIあり・準備中）|クラウド/ホスティング
xb2e402b4da|Render|R|アプリとDBをデプロイ（公式APIあり・準備中）|クラウド/ホスティング
x9a216c9af6|OpenAI API|O|生成AIモデルを呼び出し（公式APIあり・準備中）|AIモデルAPI
xcec3430ba3|Anthropic API|A|Claudeモデルを呼び出し（公式APIあり・準備中）|AIモデルAPI
xc879d83212|Mistral AI|M|生成AIモデルを呼び出し（公式APIあり・準備中）|AIモデルAPI
xbdb257ece1|Cohere|C|生成AIと埋め込みを利用（公式APIあり・準備中）|AIモデルAPI
x0e589b37bb|xAI API|x|Grokモデルを呼び出し（公式APIあり・準備中）|AIモデルAPI
xcdc0b1cb06|DeepSeek API|D|生成AIモデルを呼び出し（公式APIあり・準備中）|AIモデルAPI
x1ffc3ed89d|Groq API|G|高速推論モデルを呼び出し（公式APIあり・準備中）|AIモデルAPI
x1623de677d|Together AI|T|オープン系モデルを推論（公式APIあり・準備中）|AIモデルAPI
x16462c5c97|Replicate|R|AIモデルを実行・管理（公式APIあり・準備中）|AIモデルAPI
xdba5b9c080|Hugging Face Inference API|H|公開モデルを推論実行（公式APIあり・準備中）|AIモデルAPI
xc75765c292|Fireworks AI|F|生成AIモデルを高速推論（公式APIあり・準備中）|AIモデルAPI
xda8c6c8e70|Perplexity API|P|検索付きAI回答を取得（公式APIあり・準備中）|AIモデルAPI
xfc64b48ce7|ElevenLabs|E|高品質な音声を合成（公式APIあり・準備中）|AI音声API
xb71f5520c4|AssemblyAI|A|音声を文字起こし・解析（公式APIあり・準備中）|AI音声API
x7608542fa7|Deepgram|D|音声認識・合成を実行（公式APIあり・準備中）|AI音声API
x61e9d83cef|Speechmatics|S|音声を文字起こし・翻訳（公式APIあり・準備中）|AI音声API
xdace9ed0e3|Rev AI|R|音声を文字起こし（公式APIあり・準備中）|AI音声API
x2205e3da3e|Runway API|R|動画・画像を生成・編集（公式APIあり・準備中）|AI画像・動画API
xa5d30a4fab|Stability AI API|S|画像を生成・編集（公式APIあり・準備中）|AI画像・動画API
x53bf3204be|Leonardo.Ai API|L|画像を生成・管理（公式APIあり・準備中）|AI画像・動画API
x73c1327e0e|Ideogram API|I|文字入り画像を生成（公式APIあり・準備中）|AI画像・動画API
x5c0bd7b956|fal.ai|f|生成AIモデルを高速実行（公式APIあり・準備中）|AI画像・動画API
x9f31b07427|Luma AI API|L|動画を生成・編集（公式APIあり・準備中）|AI画像・動画API
xb42cd888c8|Synthesia API|S|アバター動画を生成（公式APIあり・準備中）|AI画像・動画API
xbd37eebb66|HeyGen API|H|アバター動画を生成・翻訳（公式APIあり・準備中）|AI画像・動画API
x0e1c91af7f|D-ID API|D|話すアバター動画を生成（公式APIあり・準備中）|AI画像・動画API
x4a87ec7986|DeepL API|D|高精度な機械翻訳を実行（公式APIあり・準備中）|翻訳API
xd33b4ba313|Supabase|S|DB・認証・ストレージを連携（公式APIあり・準備中）|データベース・BaaS
xaa234fb61d|Firebase|F|アプリ基盤サービスを連携（公式APIあり・準備中）|データベース・BaaS
x16666385ac|MongoDB Atlas|M|クラウドDBを管理・照会（公式APIあり・準備中）|データベース・BaaS
x1a9a5b97b4|PlanetScale|P|MySQL互換DBを管理（公式APIあり・準備中）|データベース・BaaS
x00706b5e9e|Neon|N|サーバーレスPostgresを操作（公式APIあり・準備中）|データベース・BaaS
x67dc6c89b2|Turso|T|分散SQLiteを操作（公式APIあり・準備中）|データベース・BaaS
x0986dca4d9|Upstash|U|Redis・Kafka等を操作（公式APIあり・準備中）|データベース・BaaS
x2e8c802358|Redis Cloud|R|マネージドRedisを管理（公式APIあり・準備中）|データベース・BaaS
xb706c756a4|CockroachDB Cloud|C|分散SQLを管理・照会（公式APIあり・準備中）|データベース・BaaS
x81af4de1d2|Appwrite|A|認証・DB・ストレージを連携（公式APIあり・準備中）|データベース・BaaS
xa6e3e24822|Convex|C|リアルタイムDBを操作（公式APIあり・準備中）|データベース・BaaS
xa31be7a0fd|Airtable API|A|表形式データを読み書き（公式APIあり・準備中）|CMS・データ管理
x71a15969cb|Contentful|C|ヘッドレスCMSを操作（公式APIあり・準備中）|CMS・データ管理
x753f86089a|Sanity|S|コンテンツデータを読み書き（公式APIあり・準備中）|CMS・データ管理
x8a11f27725|Strapi|S|ヘッドレスCMSを操作（公式APIあり・準備中）|CMS・データ管理
x8163f47e60|Directus|D|データ基盤をAPI化（公式APIあり・準備中）|CMS・データ管理
x89747fe070|Clerk|C|ユーザー認証を実装・管理（公式APIあり・準備中）|認証
xbdce452e4d|WorkOS|W|SSO等の企業認証を実装（公式APIあり・準備中）|認証
x33b77b2772|Stytch|S|パスワードレス認証を実装（公式APIあり・準備中）|認証
x4f43cdba41|FusionAuth|F|ユーザー認証を実装・管理（公式APIあり・準備中）|認証
x10f3d524ba|Keycloak|K|ID・アクセス管理を連携（公式APIあり・準備中）|認証
x5cebeb62d8|Descope|D|認証フローを実装・管理（公式APIあり・準備中）|認証
xb10b5da7ad|Privy|P|ウォレット・認証を実装（公式APIあり・準備中）|認証
x49c2c721a8|Adyen|A|グローバル決済を処理（公式APIあり・準備中）|決済API
x424e8d6a4b|Checkout.com|C|オンライン決済を処理（公式APIあり・準備中）|決済API
x75c835848d|Braintree|B|カード・PayPal決済を処理（公式APIあり・準備中）|決済API
xa3ccb33027|Razorpay|R|決済・送金を処理（公式APIあり・準備中）|決済API
x61ba4d9e12|Paddle|P|ソフトウェア販売・請求を管理（公式APIあり・準備中）|決済API
xe4555927ec|Lemon Squeezy|L|デジタル商品販売を管理（公式APIあり・準備中）|決済API
xc16695916b|PAY.JP|P|カード決済を処理・管理（公式APIあり・準備中）|決済API
x86cacd3c9a|Postmark|P|トランザクションメールを送信（公式APIあり・準備中）|メール・SMS送信
x0f4f469452|Resend|R|開発者向けメールを送信（公式APIあり・準備中）|メール・SMS送信
x953661f001|Brevo|B|メール・SMS配信を管理（公式APIあり・準備中）|メール・SMS送信
x26dbb083ad|Twilio|T|SMS・音声通話を送信（公式APIあり・準備中）|メール・SMS送信
xbbf172c0b9|Vonage|V|SMS・音声・動画を連携（公式APIあり・準備中）|メール・SMS送信
xfe7e2953e9|Bird|B|SMS・メール等の配信を管理（公式APIあり・準備中）|メール・SMS送信
x38bc59ce13|Plivo|P|SMS・音声通話を送信（公式APIあり・準備中）|メール・SMS送信
x6dfd9b2202|Telnyx|T|SMS・音声・番号を管理（公式APIあり・準備中）|メール・SMS送信
x88d3679a9c|Sinch|S|SMS・音声配信を管理（公式APIあり・準備中）|メール・SMS送信
xd983e02e49|Mapbox|M|地図・経路・位置検索を利用（公式APIあり・準備中）|地図・位置情報
x0d8435a6a9|TomTom Maps API|T|地図・交通・経路を利用（公式APIあり・準備中）|地図・位置情報
xbe240ee56b|MapTiler|M|地図タイル・位置検索を利用（公式APIあり・準備中）|地図・位置情報
x5a2747c8d7|Geoapify|G|地図・住所検索を利用（公式APIあり・準備中）|地図・位置情報
x9ce92cff78|LocationIQ|L|住所と座標を相互変換（公式APIあり・準備中）|地図・位置情報
x82f33717e8|ipinfo|i|IPアドレスの位置情報を取得（公式APIあり・準備中）|地図・位置情報
xeea468f78a|OpenWeatherMap|O|天気・予報データを取得（公式APIあり・準備中）|データAPI/天気
x03f3cee765|WeatherAPI.com|W|天気・予報データを取得（公式APIあり・準備中）|データAPI/天気
xac09ff3480|Visual Crossing Weather API|V|天気・過去気象を取得（公式APIあり・準備中）|データAPI/天気
x397d8b9abd|Tomorrow.io|T|天気予報・気象警報を取得（公式APIあり・準備中）|データAPI/天気
x77031552ba|Alpha Vantage|A|株価・為替データを取得（公式APIあり・準備中）|データAPI/金融
xe64043b181|Polygon.io|P|市場データを取得・配信（公式APIあり・準備中）|データAPI/金融
xee458a8c1a|Twelve Data|T|株価・為替データを取得（公式APIあり・準備中）|データAPI/金融
x7ba8c1f1c7|Finnhub|F|株価・企業データを取得（公式APIあり・準備中）|データAPI/金融
x6d403c7850|Tiingo|T|株価・ニュースデータを取得（公式APIあり・準備中）|データAPI/金融
x4b08fe1932|ExchangeRate-API|E|為替レートを取得（公式APIあり・準備中）|データAPI/金融
xbe1df64ff0|Fixer API|F|為替レートを取得（公式APIあり・準備中）|データAPI/金融
x0cc99dab30|CoinGecko API|C|暗号資産の価格等を取得（公式APIあり・準備中）|データAPI/金融
xf8f430a986|CoinMarketCap API|C|暗号資産の市場データを取得（公式APIあり・準備中）|データAPI/金融
x4150bde352|NewsAPI.org|N|ニュース記事を検索・取得（公式APIあり・準備中）|データAPI/ニュース・検索
xed0c38a1a5|GNews API|G|ニュース記事を検索・取得（公式APIあり・準備中）|データAPI/ニュース・検索
x57b3e8d723|SerpApi|S|検索結果を構造化取得（公式APIあり・準備中）|データAPI/ニュース・検索
x46d4451324|Tavily API|T|AI向けWeb検索を実行（公式APIあり・準備中）|データAPI/ニュース・検索
xbafaca43b1|Brave Search API|B|Web検索結果を取得（公式APIあり・準備中）|データAPI/ニュース・検索
x743a2d5609|CircleCI|C|CIパイプラインを実行・管理（公式APIあり・準備中）|CI/CD
x89e581f1b5|Travis CI|T|CIビルドを実行・管理（公式APIあり・準備中）|CI/CD
xa2feefe9af|Jenkins|J|自動化ジョブを実行・管理（公式APIあり・準備中）|CI/CD
xeaebd4356d|GitLab CI/CD|G|パイプラインを実行・管理（公式APIあり・準備中）|CI/CD
x3ab7172101|Bitbucket Pipelines|B|CI/CDを実行・管理（公式APIあり・準備中）|CI/CD
x56fc6e0220|Buildkite|B|CIパイプラインを実行・管理（公式APIあり・準備中）|CI/CD
x451fbcaefb|TeamCity|T|CI/CDビルドを管理（公式APIあり・準備中）|CI/CD
x3501e66ad6|Argo CD|A|Kubernetesへ継続デリバリ（公式APIあり・準備中）|CI/CD
x75092b1ee7|Spinnaker|S|マルチクラウドへ継続デリバリ（公式APIあり・準備中）|CI/CD
xb29ab7aa15|Drone CI|D|CIパイプラインを実行・管理（公式APIあり・準備中）|CI/CD
xbd7c7997c0|Datadog|D|監視・ログ・APMを連携（公式APIあり・準備中）|監視・ログ
xff34364273|New Relic|N|アプリ性能を監視・分析（公式APIあり・準備中）|監視・ログ
x17f228be7f|Sentry|S|エラー・性能を監視（公式APIあり・準備中）|監視・ログ
x0732c1b354|Grafana Cloud|G|メトリクスを可視化・監視（公式APIあり・準備中）|監視・ログ
xac31a9cd7c|PagerDuty|P|インシデント通知を管理（公式APIあり・準備中）|監視・ログ
x988a53196b|Splunk|S|ログを収集・検索・分析（公式APIあり・準備中）|監視・ログ
x17931fe63c|Loggly|L|ログを収集・検索・分析（公式APIあり・準備中）|監視・ログ
x578e841f19|Papertrail|P|ログを集約・検索（公式APIあり・準備中）|監視・ログ
x9e18f4e00a|Better Stack|B|稼働監視・ログを管理（公式APIあり・準備中）|監視・ログ
xa647b98a0d|UptimeRobot|U|サイト稼働を監視・通知（公式APIあり・準備中）|監視・ログ
x018616b307|Pingdom|P|サイト性能・稼働を監視（公式APIあり・準備中）|監視・ログ
x2f9e6e0c7c|Honeycomb|H|分散トレースを分析（公式APIあり・準備中）|監視・ログ
xcaaeabbb95|Dynatrace|D|アプリ・基盤を監視（公式APIあり・準備中）|監視・ログ
x4e7f4c5d61|Elastic Cloud|E|検索・ログ基盤を管理（公式APIあり・準備中）|監視・ログ
x9a9b09d909|GitLab|G|リポジトリ・課題を管理（公式APIあり・準備中）|コード托管・パッケージ
xa98885cf6c|Bitbucket|B|リポジトリ・課題を管理（公式APIあり・準備中）|コード托管・パッケージ
xf010aa1d5b|SourceForge|S|プロジェクト配布を管理（キー不要の公開読み取り・アカウント操作は準備中）|コード托管・パッケージ|ok
x5ed13219ab|Codeberg|C|Gitリポジトリを管理（公式APIあり・準備中）|コード托管・パッケージ
x2020558fe2|Gitea|G|Gitリポジトリを管理（公式APIあり・準備中）|コード托管・パッケージ
x0d81b2b192|npm Registry|n|JSパッケージを検索・配布（公式APIあり・準備中）|コード托管・パッケージ
x33e72da85f|PyPI|P|Pythonパッケージを配布（キー不要の公開読み取り・アカウント操作は準備中）|コード托管・パッケージ|ok
xa213c12ed3|Docker Hub|D|コンテナイメージを配布（公式APIあり・準備中）|コード托管・パッケージ
xb3bb074152|Maven Central|M|Javaライブラリを配布（キー不要の公開読み取り・アカウント操作は準備中）|コード托管・パッケージ|ok
xef875d80b4|NuGet Gallery|N|.NETパッケージを配布（キー不要の公開読み取り・アカウント操作は準備中）|コード托管・パッケージ|ok
x37714db0a3|RubyGems|R|Rubyライブラリを配布（キー不要の公開読み取り・アカウント操作は準備中）|コード托管・パッケージ|ok
xc938c9da2f|crates.io|c|Rustライブラリを配布（キー不要の公開読み取り・アカウント操作は準備中）|コード托管・パッケージ|ok
xc6250cdaf3|Packagist|P|PHPパッケージを配布（キー不要の公開読み取り・アカウント操作は準備中）|コード托管・パッケージ|ok
xb2e36eda05|pkg.go.dev|p|Goパッケージを検索（キー不要の公開読み取り・アカウント操作は準備中）|コード托管・パッケージ|ok
x7524d5af54|JFrog Artifactory|J|成果物リポジトリを管理（公式APIあり・準備中）|コード托管・パッケージ
x1847e675bb|Sonatype Nexus Repository|S|成果物リポジトリを管理（公式APIあり・準備中）|コード托管・パッケージ
xa1c1eee2c7|Snyk|S|脆弱性を検出・管理（公式APIあり・準備中）|開発者ツール
xd71861dcb7|SonarQube Cloud|S|コード品質・安全性を解析（公式APIあり・準備中）|開発者ツール
x849a40d80a|Codecov|C|テストカバレッジを管理（公式APIあり・準備中）|開発者ツール
x8792692499|Postman API|P|APIコレクションを管理（公式APIあり・準備中）|開発者ツール
x944e93f54d|Jira Cloud|J|課題・プロジェクトを管理（公式APIあり・準備中）|開発者ツール
x08fc86faf2|Linear API|L|課題・プロジェクトを管理（公式APIあり・準備中）|開発者ツール
"""
}
