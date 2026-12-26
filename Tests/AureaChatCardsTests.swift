import Foundation

// Build 64: clarify choices, connect cards, partner form
// rules, measured worked time. Server contract 2026-12-23.

// Choices: parse caps/dedupes/drops blanks and non-strings.
expectEqual(AureaChatChoices.parse(nil), [])
expectEqual(AureaChatChoices.parse("nope"), [])
expectEqual(
    AureaChatChoices.parse([" 映画のおすすめを教えて ", "",
                            "映画のおすすめを教えて", 42,
                            "音楽のおすすめを教えて"]),
    ["映画のおすすめを教えて", "音楽のおすすめを教えて"])
expectEqual(
    AureaChatChoices.parse(["1", "2", "3", "4", "5"]).count,
    AureaChatChoices.maxChips)
expectEqual(AureaChatChoices.selfWriteLabel, "自分で書く")

// Emergency stop: operation choices hidden/disabled,
// conversation choices remain; sending disables all.
let mixed = ["映画のおすすめを教えて", "Safariを開いて"]
expectEqual(AureaChatChoices.visible(mixed,
                                    emergencyStopped: false),
            mixed)
expectEqual(AureaChatChoices.visible(mixed,
                                    emergencyStopped: true),
            ["映画のおすすめを教えて"])
expect(AureaChatChoices.isEnabled(
    sending: false, emergencyStopped: true,
    choice: "映画のおすすめを教えて"))
expect(!AureaChatChoices.isEnabled(
    sending: false, emergencyStopped: true,
    choice: "Safariを開いて"))
expect(!AureaChatChoices.isEnabled(
    sending: true, emergencyStopped: false,
    choice: "映画のおすすめを教えて"))

// Connect card: preparing (Gmail) keeps the button
// disabled and drops any action_url; alt link resolves.
let gmail = AureaConnectCard.parse([
    "service": "gmail", "name": "Gmail", "mark": "G",
    "desc": "メールを確認する", "state": "preparing",
    "state_label": "未接続・準備中",
    "action_label": "連携する（準備中）",
    "action_url": NSNull(), "alt_url": "/ai-agent-workspace",
    "alt_label": "今できる代替を開く",
    "steps": ["連携先を確認した", "アカウント連携は準備中（未接続）",
              "連携が完了したら新しいメッセージで知らせて"],
    "place": "実行場所: サーバー",
])
expect(gmail != nil)
expect(gmail?.isPreparing == true)
expect(gmail?.canOpenAction == false)
expect(gmail?.actionURL == nil)
expectEqual(gmail?.resolvedAltURL?.absoluteString,
            "https://aureaswap.com/ai-agent-workspace")
expectEqual(gmail?.steps.count, 3)

// Available (YouTube): action_url opens.
let youtube = AureaConnectCard.parse([
    "service": "youtube", "name": "YouTube", "mark": "Y",
    "desc": "動画を扱う", "state": "available",
    "state_label": "利用可能",
    "action_label": "連携ページを開く",
    "action_url": "/settings", "alt_url": NSNull(),
    "steps": ["連携先を確認した", "連携ページを開く",
              "連携が完了したら新しいメッセージで知らせて"],
    "place": "実行場所: サーバー",
])
expect(youtube?.isAvailable == true)
expect(youtube?.canOpenAction == true)
expectEqual(youtube?.resolvedActionURL?.absoluteString,
            "https://aureaswap.com/settings")

// Unknown state is preparing; missing name is no card.
expect(AureaConnectCard.parse(["name": "X",
                               "state": "weird"])?.isPreparing
       == true)
expect(AureaConnectCard.parse(["state": "available"]) == nil)
expect(AureaConnectCard.parse(nil) == nil)

// URL resolution refuses anything off-site or unsafe.
expect(AureaConnectCard.resolveURL("javascript:alert(1)") == nil)
expect(AureaConnectCard.resolveURL("http://aureaswap.com/x")
       == nil)
expect(AureaConnectCard.resolveURL("//evil.example/x") == nil)
expect(AureaConnectCard.resolveURL("https://evil.example/x")
       == nil)
expectEqual(
    AureaConnectCard.resolveURL(
        "https://aureaagent.com/settings")?.host,
    "aureaagent.com")

// Partner card: prefilled site URL, preparing save,
// consent default OFF wording, emergency blocks entry.
let partner = AureaConnectCard.parse([
    "service": "partner", "name": "example.com", "mark": "⇄",
    "desc": "提携先サイトとつなぐ", "state": "preparing",
    "state_label": "未接続・準備中",
    "action_label": "記憶して連携する（準備中）",
    "action_url": NSNull(), "alt_url": "/settings",
    "alt_label": "パスワード保管庫の設定を開く",
    "site_url": "https://example.com/", "partner": true,
    "steps": ["サイトURLが公式ドメインか確認",
              "IDを入力（最初だけ）",
              "パスワードは安全な入力欄から保管庫へ（同意した時だけ記憶）",
              "連携が完了したら新しいメッセージで知らせて"],
    "place": "実行場所: サーバー",
])
expect(partner?.partner == true)
expectEqual(partner?.siteURL, "https://example.com/")
expect(partner?.canOpenAction == false)
expectEqual(AureaPartnerCardForm.consentLabel,
            "保管庫に記憶することに同意する（既定OFF・平文保存なし）")
// Build109: saving is wired to the on-device vault.
// Consent + https registrable domain + ID + password
// + no emergency stop are all required.
expect(AureaPartnerCardForm.canSave(
    siteURL: "https://example.com/", id: "user",
    password: "dummy", consent: true,
    emergencyStopped: false))
expect(!AureaPartnerCardForm.canSave(
    siteURL: "https://example.com/", id: "user",
    password: "dummy", consent: false,
    emergencyStopped: false))
expect(!AureaPartnerCardForm.canSave(
    siteURL: "http://example.com/", id: "user",
    password: "dummy", consent: true,
    emergencyStopped: false))
expect(!AureaPartnerCardForm.canSave(
    siteURL: "https://example.com/", id: " ",
    password: "dummy", consent: true,
    emergencyStopped: false))
expect(!AureaPartnerCardForm.canSave(
    siteURL: "https://example.com/", id: "user",
    password: "", consent: true,
    emergencyStopped: false))
expect(!AureaPartnerCardForm.canSave(
    siteURL: "https://example.com/", id: "user",
    password: "dummy", consent: true,
    emergencyStopped: true))
expectEqual(AureaPartnerCardForm.vaultSite(
    siteURL: "https://login.example.co.jp/path"),
    "example.co.jp")
expect(AureaPartnerCardForm.vaultSite(
    siteURL: "https://192.168.0.1/") == nil)
expect(AureaPartnerCardForm.canEnter(emergencyStopped: false))
expect(!AureaPartnerCardForm.canEnter(emergencyStopped: true))
expect(AureaPartnerCardForm.isValidSiteURL(
    "https://example.com/"))
expect(!AureaPartnerCardForm.isValidSiteURL(
    "http://example.com/"))
expect(!AureaPartnerCardForm.isValidSiteURL("example"))

// Worked time: measured only, at least 1 second.
expect(AureaWorkedTime.label(durationMs: 0) == nil)
expect(AureaWorkedTime.label(durationMs: -5) == nil)
expectEqual(AureaWorkedTime.label(durationMs: 400),
            "作業時間 1秒")
expectEqual(AureaWorkedTime.label(durationMs: 2600),
            "作業時間 3秒")

// Full reply parse: clarify and connect shapes.
let clarify = AureaChatCardReply.parse([
    "text": "何のおすすめがいい？", "mode": "clarify",
    "choices": ["映画のおすすめを教えて",
                "音楽のおすすめを教えて",
                "本のおすすめを教えて",
                "旅行のおすすめを教えて"],
    "connect_card": NSNull(),
])
expectEqual(clarify?.choices.count, 4)
expect(clarify?.connectCard == nil)
let connect = AureaChatCardReply.parse([
    "text": "未接続だよ。", "mode": "connect",
    "choices": ["連携が完了した", "ほかの連携も見せて"],
    "connect_card": [
        "service": "gmail", "name": "Gmail",
        "state": "preparing", "steps": ["確認した"],
    ] as [String: Any],
])
expectEqual(connect?.connectCard?.name, "Gmail")
expectEqual(connect?.choices.count, 2)
expect(AureaChatCardReply.parse(["text": ""]) == nil)
expect(AureaChatCardReply.parse([:]) == nil)
let hits = AureaChatCardReply.parse([
    "hits": [["answer": "福岡は晴れです"]],
])
expectEqual(hits?.text, "福岡は晴れです")

// Guide row copy.
expectEqual(AureaConnectGuide.guideLabel, "返事待ち・実行中・完了")
expectEqual(AureaConnectGuide.pcLabel, "PC連携（準備中）")

finish("AureaChatCardsTests")
