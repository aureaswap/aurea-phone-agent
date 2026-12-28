// スマホAI改善4件 (2026-12-27, 準備中): ①アプリの
// 手順を覚える ⑤先回り提案 ⑥声の割り込み・相づち
// ⑦オフライン最低限（メモ・リマインダー・簡単な会話）。
// Pure logic only, tested. Existing engines stay in
// charge: a remembered recipe is handed to the normal
// operation path (approval gate + emergency stop
// unchanged), offline held work still follows
// AureaOfflineMode, and voice reading keeps the fixed
// AUREA=オーリア dictionary in AureaSpeechReading.
import Foundation

enum AureaImprove7 {
    static let preparingLabel = "準備中"
    static let menuTitle =
        "覚えた手順・先回り・オフライン（準備中）"

    // MARK: - 1. アプリを覚えさせる

    struct Recipe: Codable, Equatable, Identifiable {
        var id: String
        var appName: String
        var title: String
        /// One phrase that replays it, e.g.
        /// 「ロピアでいつもの」.
        var trigger: String
        var steps: [String]
        /// "template" (built-in) or "user" (taught).
        var source: String
        /// Sharing is opt-in only, default off, and
        /// personal information is never included.
        var shareOptIn: Bool
    }

    static let recipesKey = "aurea.improve7.recipes.v1"

    /// Built-in templates for popular apps. Generic
    /// screen operation is the base; a template only
    /// names the usual route, it never buys or sends.
    static let templates: [Recipe] = [
        Recipe(
            id: "tpl-ropia", appName: "ロピア",
            title: "ロピアでいつもの買い物準備",
            trigger: "ロピアでいつもの",
            steps: [
                "ロピアのアプリを開く",
                "今日のチラシとクーポンを確認する",
                "いつもの買い物リストと見比べて、"
                    + "安いものをメモする",
                "買うものをリストにまとめて報告する",
                "注文・購入に進む場合は承認カードで止まる",
            ],
            source: "template", shareOptIn: false),
        Recipe(
            id: "tpl-gyomu", appName: "業務スーパー",
            title: "業務スーパーでいつもの買い物準備",
            trigger: "業務スーパーでいつもの",
            steps: [
                "業務スーパーのアプリを開く",
                "特売と新商品を確認する",
                "いつもの買い物リストと見比べて、"
                    + "必要なものをメモする",
                "買うものをリストにまとめて報告する",
                "注文・購入に進む場合は承認カードで止まる",
            ],
            source: "template", shareOptIn: false),
        Recipe(
            id: "tpl-generic-shop", appName: "買い物アプリ",
            title: "買い物アプリのいつもの手順",
            trigger: "買い物アプリでいつもの",
            steps: [
                "指定の買い物アプリを開く",
                "クーポンとセールを確認する",
                "いつもの商品を検索して価格を比べる",
                "候補をリストにまとめて報告する",
                "注文・購入に進む場合は承認カードで止まる",
            ],
            source: "template", shareOptIn: false),
    ]

    private static let secretWords = [
        "パスワード", "暗証番号", "カード番号",
        "認証コード", "秘密鍵", "password",
    ]

    /// Personal / secret-looking text must never be
    /// stored in a recipe step or shared.
    static func containsPersonalInfo(_ text: String)
        -> Bool
    {
        let t = text.lowercased()
        if secretWords.contains(where: { t.contains($0) }) {
            return true
        }
        let patterns = [
            "[\\w.+-]+@[\\w-]+(\\.[\\w-]+)+",
            "0\\d{1,4}[- ]\\d{2,4}[- ]\\d{4}",
            "\\d{12,}",
        ]
        return patterns.contains {
            t.range(of: $0,
                    options: .regularExpression) != nil
        }
    }

    /// Validation errors for a taught recipe; empty
    /// means it may be saved on this device.
    static func validate(_ r: Recipe) -> [String] {
        var errors: [String] = []
        if r.appName.trimmingCharacters(
            in: .whitespaces).isEmpty {
            errors.append("アプリ名を入れてください")
        }
        if r.trigger.trimmingCharacters(
            in: .whitespaces).isEmpty {
            errors.append("一言の合言葉を入れてください")
        }
        let steps = r.steps
            .map { $0.trimmingCharacters(
                in: .whitespaces) }
            .filter { !$0.isEmpty }
        if steps.isEmpty {
            errors.append("手順を1つ以上入れてください")
        }
        if steps.count > 20 {
            errors.append("手順は20個までです")
        }
        let all = ([r.appName, r.title, r.trigger]
            + steps).joined(separator: "\n")
        if containsPersonalInfo(all) {
            errors.append(
                "パスワード・電話番号・メール等の"
                    + "個人情報は手順に入れられません")
        }
        return errors
    }

    static func cleaned(_ r: Recipe) -> Recipe {
        var out = r
        out.appName = r.appName.trimmingCharacters(
            in: .whitespaces)
        out.title = r.title.trimmingCharacters(
            in: .whitespaces)
        if out.title.isEmpty {
            out.title = out.appName + "の手順"
        }
        out.trigger = r.trigger.trimmingCharacters(
            in: .whitespaces)
        out.steps = r.steps
            .map { $0.trimmingCharacters(
                in: .whitespaces) }
            .filter { !$0.isEmpty }
        return out
    }

    /// Insert or replace by id; invalid recipes and
    /// the built-in templates are never overwritten.
    static func upsert(
        _ recipe: Recipe, into list: [Recipe]
    ) -> [Recipe]? {
        let r = cleaned(recipe)
        guard validate(r).isEmpty,
              r.source == "user" else { return nil }
        var out = list.filter { $0.id != r.id }
        out.append(r)
        return Array(out.suffix(50))
    }

    static func encodeRecipes(_ list: [Recipe])
        -> String
    {
        guard let data = try? JSONEncoder()
            .encode(list) else { return "" }
        return String(data: data, encoding: .utf8) ?? ""
    }

    static func decodeRecipes(_ raw: String?)
        -> [Recipe]
    {
        guard let raw, !raw.isEmpty,
              let data = raw.data(using: .utf8),
              let list = try? JSONDecoder().decode(
                [Recipe].self, from: data)
        else { return [] }
        return list.filter {
            $0.source == "user" && validate($0).isEmpty
        }
    }

    static func loadUserRecipes(
        defaults: UserDefaults = .standard
    ) -> [Recipe] {
        decodeRecipes(
            defaults.string(forKey: recipesKey))
    }

    static func saveUserRecipes(
        _ list: [Recipe],
        defaults: UserDefaults = .standard
    ) {
        defaults.set(encodeRecipes(list),
                     forKey: recipesKey)
    }

    /// 「ロピアでいつもの」one phrase replays the
    /// recipe. User recipes win over templates.
    static func matchRecipe(
        _ text: String, userRecipes: [Recipe]
    ) -> Recipe? {
        let t = text.trimmingCharacters(
            in: .whitespacesAndNewlines)
        guard !t.isEmpty,
              !t.contains("覚えた手順「") else {
            return nil
        }
        for r in userRecipes + templates {
            if !r.trigger.isEmpty, t.contains(r.trigger) {
                return r
            }
            if t.contains(r.appName),
               t.contains("いつもの") {
                return r
            }
        }
        return nil
    }

    static func stepNeedsApproval(_ step: String)
        -> Bool
    {
        ["購入", "注文", "決済", "支払", "送信",
         "削除", "予約", "契約"].contains {
            step.contains($0)
        }
    }

    /// Goal handed to the existing operation engine.
    /// Approval steps stay behind the approval card.
    static func executionGoal(_ r: Recipe) -> String {
        var lines = [
            "覚えた手順「\(r.title)」を実行して。",
            "アプリ: \(r.appName)。画面を確認しながら"
                + "次の手順を順に進めて。",
        ]
        for (i, s) in r.steps.enumerated() {
            let gate = stepNeedsApproval(s)
                ? "（承認が必要）" : ""
            lines.append("\(i + 1). \(s)\(gate)")
        }
        lines.append(
            "購入・送信・削除・決済・予約・契約に"
                + "当たる操作は、実行前に承認カードで"
                + "止めて。緊急停止はいつでも有効。")
        return lines.joined(separator: "\n")
    }

    /// Share text only when the user opted in and no
    /// personal information is present. Nothing is
    /// sent by this function; it only builds text.
    static func shareText(_ r: Recipe) -> String? {
        guard r.shareOptIn else { return nil }
        let all = ([r.appName, r.title, r.trigger]
            + r.steps).joined(separator: "\n")
        guard !containsPersonalInfo(all) else {
            return nil
        }
        return "アプリ: \(r.appName)\n"
            + "合言葉: \(r.trigger)\n"
            + r.steps.enumerated().map {
                "\($0.offset + 1). \($0.element)"
            }.joined(separator: "\n")
    }

    // MARK: - 5. 先回り提案

    enum SuggestContext: String, Equatable {
        case shopping, travel, morning, home, unknown
    }

    struct SuggestSettings: Equatable {
        var enabled = true
        var maxPerDay = 3
        var minIntervalHours = 3
        /// Location-derived context is used only
        /// with explicit consent. Default off.
        var locationConsent = false
    }

    enum SuggestSuppressed: String, Equatable {
        case disabled, quietHours, dailyCap, tooSoon
        case locationNoConsent, noContext
    }

    enum SuggestDecision: Equatable {
        case suggest(String)
        case suppressed(SuggestSuppressed)
    }

    static let suggestSettingsKey =
        "aurea.improve7.suggest.v1"

    static func suggestionText(
        _ context: SuggestContext
    ) -> String? {
        switch context {
        case .shopping:
            return "買い物中ですね。いつものリストと"
                + "クーポンを先に確認しましょうか？"
                + "「ロピアでいつもの」のように一言で"
                + "覚えた手順も実行できます。"
        case .travel:
            return "移動中ですね。到着時刻と乗り換え、"
                + "帰りの予定をまとめて確認しましょうか？"
        case .morning:
            return "おはようございます。今日の予定と"
                + "リマインダーを先にまとめましょうか？"
        case .home:
            return "家に着きましたね。今日のメモと"
                + "明日の準備を確認しましょうか？"
        case .unknown:
            return nil
        }
    }

    /// Frequency-capped, quiet at night, OFF-able.
    /// `hour` is local hour 0-23, supplied by caller.
    static func decideSuggestion(
        context: SuggestContext,
        contextFromLocation: Bool,
        settings: SuggestSettings,
        hour: Int,
        shownToday: Int,
        hoursSinceLast: Double?
    ) -> SuggestDecision {
        guard settings.enabled else {
            return .suppressed(.disabled)
        }
        if contextFromLocation,
           !settings.locationConsent {
            return .suppressed(.locationNoConsent)
        }
        guard let text = suggestionText(context) else {
            return .suppressed(.noContext)
        }
        if hour >= 22 || hour < 7 {
            return .suppressed(.quietHours)
        }
        if shownToday >= max(0, settings.maxPerDay) {
            return .suppressed(.dailyCap)
        }
        if let hoursSinceLast,
           hoursSinceLast
               < Double(max(0, settings
                   .minIntervalHours)) {
            return .suppressed(.tooSoon)
        }
        return .suggest(text)
    }

    // MARK: - 6. 声の自然さと割り込み

    /// Default voice label (existing persona default).
    static let defaultVoiceLabel = "自然で人間らしい声"
    /// Fixed reading; the dictionary itself lives in
    /// AureaSpeechReading.normalize.
    static let brandReading = "オーリア"

    enum BargeDecision: String, Equatable {
        /// Stop speaking now and listen.
        case stopNow
        /// User backchannel (うん等): keep speaking.
        case keepSpeakingBackchannel
        /// Real interruption: stop and handle it.
        case interruptAndHandle
        case keepSpeaking
        case handle
    }

    private static let stopWords = [
        "止めて", "とめて", "ちょっと待って",
        "待って", "ストップ", "やめて",
    ]
    private static let backchannels = [
        "うん", "うんうん", "へえ", "なるほど",
        "そうなんだ", "はい", "ええ", "ふーん",
    ]

    static func isBackchannel(_ text: String) -> Bool {
        var t = text.trimmingCharacters(
            in: .whitespacesAndNewlines)
        while let last = t.last,
              "。！!？?、".contains(last) {
            t.removeLast()
        }
        return backchannels.contains(t)
    }

    /// While AUREA speaks: a stop word always stops,
    /// a backchannel never interrupts, a real
    /// utterance interrupts only when barge-in is on.
    static func decideBargeIn(
        heard: String, speaking: Bool,
        bargeInEnabled: Bool,
        emergencyStopped: Bool
    ) -> BargeDecision {
        let t = heard.trimmingCharacters(
            in: .whitespacesAndNewlines)
        if t.isEmpty { return .keepSpeaking }
        if stopWords.contains(where: { t == $0 })
            || t == "緊急停止" {
            return .stopNow
        }
        if speaking, isBackchannel(t) {
            return .keepSpeakingBackchannel
        }
        if emergencyStopped {
            // Conversation may continue; operations
            // stay blocked by the existing gate.
            return speaking && bargeInEnabled
                ? .interruptAndHandle : .handle
        }
        if speaking {
            return bargeInEnabled && t.count >= 4
                ? .interruptAndHandle : .keepSpeaking
        }
        return .handle
    }

    /// AUREA's own backchannel while the user talks
    /// for a while: short, spaced, never a reply.
    static func assistantBackchannel(
        userSpeakingSeconds: Double,
        secondsSinceLast: Double?,
        turnIndex: Int
    ) -> String? {
        guard userSpeakingSeconds >= 8 else {
            return nil
        }
        if let secondsSinceLast, secondsSinceLast < 10 {
            return nil
        }
        let phrases = ["うん", "うんうん", "へえ",
                       "なるほど"]
        return phrases[abs(turnIndex) % phrases.count]
    }

    // MARK: - 7. オフライン最低限

    struct OfflineItem: Codable, Equatable,
        Identifiable
    {
        var id: String
        /// "memo" or "reminder".
        var kind: String
        var text: String
        var createdMs: Int64
        var dueMs: Int64?
        var done: Bool
        /// False until synced after reconnect with
        /// the user's approval tap. Never auto-sent.
        var synced: Bool
    }

    static let offlineItemsKey =
        "aurea.improve7.offlineItems.v1"
    static let maxOfflineItems = 200

    static func addOfflineItem(
        kind: String, text: String, nowMs: Int64,
        dueMs: Int64?, into list: [OfflineItem]
    ) -> [OfflineItem]? {
        let t = text.trimmingCharacters(
            in: .whitespacesAndNewlines)
        guard !t.isEmpty,
              kind == "memo" || kind == "reminder",
              !containsPersonalInfo(t) else {
            return nil
        }
        var out = list
        out.append(OfflineItem(
            id: "off-\(nowMs)-\(list.count)",
            kind: kind, text: String(t.prefix(500)),
            createdMs: nowMs, dueMs: dueMs,
            done: false, synced: false))
        return Array(out.suffix(maxOfflineItems))
    }

    static func dueReminders(
        _ list: [OfflineItem], nowMs: Int64
    ) -> [OfflineItem] {
        list.filter {
            $0.kind == "reminder" && !$0.done
                && ($0.dueMs ?? Int64.max) <= nowMs
        }
    }

    static func pendingSync(
        _ list: [OfflineItem]
    ) -> [OfflineItem] {
        list.filter { !$0.synced }
    }

    /// Sync is proposed after reconnect and marked
    /// only on the user's approval tap, online.
    static func maySync(
        online: Bool, approved: Bool,
        emergencyStopped: Bool
    ) -> Bool {
        online && approved && !emergencyStopped
    }

    static func markSynced(
        _ list: [OfflineItem]
    ) -> [OfflineItem] {
        list.map {
            var item = $0
            item.synced = true
            return item
        }
    }

    static func encodeOfflineItems(
        _ list: [OfflineItem]
    ) -> String {
        guard let data = try? JSONEncoder()
            .encode(list) else { return "" }
        return String(data: data, encoding: .utf8) ?? ""
    }

    static func decodeOfflineItems(_ raw: String?)
        -> [OfflineItem]
    {
        guard let raw, !raw.isEmpty,
              let data = raw.data(using: .utf8),
              let list = try? JSONDecoder().decode(
                [OfflineItem].self, from: data)
        else { return [] }
        return Array(list.suffix(maxOfflineItems))
    }

    static func loadOfflineItems(
        defaults: UserDefaults = .standard
    ) -> [OfflineItem] {
        decodeOfflineItems(
            defaults.string(forKey: offlineItemsKey))
    }

    static func saveOfflineItems(
        _ list: [OfflineItem],
        defaults: UserDefaults = .standard
    ) {
        defaults.set(encodeOfflineItems(list),
                     forKey: offlineItemsKey)
    }

    struct LocalResult: Equatable {
        var reply: String
        var items: [OfflineItem]
    }

    /// Offline minimum conversation, on-device only:
    /// memo / reminder capture and recall plus a few
    /// plain replies. Anything else returns nil and
    /// the existing offline hold takes over.
    static func handleLocal(
        _ text: String, items: [OfflineItem],
        nowMs: Int64
    ) -> LocalResult? {
        let t = text.trimmingCharacters(
            in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return nil }

        for prefix in ["メモして", "メモ:", "メモ："] {
            if t.hasPrefix(prefix) {
                let body = String(
                    t.dropFirst(prefix.count))
                    .trimmingCharacters(
                        in: .whitespaces)
                guard let next = addOfflineItem(
                    kind: "memo", text: body,
                    nowMs: nowMs, dueMs: nil,
                    into: items) else {
                    return LocalResult(
                        reply: "そのメモは保存できません"
                            + "でした（個人情報は入れ"
                            + "られません）。",
                        items: items)
                }
                return LocalResult(
                    reply: "メモしました（この端末内・"
                        + "オフラインでも見られます）: "
                        + body,
                    items: next)
            }
        }
        if t.contains("メモ") && (t.contains("見せて")
            || t.contains("教えて")
            || t.contains("一覧")) {
            let memos = items.filter {
                $0.kind == "memo" && !$0.done
            }
            let reply = memos.isEmpty
                ? "メモはまだありません。"
                    + "「メモして ○○」で残せます。"
                : "メモ一覧です。\n" + memos.map {
                    "・\($0.text)"
                }.joined(separator: "\n")
            return LocalResult(reply: reply, items: items)
        }
        if t.contains("リマインダー")
            && (t.contains("見せて")
                || t.contains("教えて")
                || t.contains("一覧")) {
            let rems = items.filter {
                $0.kind == "reminder" && !$0.done
            }
            let reply = rems.isEmpty
                ? "リマインダーはまだありません。"
                : "リマインダー一覧です。\n" + rems.map {
                    "・\($0.text)"
                }.joined(separator: "\n")
            return LocalResult(reply: reply, items: items)
        }
        // 「30分後に薬をリマインドして」style capture.
        if t.contains("リマインド") || t.contains("思い出させ") {
            var due: Int64? = nil
            if let m = t.range(
                of: "(\\d+)分後",
                options: .regularExpression) {
                let digits = t[m].filter(\.isNumber)
                if let n = Int64(digits) {
                    due = nowMs + n * 60_000
                }
            }
            guard let next = addOfflineItem(
                kind: "reminder", text: t,
                nowMs: nowMs, dueMs: due,
                into: items) else {
                return LocalResult(
                    reply: "そのリマインダーは保存"
                        + "できませんでした。",
                    items: items)
            }
            return LocalResult(
                reply: "リマインダーをこの端末に"
                    + "保存しました。電波が戻ったら"
                    + "同期を提案します"
                    + "（自動では送りません）。",
                items: next)
        }
        let greetings: [(String, String)] = [
            ("おはよう", "おはようございます。"
                + "オフラインでもメモとリマインダーは"
                + "使えます。"),
            ("こんにちは", "こんにちは。オフライン中でも"
                + "簡単な会話とメモはできます。"),
            ("こんばんは", "こんばんは。今日のメモを"
                + "残しておきましょうか？"),
            ("ありがとう", "どういたしまして。"),
            ("疲れた", "お疲れさまです。少し休んで"
                + "くださいね。メモしておくことは"
                + "ありますか？"),
        ]
        for (word, reply) in greetings
        where t.contains(word) {
            return LocalResult(reply: reply, items: items)
        }
        return nil
    }
}
