// AUREA Dive: unified on-device draft inbox (受け皿) and
// speech reading dictionary. SMS replies, life-concierge
// drafts and meeting minutes land here as waiting drafts;
// Build 103: an approved draft can be handed to the
// user's own app (Messages composer / share sheet) with
// the body prefilled; the final send tap is the user's.
// AUREA itself never sends, books or pays.
// Pure logic, Foundation only, mirrors Android DraftInbox
// and SpeechReading. AUREA is always read オーリア and
// the dragon is ヴェルト.
import Foundation

enum AureaDraftInbox {
    static let title = "下書き受け皿（承認待ち・承認後は自分のアプリで送信）"
    static let note =
        "下書きは端末内だけに保存します。承認すると、自分の"
        + "メッセージアプリ／共有先へ本文入りの状態で渡せます。"
        + "送信ボタンは自分のアプリで自分で押します。"
        + "予約・決済は行われません。承認待ちは7日で"
        + "期限切れになります。"
    static let maxItems = 50
    static let expiryMs: Int64 = 7 * 24 * 60 * 60 * 1000
    static let defaultsKey = "aurea.draftInbox.items"

    enum Kind: String, Equatable {
        case sms, life, meeting, other
        var label: String {
            switch self {
            case .sms: return "SMS返信"
            case .life: return "私生活代行"
            case .meeting: return "会議議事録"
            case .other: return "その他"
            }
        }
    }

    enum State: String, Equatable {
        case waiting, approved, rejected, expired
        var label: String {
            switch self {
            case .waiting: return "承認待ち"
            case .approved: return "承認済み・自分のアプリで送信"
            case .rejected: return "却下"
            case .expired: return "期限切れ"
            }
        }
    }

    struct Item: Equatable {
        var id: Int64
        var kind: Kind
        var title: String
        var body: String
        var state: State
        var createdMs: Int64
    }

    static func looksSecret(_ text: String) -> Bool {
        let lower = text.lowercased()
        for word in ["password", "passwd", "secret",
                     "api_key", "api-key", "private_key",
                     "パスワード", "秘密鍵", "認証コード"] {
            if lower.contains(word) { return true }
        }
        return text.range(
            of: "[0-9a-fA-F]{40,}",
            options: .regularExpression) != nil
    }

    static func add(
        items: [Item], kind: Kind, title: String,
        body: String, emergencyStopped: Bool,
        nowMs: Int64
    ) -> [Item]? {
        if emergencyStopped { return nil }
        let cleanBody = body.trimmingCharacters(
            in: .whitespacesAndNewlines)
        let cleanTitle = title.trimmingCharacters(
            in: .whitespacesAndNewlines)
        if cleanBody.isEmpty || cleanBody.count > 2000 {
            return nil
        }
        if looksSecret(cleanBody) || looksSecret(cleanTitle) {
            return nil
        }
        let item = Item(
            id: nowMs, kind: kind,
            title: String((cleanTitle.isEmpty
                ? kind.label : cleanTitle).prefix(60)),
            body: cleanBody, state: .waiting,
            createdMs: nowMs)
        return Array(([item] + items).prefix(maxItems))
    }

    static func decide(
        items: [Item], id: Int64, approve: Bool,
        emergencyStopped: Bool
    ) -> [Item] {
        if emergencyStopped { return items }
        return items.map { item in
            guard item.id == id, item.state == .waiting
            else { return item }
            var next = item
            next.state = approve ? .approved : .rejected
            return next
        }
    }

    static func expire(items: [Item], nowMs: Int64) -> [Item] {
        items.map { item in
            guard item.state == .waiting,
                  nowMs - item.createdMs > expiryMs
            else { return item }
            var next = item
            next.state = .expired
            return next
        }
    }

    static func summary(_ items: [Item]) -> String {
        let waiting = items.filter { $0.state == .waiting }.count
        let approved = items.filter { $0.state == .approved }.count
        return "下書き\(items.count)件（承認待ち\(waiting)件・"
            + "承認済み\(approved)件）"
    }

    static func lines(_ items: [Item], limit: Int = 8) -> String {
        if items.isEmpty { return "下書きはまだありません。" }
        return items.prefix(limit).map {
            "・[\($0.kind.label)] \($0.title)（\($0.state.label)）"
        }.joined(separator: "\n")
    }

    static func latestWaiting(_ items: [Item]) -> Item? {
        items.first { $0.state == .waiting }
    }

    static func latestApproved(_ items: [Item]) -> Item? {
        items.first { $0.state == .approved }
    }

    enum Handoff: Equatable {
        case messagesComposer, shareSheet
    }

    static func handoff(_ item: Item) -> Handoff {
        item.kind == .sms ? .messagesComposer : .shareSheet
    }

    static func handoffLabel(_ item: Item) -> String {
        handoff(item) == .messagesComposer
            ? "承認済み下書きをメッセージで開く（送信は自分で）"
            : "承認済み下書きを共有する（送信先は自分で選ぶ）"
    }

    /// Only an approved, non-secret draft, and never while
    /// emergency stop is on.
    static func canHandoff(
        _ item: Item, emergencyStopped: Bool
    ) -> Bool {
        item.state == .approved && !emergencyStopped
            && !item.body.trimmingCharacters(
                in: .whitespacesAndNewlines).isEmpty
            && !looksSecret(item.body)
    }

    /// Messages composer URL with the body prefilled and no
    /// recipient (the user picks it). Nil when hand-off is
    /// not allowed.
    static func messagesURL(
        _ item: Item, emergencyStopped: Bool
    ) -> URL? {
        guard canHandoff(item,
                         emergencyStopped: emergencyStopped),
              handoff(item) == .messagesComposer
        else { return nil }
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&=+")
        guard let body = item.body.addingPercentEncoding(
            withAllowedCharacters: allowed)
        else { return nil }
        return URL(string: "sms:&body=\(body)")
    }

    private static func esc(_ s: String) -> String {
        s.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "|", with: "\\p")
            .replacingOccurrences(of: "\n", with: "\\n")
    }
    private static func unesc(_ s: String) -> String {
        s.replacingOccurrences(of: "\\n", with: "\n")
            .replacingOccurrences(of: "\\p", with: "|")
            .replacingOccurrences(of: "\\\\", with: "\\")
    }

    static func encode(_ items: [Item]) -> String {
        items.map {
            [String($0.id), $0.kind.rawValue, esc($0.title),
             esc($0.body), $0.state.rawValue,
             String($0.createdMs)].joined(separator: "|")
        }.joined(separator: "\n")
    }

    static func decode(_ raw: String?) -> [Item] {
        guard let raw, !raw.isEmpty else { return [] }
        return Array(raw.split(separator: "\n").compactMap {
            line -> Item? in
            let p = line.split(
                separator: "|", omittingEmptySubsequences: false)
            guard p.count == 6,
                  let id = Int64(p[0]),
                  let kind = Kind(rawValue: String(p[1])),
                  let state = State(rawValue: String(p[4])),
                  let created = Int64(p[5])
            else { return nil }
            return Item(
                id: id, kind: kind,
                title: unesc(String(p[2])),
                body: unesc(String(p[3])),
                state: state, createdMs: created)
        }.prefix(maxItems))
    }
}

enum AureaSpeechReading {
    static func normalize(_ text: String) -> String {
        var t = text
        func sub(_ pattern: String, _ replacement: String) {
            t = t.replacingOccurrences(
                of: pattern, with: replacement,
                options: [.regularExpression, .caseInsensitive])
        }
        sub("https?://\\S+", "リンク")
        sub("[\\w.+-]+@[\\w-]+(\\.[\\w-]+)+", "メールアドレス")
        sub("\\b[0-9a-fA-F]{32,}\\b", "長い文字列")
        sub("\\b0\\d{1,4}[- ]\\d{2,4}[- ]\\d{4}\\b", "電話番号")
        sub("(?<![A-Za-z])AUREA(?![A-Za-z])", "オーリア")
        sub("(?<![A-Za-z])Vert(?![A-Za-z])", "ヴェルト")
        sub("(?<![A-Za-z])Verd(?![A-Za-z])", "ヴェルト")
        sub("(?<![A-Za-z])AUR(?![A-Za-z])", "エーユーアール")
        sub("(?<![A-Za-z])USDT(?![A-Za-z])", "ユーエスディーティー")
        sub("(?<![A-Za-z])AI(?![A-Za-z])", "エーアイ")
        // Unified with Android SpeechReading (2026-12-26).
        sub("(?<![A-Za-z])PC(?![A-Za-z])", "ピーシー")
        sub("(?<![A-Za-z])SMS(?![A-Za-z])", "エスエムエス")
        sub("(?<![A-Za-z])URL(?![A-Za-z])", "ユーアールエル")
        sub("\\b[A-Za-z0-9_\\-]{40,}\\b", "長い文字列")
        sub("\\$\\s*(\\d[\\d,]*(?:\\.\\d+)?)", "$1ドル")
        t = t.replacingOccurrences(of: "あうれあ", with: "オーリア")
            .replacingOccurrences(of: "アウレア", with: "オーリア")
            .replacingOccurrences(of: "ヴェルド", with: "ヴェルト")
        sub("ナイト教授", "ナイトキョウジュ")
        sub("ごま(?=$|[\\s、。！？はがをにのとへもやねよ])", "ゴマ")
        // Laughter/pauses within punctuation's reach (speech text only).
        sub("[（(]笑[）)]", "、あはは、")
        sub("\\b[wWｗＷ]{2,}\\b", "あはは、")
        sub("あ(?:は){3,}", "あはは、あはは")
        sub("あはは(?=[^、。！？\\s])", "あはは、")
        sub("…+|\\.{3,}", "、")
        sub("([！？]){2,}", "$1")
        sub("、{2,}", "、")
        sub("(\\d+(?:\\.\\d+)?)\\s*%", "$1パーセント")
        sub("[#*_`>]+", "")
        sub("[ \\t]+", " ")
        return t.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
