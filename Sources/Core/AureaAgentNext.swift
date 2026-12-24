// AUREA Dive build 85: timeline / calendar history /
// op learning loop / phone-SMS drafts / life concierge /
// meeting assistant / agent-dedicated 15 / language
// selection, inside the smartphone AI app (ported from
// the 2026-12-24 Web core modules). Pure logic only.
// Device-only records and drafts: nothing here really
// calls, sends, pays, books or posts. Consent and the
// approval gate are kept; emergency stop blocks all;
// unconnected parts say 準備中.
import Foundation

enum AureaAgentNext {
    static let menuLabel =
        "タイムライン・代行・会議・専用15件（準備中）"
    static let title =
        "タイムライン・代行・会議・専用15件（準備中）"
    static let note =
        "記録と下書きはこのiPhoneの中だけです。" +
        "実電話・実送信・実決済・実予約は行いません（準備中）。" +
        "実行は承認後にのみ進む形です。"
    static let consentLabel = "記録に同意する（端末内のみ）"

    // MARK: Language selection (16)
    struct Lang: Equatable {
        let code: String
        let label: String
    }
    static let languages: [Lang] = [
        Lang(code: "ja", label: "日本語"),
        Lang(code: "en", label: "English"),
        Lang(code: "zh-cn", label: "简体中文"),
        Lang(code: "zh-tw", label: "繁體中文"),
        Lang(code: "ko", label: "한국어"),
        Lang(code: "es", label: "Español"),
        Lang(code: "fr", label: "Français"),
        Lang(code: "de", label: "Deutsch"),
        Lang(code: "pt", label: "Português"),
        Lang(code: "ru", label: "Русский"),
        Lang(code: "ar", label: "العربية"),
        Lang(code: "hi", label: "हिन्दी"),
        Lang(code: "id", label: "Bahasa Indonesia"),
        Lang(code: "vi", label: "Tiếng Việt"),
        Lang(code: "th", label: "ไทย"),
        Lang(code: "tr", label: "Türkçe"),
    ]
    static let languageTitle = "言語 / Language"
    static let languageNote =
        "選んだ言語はこのiPhoneに保存されます。" +
        "画面全体の翻訳反映は準備中です。"
    static let languageDefaultsKey = "aurea.chat.language"

    static func normalizeLang(_ code: String?) -> String {
        languages.first { $0.code == code }?.code ?? "ja"
    }
    static func langLabel(_ code: String?) -> String {
        languages.first {
            $0.code == normalizeLang(code)
        }?.label ?? "日本語"
    }

    // MARK: Secret guard / scrub
    static func hasSecret(_ text: String) -> Bool {
        let patterns = [
            #"\b\d{4}[- ]?\d{4}[- ]?\d{4}[- ]?\d{4}\b"#,
            #"(?i)password|パスワード|暗証番号|秘密鍵|seed phrase|private key"#,
            #"\b0x[0-9a-fA-F]{64}\b"#,
        ]
        return patterns.contains {
            text.range(of: $0, options: .regularExpression) != nil
        }
    }
    static func scrub(_ text: String) -> String {
        var out = text
        out = out.replacingOccurrences(
            of: #"[A-Za-z0-9_\-]{32,}"#,
            with: "•••", options: .regularExpression)
        out = out.replacingOccurrences(
            of: #"\b\d{4}[- ]?\d{4}[- ]?\d{4}[- ]?\d{4}\b"#,
            with: "•••• •••• •••• ••••",
            options: .regularExpression)
        out = out.replacingOccurrences(
            of: #"(?i)(パスワード|password|api[_ ]?key|秘密鍵|seed phrase)\s*[:：]?\s*\S+"#,
            with: "$1 •••", options: .regularExpression)
        return String(out.prefix(200))
    }

    // MARK: Timeline
    enum Actor: String, Codable {
        case human, ai
        var label: String { self == .human ? "あなた" : "AUREA" }
    }
    enum TlStatus: String, Codable {
        case waiting, running, done, failed, stopped
        var label: String {
            switch self {
            case .waiting: return "承認待ち"
            case .running: return "実行中"
            case .done: return "完了"
            case .failed: return "失敗"
            case .stopped: return "停止"
            }
        }
    }
    struct TlEntry: Codable, Equatable {
        var atMs: Int64
        var actor: Actor
        var category: String
        var title: String
        var status: TlStatus
    }
    static let tlCategories = [
        "作る", "出品", "投稿", "返信", "PC操作",
        "調べる", "まとめる", "電話・SMS", "決済", "その他"]
    static let tlTitle = "タイムライン（端末内のみ）"
    static let tlEmpty =
        "まだ記録はありません。同意して記録すると、" +
        "あなたの指示とAUREAの動きが時刻付きで並びます。"

    static func recordTimeline(
        entries: [TlEntry], consent: Bool,
        emergencyStopped: Bool, actor: Actor,
        category: String, title: String,
        status: TlStatus, atMs: Int64
    ) -> [TlEntry]? {
        guard consent, !emergencyStopped else { return nil }
        let clean = scrub(title)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return nil }
        let cat = tlCategories.contains(category)
            ? category : "その他"
        return Array(([TlEntry(
            atMs: atMs, actor: actor, category: cat,
            title: clean, status: status)] + entries)
            .prefix(1000))
    }

    static func encodeTimeline(_ entries: [TlEntry]) -> String {
        entries.map { e in
            [String(e.atMs), e.actor.rawValue, e.category,
             e.status.rawValue,
             e.title.replacingOccurrences(of: "\t", with: " ")
                .replacingOccurrences(of: "\n", with: " ")]
                .joined(separator: "\t")
        }.joined(separator: "\n")
    }

    static func decodeTimeline(_ raw: String?) -> [TlEntry] {
        guard let raw, !raw.isEmpty else { return [] }
        return Array(raw.split(separator: "\n").compactMap {
            line -> TlEntry? in
            let p = line.split(
                separator: "\t", maxSplits: 4,
                omittingEmptySubsequences: false)
            guard p.count == 5, let at = Int64(p[0]),
                  let actor = Actor(rawValue: String(p[1])),
                  let status = TlStatus(rawValue: String(p[3])),
                  !p[4].isEmpty else { return nil }
            return TlEntry(
                atMs: at, actor: actor,
                category: String(p[2]),
                title: String(p[4].prefix(200)),
                status: status)
        }.prefix(1000))
    }

    static func timelineSummary(_ entries: [TlEntry]) -> String {
        let human = entries.filter { $0.actor == .human }.count
        let waiting = entries.filter {
            $0.status == .waiting }.count
        let done = entries.filter { $0.status == .done }.count
        return "全\(entries.count)件・あなたの指示\(human)件・" +
            "AUREAの動き\(entries.count - human)件・" +
            "承認待ち\(waiting)件・完了\(done)件"
    }

    static func timeLabel(atMs: Int64, nowMs: Int64) -> String {
        let cal = Calendar.current
        let d = Date(timeIntervalSince1970: Double(atMs) / 1000)
        let n = Date(timeIntervalSince1970: Double(nowMs) / 1000)
        let hm = String(
            format: "%02d:%02d",
            cal.component(.hour, from: d),
            cal.component(.minute, from: d))
        if cal.isDate(d, inSameDayAs: n) { return "今日 \(hm)" }
        if let y = cal.date(byAdding: .day, value: -1, to: n),
           cal.isDate(d, inSameDayAs: y) {
            return "昨日 \(hm)"
        }
        return "\(cal.component(.month, from: d))月" +
            "\(cal.component(.day, from: d))日 \(hm)"
    }

    static func timelineLines(
        _ entries: [TlEntry], nowMs: Int64, limit: Int = 20
    ) -> String {
        if entries.isEmpty { return tlEmpty }
        return entries.prefix(limit).map { e in
            "・\(e.actor.label)・\(e.category) " +
                "\(timeLabel(atMs: e.atMs, nowMs: nowMs)) " +
                "\(e.title)（\(e.status.label)）"
        }.joined(separator: "\n")
    }

    // MARK: Calendar history
    static let calTitle = "カレンダー履歴（端末内のみ）"

    static func dayKey(atMs: Int64) -> String {
        let cal = Calendar.current
        let d = Date(timeIntervalSince1970: Double(atMs) / 1000)
        return String(
            format: "%04d-%02d-%02d",
            cal.component(.year, from: d),
            cal.component(.month, from: d),
            cal.component(.day, from: d))
    }

    static func aggregateByDay(
        _ timesMs: [Int64]
    ) -> [String: Int] {
        var out: [String: Int] = [:]
        for t in timesMs { out[dayKey(atMs: t), default: 0] += 1 }
        return out
    }

    /// 42 cells, Monday start. 0 = outside the month.
    static func monthGrid(year: Int, month: Int) -> [Int] {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone.current
        guard let first = cal.date(from: DateComponents(
            year: year, month: month, day: 1)) else {
            return Array(repeating: 0, count: 42)
        }
        // weekday: Sun=1...Sat=7 -> Monday-start offset.
        let offset = (cal.component(.weekday, from: first) + 5) % 7
        let days = cal.range(of: .day, in: .month,
                              for: first)?.count ?? 30
        return (0..<42).map { i in
            let day = i - offset + 1
            return (1...days).contains(day) ? day : 0
        }
    }

    static func calendarMonthText(
        year: Int, month: Int, counts: [String: Int]
    ) -> String {
        let grid = monthGrid(year: year, month: month)
        var rows: [String] = []
        for start in stride(from: 0, to: 42, by: 7) {
            rows.append(grid[start..<(start + 7)].map { day in
                if day == 0 { return "  --" }
                let key = String(
                    format: "%04d-%02d-%02d", year, month, day)
                let c = counts[key] ?? 0
                return c > 0
                    ? String(format: "%2d*%d", day, c)
                    : String(format: "%4d", day)
            }.joined(separator: " "))
        }
        return "\(year)年\(month)月（月曜始まり、*件数）\n" +
            " 月  火  水  木  金  土  日\n" +
            rows.joined(separator: "\n")
    }

    // MARK: Op learning loop (enums + numbers only)
    static let opCategories = [
        "作る", "出品", "投稿", "返信", "PC操作",
        "調べる", "まとめる"]
    static let opOutcomes = ["成功", "手戻り", "失敗"]
    struct Episode: Codable, Equatable {
        var atMs: Int64
        var category: String
        var outcome: String
        var approvals: Int
        var recoveries: Int
    }
    static let opTitle = "操作学習ループ（準備中）"
    static let opNote =
        "列挙値と数値だけを端末内に記録します。" +
        "質問文・パスワード・個人情報は記録されません。" +
        "学習への投入は品質ゲート通過分のみ（準備中）。"

    static func recordEpisode(
        episodes: [Episode], consent: Bool,
        emergencyStopped: Bool, category: String,
        outcome: String, approvals: Int, recoveries: Int,
        atMs: Int64
    ) -> [Episode]? {
        guard consent, !emergencyStopped else { return nil }
        let ep = Episode(
            atMs: atMs,
            category: opCategories.contains(category)
                ? category : "作る",
            outcome: opOutcomes.contains(outcome)
                ? outcome : "失敗",
            approvals: min(20, max(0, approvals)),
            recoveries: min(20, max(0, recoveries)))
        return Array(([ep] + episodes).prefix(500))
    }

    static func encodeEpisodes(_ episodes: [Episode]) -> String {
        episodes.map { e in
            [String(e.atMs), e.category, e.outcome,
             String(e.approvals), String(e.recoveries)]
                .joined(separator: "\t")
        }.joined(separator: "\n")
    }

    static func decodeEpisodes(_ raw: String?) -> [Episode] {
        guard let raw, !raw.isEmpty else { return [] }
        return Array(raw.split(separator: "\n").compactMap {
            line -> Episode? in
            let p = line.split(separator: "\t")
            guard p.count == 5, let at = Int64(p[0]),
                  opCategories.contains(String(p[1])),
                  opOutcomes.contains(String(p[2]))
            else { return nil }
            return Episode(
                atMs: at, category: String(p[1]),
                outcome: String(p[2]),
                approvals: min(20, max(0, Int(p[3]) ?? 0)),
                recoveries: min(20, max(0, Int(p[4]) ?? 0)))
        }.prefix(500))
    }

    static func opEvaluation(_ episodes: [Episode]) -> String {
        if episodes.isEmpty { return "まだ記録はありません。" }
        return opCategories.compactMap { cat -> String? in
            let list = episodes.filter { $0.category == cat }
            guard !list.isEmpty else { return nil }
            let ok = list.filter { $0.outcome == "成功" }.count
            let rate = ok * 100 / list.count
            let cand: String
            if list.count >= 3 && rate >= 70 {
                cand = "成功パターン候補"
            } else if list.count >= 3 && rate <= 30 {
                cand = "失敗回避候補"
            } else {
                cand = "保留"
            }
            return "・\(cat) \(list.count)件 " +
                "成功率\(rate)%（\(cand)）"
        }.joined(separator: "\n")
    }

    // MARK: Phone / SMS (draft + approval only)
    static let phoneTitle = "電話・SMS（準備中）"
    static let phoneNote =
        "専用電話番号はオプション／有料月額プラン加入者のみの" +
        "特典です（価格未決定・実回線契約は準備中）。" +
        "返信は下書き→承認待ちまでで、承認しても" +
        "まだ送信されません。"
    enum DraftState: String, Codable {
        case waiting, approvedReady, rejected
        var label: String {
            switch self {
            case .waiting: return "承認待ち"
            case .approvedReady: return "承認済み・自分のアプリで送信"
            case .rejected: return "却下"
            }
        }
    }
    struct SmsDraft: Equatable {
        var maskedNumber: String
        var body: String
        var state: DraftState
    }

    static func maskNumber(_ number: String) -> String {
        let digits = number.filter { $0.isNumber }
        return digits.count < 4
            ? "****" : "****" + String(digits.suffix(4))
    }

    static func makeSmsDraft(
        number: String, body: String, emergencyStopped: Bool
    ) -> SmsDraft? {
        guard !emergencyStopped, !hasSecret(body) else {
            return nil
        }
        let clean = scrub(body)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return nil }
        return SmsDraft(
            maskedNumber: maskNumber(number), body: clean,
            state: .waiting)
    }

    /// Approval never sends by itself: the approved draft
    /// is handed to the user's own app from the inbox.
    static func decideSmsDraft(
        _ draft: SmsDraft, approve: Bool
    ) -> SmsDraft {
        guard draft.state == .waiting else { return draft }
        var next = draft
        next.state = approve ? .approvedReady : .rejected
        return next
    }

    // MARK: Life concierge (6 categories, draft only)
    struct LifeCategory: Equatable {
        let id: String
        let label: String
        let gate: String
    }
    static let lifeCategories: [LifeCategory] = [
        LifeCategory(id: "reservation", label: "予約",
            gate: "実予約は承認後にのみ実行します（準備中）。"),
        LifeCategory(id: "inquiry", label: "問い合わせ",
            gate: "送信は承認後にのみ実行します（準備中）。"),
        LifeCategory(id: "refund", label: "返金・交渉の下書き",
            gate: "送信・電話は承認後にのみ実行します（準備中）。"),
        LifeCategory(id: "order", label: "注文",
            gate: "実決済は承認後にのみ実行します（準備中）。"),
        LifeCategory(id: "plan-review", label: "料金見直し",
            gate: "プラン変更は承認後にのみ実行します（準備中）。"),
        LifeCategory(id: "schedule",
            label: "相手のAUREAと日程調整",
            gate: "相手への送信は承認後にのみ実行します（準備中）。"),
    ]
    static let lifeTitle = "私生活代行（下書き・準備中）"
    struct Draft: Equatable {
        var text: String
        var executed: Bool = false
    }

    static func lifeDraft(
        categoryId: String, detail: String
    ) -> Draft? {
        guard let cat = lifeCategories.first(
            where: { $0.id == categoryId }) else { return nil }
        let clean = detail.trimmingCharacters(
            in: .whitespacesAndNewlines)
        guard !clean.isEmpty, clean.count <= 500,
              !hasSecret(clean) else { return nil }
        return Draft(text:
            "【\(cat.label)の下書き】\n\(scrub(clean))\n" +
            "確認事項: 内容・相手・金額・日時を承認前に" +
            "確認してください。\n\(cat.gate)")
    }

    // MARK: Meeting assistant (consent, device-only)
    static let meetingTitle = "会議アシスタント（準備中）"
    static let meetingNote =
        "録音・記録は同意必須・端末内のみです。" +
        "実録音と送信は準備中で、ここではメモから" +
        "議事録・約束・タスクの下書きだけを作ります。"
    static let promiseWords = [
        "送ります", "送付", "提出", "共有します",
        "確認します", "対応します", "用意します"]
    static let decisionWords = [
        "決定", "決まりました", "にします", "で進めます"]

    static func meetingDraft(
        consent: Bool, emergencyStopped: Bool,
        notes: String, privateQuestion: String
    ) -> Draft? {
        guard consent, !emergencyStopped,
              !hasSecret(notes),
              !hasSecret(privateQuestion) else { return nil }
        let lines = notes.split(separator: "\n").map {
            $0.trimmingCharacters(in: .whitespaces)
        }.filter { !$0.isEmpty }
        guard !lines.isEmpty else { return nil }
        let promises = lines.filter { line in
            promiseWords.contains { line.contains($0) } }
        let decisions = lines.filter { line in
            decisionWords.contains { line.contains($0) } }
        // Private questions never enter the minutes.
        let decisionsText: String = decisions.isEmpty
            ? "なし"
            : decisions.map { scrub($0) }
                .joined(separator: " / ")
        let promisesText: String = promises.isEmpty
            ? "なし"
            : promises.map { scrub($0) }
                .joined(separator: " / ")
        var text = "【議事録の下書き】\n決定事項: "
        text += decisionsText
        text += "\n約束・タスク候補: "
        text += promisesText
        text += "\n送付メールは下書きまでで、"
        text += "送信は承認後にのみ進みます（準備中）。"
        return Draft(text: text)
    }

    // MARK: Agent-dedicated 15
    enum DedicatedStatus: String {
        case live, partial, preparing
        var label: String {
            switch self {
            case .live: return "利用可能"
            case .partial: return "一部利用可能・残り準備中"
            case .preparing: return "準備中"
            }
        }
    }
    struct DedicatedItem: Equatable {
        let n: Int
        let label: String
        let status: DedicatedStatus
        let gate: String
    }
    static let dedicated: [DedicatedItem] = [
        DedicatedItem(n: 1, label: "専用メールアドレス",
            status: .live,
            gate: "送信は内容確認のうえで進めます。"),
        DedicatedItem(n: 2, label: "専用電話番号・SMS",
            status: .preparing,
            gate: "有料プラン特典・価格未決定・実回線は準備中。"),
        DedicatedItem(n: 3, label: "専用決済残高・上限・承認",
            status: .preparing,
            gate: "実残高・実支払いは承認ゲート必須（準備中）。"),
        DedicatedItem(n: 4, label: "専用カレンダー・日程調整",
            status: .partial,
            gate: "送信・予定確定は承認後にのみ（準備中）。"),
        DedicatedItem(n: 5, label: "専用ブラウザ・ログイン保管庫",
            status: .preparing,
            gate: "平文保存・自動入力はしません（準備中）。"),
        DedicatedItem(n: 6, label: "専用PCサーバー・常時稼働",
            status: .preparing,
            gate: "実ホスト割り当て・契約は判断待ち（準備中）。"),
        DedicatedItem(n: 7, label: "専用記憶・学習・性格",
            status: .partial,
            gate: "秘密情報は記憶に入れません。"),
        DedicatedItem(n: 8, label: "相手のAUREAとの交渉・調整",
            status: .partial,
            gate: "約束・金額の確定は承認後にのみ進めます。"),
        DedicatedItem(n: 9, label: "作業履歴・取り消し・監査記録",
            status: .partial,
            gate: "取り消し可否は実行前に表示します。"),
        DedicatedItem(n: 10, label: "緊急停止・権限カテゴリ",
            status: .partial,
            gate: "緊急停止中は操作・送信・決済を実行しません。"),
        DedicatedItem(n: 11, label: "専用SNSアカウント運用下書き",
            status: .partial,
            gate: "自動投稿はしません。投稿は承認後にのみ。"),
        DedicatedItem(n: 12, label: "専用ウォレット・売上受け取り",
            status: .preparing,
            gate: "秘密鍵は扱いません。実受け取りは準備中。"),
        DedicatedItem(n: 13, label: "会議メモ・約束抽出",
            status: .preparing,
            gate: "録音は同意必須・端末内のみ（準備中）。"),
        DedicatedItem(n: 14, label: "私生活代行（予約・返金交渉）",
            status: .preparing,
            gate: "実電話・実決済・実予約は承認必須（準備中）。"),
        DedicatedItem(n: 15, label: "連携プラグイン100種",
            status: .partial,
            gate: "接続は同意必須。準備中は接続できません。"),
    ]
    static let dedicatedTitle = "エージェント専用15件"

    static func dedicatedSummary() -> String {
        let live = dedicated.filter { $0.status == .live }.count
        let partial = dedicated.filter {
            $0.status == .partial }.count
        let prep = dedicated.filter {
            $0.status == .preparing }.count
        return "利用可能\(live)件／一部利用可能\(partial)件／" +
            "準備中\(prep)件（全\(dedicated.count)件）"
    }

    static func dedicatedLines() -> String {
        dedicated.map { item in
            "\(item.n). \(item.label)（\(item.status.label)）\n" +
                "　\(item.gate)"
        }.joined(separator: "\n")
    }

    static let permissionCategories = [
        "送信", "決済", "電話・SMS", "PC操作", "投稿", "削除"]

    /// Default: approval required. Emergency stop wins.
    static func canExecute(
        emergencyStopped: Bool, category: String,
        approved: Bool
    ) -> Bool {
        if emergencyStopped { return false }
        if !permissionCategories.contains(category) {
            return false
        }
        return approved
    }
}
