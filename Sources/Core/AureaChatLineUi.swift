// Chat-screen elements modelled on the reference
// screenshots the user shared (2026-12-25): a face-stamp
// reaction row, a long-press menu grid, an announcement
// band at the top, a link preview card, an AI suggestion
// bar under the composer, and header icons.
//
// Original AUREA wording and glyphs only; no third-party
// assets or copy. Honest state: items without real wiring
// (delete / forward / note / report / screenshot /
// calendar / reserve / call) are marked 準備中 and shown
// disabled or as a preparing notice — they never pretend
// to run. Copy, partial copy, memo save (on-device),
// reply quote and pinning to the announcement band are
// real local actions. Link previews never fetch the URL:
// only the host is shown, so nothing leaves the device.
//
// Languages: the app's 16-language mechanism is the chat
// language selection; full UI translation is still
// 準備中, so labels here carry ja + en and fall back to
// ja for the other 14 codes, ready for the same
// translation pass as the rest of the UI.
import Foundation

enum AureaChatLineUi {
    /// Five face stamps first, the rest behind ＋.
    static let faceStamps = ["👍", "👎"]
    static let moreStamps: [String] = []
    static var allStamps: [String] { faceStamps + moreStamps }

    /// Tapping the same stamp again removes it.
    static func toggleStamp(current: String?,
                            tapped: String) -> String? {
        if !allStamps.contains(tapped) { return current }
        return current == tapped ? nil : tapped
    }

    enum MenuState { case local, preparing }

    struct MenuItem: Identifiable {
        let id: String
        let glyph: String
        let ja: String
        let en: String
        let state: MenuState
        let noteJa: String
        func label(lang: String) -> String {
            lang == "en" ? en : ja
        }
        var preparing: Bool { state == .preparing }
    }

    /// Long-press menu grid (4 columns), in the order of
    /// the reference: copy / partial copy / memo / delete /
    /// reply / forward / note / announce / report /
    /// screenshot / calendar / reserve.
    static let menuGrid: [MenuItem] = [
        MenuItem(id: "copy", glyph: "⧉", ja: "コピー",
                 en: "Copy", state: .local,
                 noteJa: "メッセージ全体をコピーします。"),
        MenuItem(id: "partial", glyph: "✂", ja: "部分コピー",
                 en: "Copy part", state: .local,
                 noteJa: "選んだ部分だけをコピーします。"),
        MenuItem(id: "memo", glyph: "✎", ja: "メモ保存",
                 en: "Save memo", state: .local,
                 noteJa: "この端末のメモに保存します。"),
        MenuItem(id: "delete", glyph: "🗑", ja: "削除",
                 en: "Delete", state: .preparing,
                 noteJa: "削除は準備中です。まだ消せません。"),
        MenuItem(id: "reply", glyph: "↩", ja: "リプライ",
                 en: "Reply", state: .local,
                 noteJa: "引用して返信の下書きを作ります。"),
        MenuItem(id: "forward", glyph: "➦", ja: "転送",
                 en: "Forward", state: .preparing,
                 noteJa: "転送は準備中です。まだ送れません。"),
        MenuItem(id: "note", glyph: "▤", ja: "ノート",
                 en: "Note", state: .preparing,
                 noteJa: "ノートへの保存は準備中です。"),
        MenuItem(id: "announce", glyph: "📣", ja: "アナウンス",
                 en: "Announce", state: .local,
                 noteJa: "画面上部のアナウンス帯に固定します（端末内のみ）。"),
        MenuItem(id: "report", glyph: "⚑", ja: "通報",
                 en: "Report", state: .preparing,
                 noteJa: "通報は準備中です。まだ送信されません。"),
        MenuItem(id: "screenshot", glyph: "▣", ja: "スクショ",
                 en: "Screenshot", state: .preparing,
                 noteJa: "会話のスクショ保存は準備中です。"),
        MenuItem(id: "calendar", glyph: "📅", ja: "カレンダー",
                 en: "Calendar", state: .preparing,
                 noteJa: "カレンダーへの追加は準備中です。"),
        MenuItem(id: "reserve", glyph: "◷", ja: "予約",
                 en: "Reserve", state: .preparing,
                 noteJa: "送信予約は準備中です。"),
        MenuItem(id: "share", glyph: "⬆", ja: "共有",
                 en: "Share", state: .local,
                 noteJa: "共有シートで送ります。"),
        MenuItem(id: "remind", glyph: "🔔", ja: "リマインド追加",
                 en: "Remind me", state: .local,
                 noteJa: "端末内にリマインドを保存します。"),
        MenuItem(id: "recall", glyph: "↩", ja: "メッセージ取り消し",
                 en: "Recall message", state: .local,
                 noteJa: "自分の送信分だけ、24時間以内に取り消せます。"),
        MenuItem(id: "team", glyph: "👥", ja: "エージェント結成",
                 en: "Form agent team", state: .local,
                 noteJa: "この会話からエージェントチームを作る下書きを入れます。"),
    ]

    static func menuItem(_ id: String) -> MenuItem? {
        menuGrid.first { $0.id == id }
    }

    /// Extra items for the AI chat, whose long-press menu
    /// already has 返信 / コピー / シェア / 選択 / ピン留め and
    /// the emoji row: only the missing ones are added.
    /// (アナウンス there is the existing ピン留め band.)
    static let aiChatExtraIds = [
        "memo", "delete", "forward", "note",
        "report", "screenshot", "calendar", "reserve",
        "remind", "recall", "team",
    ]

    static var aiChatExtras: [MenuItem] {
        aiChatExtraIds.compactMap { menuItem($0) }
    }

    // MARK: - Announcement band (上部アナウンス帯)

    static let announceSample =
        "アナウンスのサンプルです。メッセージを長押しして"
        + "「アナウンス」を選ぶと、ここに固定されます。"
    static let announceLabel = "アナウンス"
    static let announceOpen = "開く"
    static let announceClose = "閉じる"
    static let announceClear = "固定を外す"

    /// One line while closed, full text while open.
    static func announceLineLimit(open: Bool) -> Int {
        open ? 6 : 1
    }

    // MARK: - Link preview card (リンクプレビュー)

    struct LinkPreview {
        let url: String
        let host: String
    }

    static let linkPreviewNote =
        "リンクプレビュー取得は準備中です（外部取得しません）"

    /// First http(s) URL in `text`, trailing
    /// punctuation cut. Only ASCII URL characters
    /// are taken, so Japanese text written right
    /// after a URL (…/forecast/、予報発表) is never
    /// swallowed into the link (2026-12-27 fix:
    /// the card showed …/forecast/、… and opened
    /// a wrong address).
    static func firstUrl(_ text: String) -> String? {
        guard let range = text.range(
            of: #"https?://[A-Za-z0-9\-._~:/?#\[\]@!$&()*+,;=%]+"#,
            options: .regularExpression) else { return nil }
        var url = String(text[range])
        let tail: Set<Character> = [
            ".", ",", "!", "?", ";", ":",
        ]
        while let last = url.last {
            if tail.contains(last) {
                url.removeLast()
            } else if last == ")" || last == "]" {
                // A closing bracket that only wraps
                // the URL in the sentence is not
                // part of it; a balanced one is.
                let open: Character = last == ")" ? "(" : "["
                let opens = url.filter { $0 == open }.count
                let closes = url.filter { $0 == last }.count
                if closes <= opens { break }
                url.removeLast()
            } else {
                break
            }
        }
        return url.count > "https://".count ? url : nil
    }

    static func hostOf(_ url: String) -> String {
        var rest = url
        if let r = url.range(of: "://") {
            rest = String(url[r.upperBound...])
        }
        let cut = rest.split(
            whereSeparator: { "/?#".contains($0) })
            .first.map(String.init) ?? rest
        let noUser = cut.split(separator: "@").last
            .map(String.init) ?? cut
        let noPort = noUser.split(separator: ":").first
            .map(String.init) ?? noUser
        return noPort.lowercased()
    }

    /// Preview model only; the page is never fetched.
    static func linkPreview(_ text: String) -> LinkPreview? {
        guard let url = firstUrl(text) else { return nil }
        let host = hostOf(url)
        if host.isEmpty || !host.contains(".") { return nil }
        return LinkPreview(url: url, host: host)
    }

    // MARK: - AI suggestion bar (入力欄下のAI提案)

    struct AiSuggestion: Identifiable {
        let id: String
        let ja: String
        let en: String
        let draftJa: String
        func label(lang: String) -> String {
            lang == "en" ? en : ja
        }
    }

    /// Tapping a suggestion only fills the composer with
    /// a draft; sending always stays the user's own tap.
    static let aiSuggestions: [AiSuggestion] = [
        AiSuggestion(id: "ask", ja: "お願い", en: "Ask",
                     draftJa: "お願いがあります。"),
        AiSuggestion(id: "schedule", ja: "日程調整",
                     en: "Schedule",
                     draftJa: "日程を調整したいです。候補を出してください。"),
        AiSuggestion(id: "reply", ja: "返信提案",
                     en: "Reply ideas",
                     draftJa: "この内容への返信案を3つ提案してください。"),
        AiSuggestion(id: "topic", ja: "話題提案",
                     en: "Topics",
                     draftJa: "話の話題を提案してください。"),
    ]

    static func aiSuggestion(_ id: String) -> AiSuggestion? {
        aiSuggestions.first { $0.id == id }
    }

    // MARK: - Header icons (検索 / 通話 / カレンダー / メニュー)

    struct HeaderAction: Identifiable {
        let id: String
        let glyph: String
        let ja: String
        let en: String
        let preparing: Bool
        let noteJa: String
        func label(lang: String) -> String {
            lang == "en" ? en : ja
        }
    }

    static let headerActions: [HeaderAction] = [
        HeaderAction(id: "search", glyph: "🔍", ja: "検索",
                     en: "Search", preparing: true,
                     noteJa: "メッセージ検索は準備中です。"),
        HeaderAction(id: "call", glyph: "📞", ja: "通話",
                     en: "Call", preparing: true,
                     noteJa: "音声通話は準備中です。まだ発信しません。"),
        HeaderAction(id: "calendar", glyph: "📅",
                     ja: "カレンダー", en: "Calendar",
                     preparing: true,
                     noteJa: "カレンダーは準備中です。"),
        HeaderAction(id: "menu", glyph: "☰", ja: "メニュー",
                     en: "Menu", preparing: true,
                     noteJa: "トーク設定は準備中です。"),
    ]

    // MARK: - On-device memo list (メモ保存, Friends)

    static let memoCap = 50

    /// Append `text` (redacted by caller), newest last.
    static func addMemo(_ memos: [String],
                        _ text: String) -> [String] {
        let clean = text
            .replacingOccurrences(
                of: #"[\r\n]+"#, with: " ",
                options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
        if clean.isEmpty { return memos }
        return Array((memos + [clean]).suffix(memoCap))
    }

    static func encodeMemos(_ memos: [String]) -> String {
        memos.joined(separator: "\n")
    }

    static func decodeMemos(_ raw: String?) -> [String] {
        let lines = (raw ?? "")
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        return Array(lines.suffix(memoCap))
    }
}
