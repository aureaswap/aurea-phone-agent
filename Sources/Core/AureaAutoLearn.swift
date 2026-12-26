import Foundation

/// Autonomous learning (2026-12-26): learns from use.
/// Conversation outcomes (thanks, corrections, explicit
/// 「次から…」 instructions) become procedures with real
/// success/failure counts, kept on-device next to long-term
/// memory and merged into the chat memory payload so the
/// next answer uses them. The improvement loop board
/// (observe -> propose -> prototype -> verify) mirrors the
/// operator loop (market observation every 3 hours,
/// improvement execution every 6 hours). Secrets are never
/// learned. Account sync is in preparation.
///
/// Added 2026-12-26 (source only, sections stay 準備中
/// until real-device E2E): (1) unanswered-question refill
/// queue (weak / researched / repeat counts, source URL,
/// queued -> learned), (2) operation-failure patterns
/// (app / reason / fix that worked / count, surfaced
/// before the next try; approval gate and emergency stop
/// unchanged, never auto-executed), (3) explicit
/// preference / tone / phrasing learning (reply length,
/// call name, tone, favourite phrasing; newest statement
/// wins) plus requested-work-type counts, (4) hour-of-day
/// x app habit counts with suggestion cards only (never
/// auto-executed), (5) SNS post reaction learning (real
/// likes / views / bookmarks as reported, aggregated by
/// post type; nothing invented, no boost ordering).
enum AureaAutoLearn {
    static let title = "自律学習"
    static let preparing = "準備中"
    static let note =
        "会話のたびに、うまくいったこと・いかなかったこと・" +
        "教わった手順を覚えます。覚えた内容は次回から自動で" +
        "活かされ、ここで確認・修正・削除できます。" +
        "パスワード・キー・本人確認情報は学習しません。"
    static let loopNote =
        "改善ループ: 市場観察は3時間ごと、改善の実行は" +
        "6時間ごとに回ります。案は市場観察→改善案→試作→" +
        "検証の4段階を進み、検証できたものだけ出します。"
    static let syncNote =
        "アカウント同期は準備中です。学習内容はこの端末の" +
        "中だけに保存します。"
    static let empty =
        "まだ何も覚えていません。いつも通り話すだけ。" +
        "「ありがとう」「違う」が学習になります。"
    static let stages = ["市場観察", "改善案", "試作", "検証"]
    static let maxProcs = 100
    static let maxLoop = 60
    static let maxGaps = 100
    static let maxOpFails = 100
    static let maxPrefs = 50
    static let maxWorkTypes = 50
    static let maxHabits = 200
    static let maxSnsPosts = 200
    /// New sections are source-only until real-device
    /// E2E, so their headers keep the 準備中 mark.
    static let gapTitle = "答えられなかった質問の補充"
    static let opFailTitle = "操作失敗パターン"
    static let prefTitle = "好み・口調・よく使う言い方"
    static let habitTitle = "時間帯・よく使うアプリの提案"
    static let snsTitle = "SNS投稿の反応"
    static let gapNote =
        "答えられなかった・弱かった質問を補充待ちにし、" +
        "調べたら出典URLと一緒に学習済みにします。" +
        "同じ質問がまた来たら再発として数えます。"
    static let opFailNote =
        "失敗したアプリ・理由・直った手順を覚え、次回は" +
        "先回りして表示します。勝手には実行しません。" +
        "承認と緊急停止はいつも通り効きます。"
    static let prefNote =
        "明示的に言われた好みだけ覚えます。短くと詳しく" +
        "のように衝突したら、新しい方が勝ちます。"
    static let habitNote =
        "時間帯とアプリの実数から提案カードだけ出します。" +
        "自動では実行しません。"
    static let snsNote =
        "投稿のいいね・閲覧・ブックマークの実数だけ記録し、" +
        "伸びた型を集計します。数字は作りません。" +
        "ブースト注文はしません。"

    /// 16言語ラベル（画面は既存画面と同じく日本語表示）。
    /// Rows: title, procedures, success rate, outcomes,
    /// memories, loop, gap queue, operation failures,
    /// preferences, habit suggestions, SNS reactions.
    static let labels: [String: [String]] = [
        "en": ["Autonomous learning", "Learned procedures", "Success rate", "Outcomes", "Memories", "Improvement loop", "Unanswered questions", "Operation failures", "Preferences & tone", "Habit suggestions", "SNS reactions"],
        "ja": ["自律学習", "覚えた手順", "成功率", "成功・失敗", "長期記憶", "改善ループ", "答えられなかった質問の補充", "操作失敗パターン", "好み・口調・よく使う言い方", "時間帯・よく使うアプリの提案", "SNS投稿の反応"],
        "zh-cn": ["自主学习", "已学流程", "成功率", "成败", "长期记忆", "改进循环", "未答问题补充", "操作失败模式", "偏好与语气", "时段习惯建议", "SNS反响"],
        "zh-tw": ["自主學習", "已學流程", "成功率", "成敗", "長期記憶", "改進循環", "未答問題補充", "操作失敗模式", "偏好與語氣", "時段習慣建議", "SNS反響"],
        "ko": ["자율 학습", "배운 절차", "성공률", "성공·실패", "장기 기억", "개선 루프", "답 못한 질문 보충", "조작 실패 패턴", "선호·말투", "시간대 습관 제안", "SNS 반응"],
        "es": ["Aprendizaje autónomo", "Procedimientos", "Éxito", "Resultados", "Memoria", "Bucle de mejora", "Preguntas sin respuesta", "Fallos de operación", "Preferencias y tono", "Sugerencias por horario", "Reacciones SNS"],
        "fr": ["Apprentissage autonome", "Procédures", "Réussite", "Résultats", "Mémoire", "Boucle d'amélioration", "Questions sans réponse", "Échecs d'opération", "Préférences et ton", "Suggestions par horaire", "Réactions SNS"],
        "de": ["Autonomes Lernen", "Verfahren", "Erfolgsquote", "Ergebnisse", "Gedächtnis", "Verbesserungsschleife", "Unbeantwortete Fragen", "Bedienfehler", "Vorlieben & Ton", "Vorschläge nach Uhrzeit", "SNS-Reaktionen"],
        "pt": ["Aprendizado autônomo", "Procedimentos", "Sucesso", "Resultados", "Memória", "Loop de melhoria", "Perguntas sem resposta", "Falhas de operação", "Preferências e tom", "Sugestões por horário", "Reações SNS"],
        "ru": ["Автономное обучение", "Процедуры", "Успех", "Исходы", "Память", "Цикл улучшений", "Вопросы без ответа", "Сбои операций", "Предпочтения и тон", "Подсказки по времени", "Реакции SNS"],
        "ar": ["التعلم الذاتي", "الإجراءات", "النجاح", "النتائج", "الذاكرة", "حلقة التحسين", "أسئلة بلا إجابة", "أخطاء التشغيل", "التفضيلات والنبرة", "اقتراحات حسب الوقت", "تفاعل SNS"],
        "hi": ["स्वायत्त सीखना", "तरीके", "सफलता", "परिणाम", "स्मृति", "सुधार लूप", "बिना उत्तर प्रश्न", "संचालन विफलता", "पसंद और लहजा", "समय अनुसार सुझाव", "SNS प्रतिक्रिया"],
        "id": ["Pembelajaran otonom", "Prosedur", "Keberhasilan", "Hasil", "Memori", "Loop perbaikan", "Pertanyaan belum terjawab", "Kegagalan operasi", "Preferensi & nada", "Saran menurut jam", "Reaksi SNS"],
        "vi": ["Học tự chủ", "Quy trình", "Thành công", "Kết quả", "Ký ức", "Vòng cải tiến", "Câu hỏi chưa trả lời", "Lỗi thao tác", "Sở thích & giọng điệu", "Gợi ý theo giờ", "Phản ứng SNS"],
        "th": ["การเรียนรู้อัตโนมัติ", "ขั้นตอน", "ความสำเร็จ", "ผลลัพธ์", "ความจำ", "วงจรปรับปรุง", "คำถามที่ตอบไม่ได้", "รูปแบบการทำงานล้มเหลว", "ความชอบและน้ำเสียง", "คำแนะนำตามเวลา", "ปฏิกิริยา SNS"],
        "tr": ["Özerk öğrenme", "Usuller", "Başarı", "Sonuçlar", "Hafıza", "İyileştirme döngüsü", "Cevapsız sorular", "İşlem hataları", "Tercih ve üslup", "Saate göre öneriler", "SNS tepkileri"],
    ]

    struct Proc: Codable, Equatable {
        var title: String
        var note: String = ""
        var src: String = "chat"
        var ok: Int = 0
        var fail: Int = 0
        var ts: Double = 0
    }

    struct LoopItem: Codable, Equatable {
        var title: String
        var stage: Int = 0
        var ts: Double = 0
    }

    /// (1) Unanswered-question refill queue entry.
    /// status is "queued" until researched, then
    /// "learned" with the source URL kept beside it.
    struct Gap: Codable, Equatable {
        var question: String
        var sourceURL: String = ""
        var status: String = "queued"
        var weak: Int = 0
        var researched: Int = 0
        var repeats: Int = 0
        var ts: Double = 0
    }

    /// (2) One operation-failure pattern.
    struct OpFail: Codable, Equatable {
        var app: String
        var reason: String
        var fix: String = ""
        var count: Int = 1
        var ts: Double = 0
    }

    /// (3) One explicit preference. key is replyLength /
    /// callName / tone / phrase; newest statement wins.
    struct Pref: Codable, Equatable {
        var key: String
        var value: String
        var count: Int = 1
        var ts: Double = 0
    }

    /// (3) Requested-work-type count (real requests).
    struct WorkType: Codable, Equatable {
        var name: String
        var count: Int = 1
        var ts: Double = 0
    }

    /// (4) Hour-of-day x app usage count.
    struct Habit: Codable, Equatable {
        var hour: Int
        var app: String
        var count: Int = 1
        var ts: Double = 0
    }

    /// (5) One SNS post with its real reported numbers.
    struct SnsPost: Codable, Equatable {
        var title: String
        var likes: Int = 0
        var views: Int = 0
        var bookmarks: Int = 0
        var ts: Double = 0
    }

    struct State: Codable, Equatable {
        var procs: [Proc] = []
        var loop: [LoopItem] = []
        var gaps: [Gap] = []
        var opFails: [OpFail] = []
        var prefs: [Pref] = []
        var workTypes: [WorkType] = []
        var habits: [Habit] = []
        var snsPosts: [SnsPost] = []
        var ok: Int = 0
        var fail: Int = 0
        var turns: Int = 0
        var lastTopic: String = ""
        var lastTs: Double = 0
        var rate: Int? {
            ok + fail == 0 ? nil : ok * 100 / (ok + fail)
        }

        init() {}

        private enum CodingKeys: String, CodingKey {
            case procs, loop, gaps, opFails, prefs
            case workTypes, habits, snsPosts
            case ok, fail, turns, lastTopic, lastTs
        }

        /// Missing keys (state saved before the five
        /// added sections) decode as empty, never fail.
        init(from decoder: Decoder) throws {
            let c = try decoder.container(
                keyedBy: CodingKeys.self)
            procs = try c.decodeIfPresent(
                [Proc].self, forKey: .procs) ?? []
            loop = try c.decodeIfPresent(
                [LoopItem].self, forKey: .loop) ?? []
            gaps = try c.decodeIfPresent(
                [Gap].self, forKey: .gaps) ?? []
            opFails = try c.decodeIfPresent(
                [OpFail].self, forKey: .opFails) ?? []
            prefs = try c.decodeIfPresent(
                [Pref].self, forKey: .prefs) ?? []
            workTypes = try c.decodeIfPresent(
                [WorkType].self, forKey: .workTypes) ?? []
            habits = try c.decodeIfPresent(
                [Habit].self, forKey: .habits) ?? []
            snsPosts = try c.decodeIfPresent(
                [SnsPost].self, forKey: .snsPosts) ?? []
            ok = try c.decodeIfPresent(
                Int.self, forKey: .ok) ?? 0
            fail = try c.decodeIfPresent(
                Int.self, forKey: .fail) ?? 0
            turns = try c.decodeIfPresent(
                Int.self, forKey: .turns) ?? 0
            lastTopic = try c.decodeIfPresent(
                String.self, forKey: .lastTopic) ?? ""
            lastTs = try c.decodeIfPresent(
                Double.self, forKey: .lastTs) ?? 0
        }
    }

    static func encode(_ state: State) -> String {
        guard let data = try? JSONEncoder().encode(state),
              let s = String(data: data, encoding: .utf8)
        else { return "" }
        return s
    }

    static func decode(_ raw: String?) -> State {
        guard let raw, !raw.isEmpty,
              let data = raw.data(using: .utf8),
              var state = try? JSONDecoder().decode(
                State.self, from: data)
        else { return State() }
        state.procs = Array(state.procs.filter {
            !$0.title.isEmpty &&
            !AureaLongTermMemory.looksSecret($0.title) &&
            !AureaLongTermMemory.looksSecret($0.note)
        }.prefix(maxProcs))
        state.loop = Array(state.loop.filter {
            !$0.title.isEmpty &&
            !AureaLongTermMemory.looksSecret($0.title)
        }.prefix(maxLoop))
        state.gaps = Array(state.gaps.filter {
            !$0.question.isEmpty &&
            !AureaLongTermMemory.looksSecret($0.question) &&
            !AureaLongTermMemory.looksSecret($0.sourceURL)
        }.map { g in
            var g = g
            if g.status != "learned" { g.status = "queued" }
            g.weak = max(0, g.weak)
            g.researched = max(0, g.researched)
            g.repeats = max(0, g.repeats)
            return g
        }.prefix(maxGaps))
        state.opFails = Array(state.opFails.filter {
            !$0.app.isEmpty && !$0.reason.isEmpty &&
            !AureaLongTermMemory.looksSecret($0.app) &&
            !AureaLongTermMemory.looksSecret($0.reason) &&
            !AureaLongTermMemory.looksSecret($0.fix)
        }.map { o in
            var o = o
            o.count = max(1, o.count)
            return o
        }.prefix(maxOpFails))
        state.prefs = Array(state.prefs.filter {
            !$0.key.isEmpty && !$0.value.isEmpty &&
            !AureaLongTermMemory.looksSecret($0.value)
        }.prefix(maxPrefs))
        state.workTypes = Array(state.workTypes.filter {
            !$0.name.isEmpty
        }.prefix(maxWorkTypes))
        state.habits = Array(state.habits.filter {
            (0...23).contains($0.hour) && !$0.app.isEmpty &&
            !AureaLongTermMemory.looksSecret($0.app)
        }.prefix(maxHabits))
        state.snsPosts = Array(state.snsPosts.filter {
            !$0.title.isEmpty &&
            !AureaLongTermMemory.looksSecret($0.title)
        }.map { p in
            var p = p
            p.likes = max(0, p.likes)
            p.views = max(0, p.views)
            p.bookmarks = max(0, p.bookmarks)
            return p
        }.prefix(maxSnsPosts))
        return state
    }

    private static func clean(_ s: String,
                              _ n: Int = 280) -> String {
        let t = s.split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
        return String(t.prefix(n))
    }

    private static func matches(_ pattern: String,
                                _ s: String) -> Bool {
        s.range(of: pattern,
                options: [.regularExpression,
                          .caseInsensitive]) != nil
    }

    private static func firstGroup(
        _ pattern: String, _ s: String
    ) -> String? {
        guard let re = try? NSRegularExpression(
                pattern: pattern,
                options: [.caseInsensitive]),
              let m = re.firstMatch(
                in: s, range: NSRange(s.startIndex..., in: s)),
              m.numberOfRanges > 1,
              let r = Range(m.range(at: 1), in: s)
        else { return nil }
        return String(s[r])
    }

    static func learnProcedure(
        _ state: State, title: String, note: String = "",
        src: String = "manual",
        now: Double = Date().timeIntervalSince1970
    ) -> State {
        let t = clean(title, 160)
        let n = clean(note)
        guard !t.isEmpty,
              !AureaLongTermMemory.looksSecret(t),
              !AureaLongTermMemory.looksSecret(n)
        else { return state }
        var next = state
        if let i = next.procs.firstIndex(where: {
            $0.title.lowercased() == t.lowercased()
        }) {
            if !n.isEmpty { next.procs[i].note = n }
            next.procs[i].ts = now
        } else {
            next.procs.insert(
                Proc(title: t, note: n, src: src, ts: now),
                at: 0)
            next.procs = Array(next.procs.prefix(maxProcs))
        }
        next.lastTs = now
        return next
    }

    static func recordOutcome(
        _ state: State, ok: Bool, topic: String,
        note: String = "",
        now: Double = Date().timeIntervalSince1970
    ) -> State {
        let t = clean(topic, 80)
        guard !t.isEmpty,
              !AureaLongTermMemory.looksSecret(t)
        else { return state }
        var next = learnProcedure(state, title: t, note: note,
                                  src: "chat", now: now)
        if let i = next.procs.firstIndex(where: {
            $0.title.lowercased() == t.lowercased()
        }) {
            if ok { next.procs[i].ok += 1 }
            else { next.procs[i].fail += 1 }
            next.procs[i].ts = now
        }
        if ok { next.ok += 1 } else { next.fail += 1 }
        next.lastTs = now
        return next
    }

    private static func normalized(_ s: String) -> String {
        clean(s, 200).lowercased()
            .trimmingCharacters(
                in: CharacterSet(charactersIn: "？?。.！! "))
    }

    private static func secretFree(_ parts: [String]) -> Bool {
        parts.allSatisfy {
            !AureaLongTermMemory.looksSecret($0)
        }
    }

    // MARK: - (1) Unanswered-question refill queue

    static func enqueueGap(
        _ state: State, question: String,
        sourceURL: String = "",
        now: Double = Date().timeIntervalSince1970
    ) -> State {
        let q = clean(question, 200)
        let url = clean(sourceURL, 300)
        guard !q.isEmpty, secretFree([q, url])
        else { return state }
        var next = state
        if let i = next.gaps.firstIndex(where: {
            normalized($0.question) == normalized(q)
        }) {
            next.gaps[i].weak += 1
            if !url.isEmpty { next.gaps[i].sourceURL = url }
            next.gaps[i].ts = now
        } else {
            next.gaps.insert(
                Gap(question: q, sourceURL: url,
                    weak: 1, ts: now), at: 0)
            next.gaps = Array(next.gaps.prefix(maxGaps))
        }
        next.lastTs = now
        return next
    }

    static func markGapLearned(
        _ state: State, index: Int, sourceURL: String = "",
        now: Double = Date().timeIntervalSince1970
    ) -> State {
        var next = state
        let url = clean(sourceURL, 300)
        guard next.gaps.indices.contains(index),
              secretFree([url]) else { return state }
        next.gaps[index].status = "learned"
        next.gaps[index].researched += 1
        if !url.isEmpty {
            next.gaps[index].sourceURL = url
        }
        next.gaps[index].ts = now
        next.lastTs = now
        return next
    }

    /// A repeated question bumps the matching gap's
    /// repeat count (queued or learned alike).
    static func noteGapRepeat(
        _ state: State, question: String,
        now: Double = Date().timeIntervalSince1970
    ) -> State {
        let q = normalized(question)
        guard q.count >= 4 else { return state }
        var next = state
        var hit = false
        for i in next.gaps.indices
        where normalized(next.gaps[i].question) == q {
            next.gaps[i].repeats += 1
            next.gaps[i].ts = now
            hit = true
        }
        if hit { next.lastTs = now }
        return next
    }

    // MARK: - (2) Operation-failure patterns

    static func recordOpFailure(
        _ state: State, app: String, reason: String,
        fix: String = "",
        now: Double = Date().timeIntervalSince1970
    ) -> State {
        let a = clean(app, 60)
        let r = clean(reason, 200)
        let f = clean(fix, 200)
        guard !a.isEmpty, !r.isEmpty,
              secretFree([a, r, f]) else { return state }
        var next = state
        if let i = next.opFails.firstIndex(where: {
            $0.app.lowercased() == a.lowercased() &&
            normalized($0.reason) == normalized(r)
        }) {
            next.opFails[i].count += 1
            if !f.isEmpty { next.opFails[i].fix = f }
            next.opFails[i].ts = now
        } else {
            next.opFails.insert(
                OpFail(app: a, reason: r, fix: f, ts: now),
                at: 0)
            next.opFails = Array(
                next.opFails.prefix(maxOpFails))
        }
        next.lastTs = now
        return next
    }

    /// Advance warning shown before the next try.
    /// Display only: approval gate and emergency stop
    /// stay in charge, nothing runs from here.
    static func opFailWarnings(
        _ state: State, query: String
    ) -> [String] {
        let q = grams(query)
        return state.opFails.filter { o in
            query.lowercased()
                .contains(o.app.lowercased()) ||
            !grams(o.reason + " " + o.fix)
                .intersection(q).isEmpty
        }.sorted { $0.count > $1.count }
            .prefix(3)
            .map { o in
                "操作失敗の先回り: " + o.app + "で「" +
                o.reason + "」が" + "\(o.count)回" +
                (o.fix.isEmpty
                 ? "。直った手順はまだ未記録"
                 : "。直った手順は「" + o.fix + "」") +
                "。実行前に確認し、承認なしに実行しない"
            }
            .filter { !AureaLongTermMemory.looksSecret($0) }
    }

    // MARK: - (3) Preferences, tone, work types

    static func setPref(
        _ state: State, key: String, value: String,
        now: Double = Date().timeIntervalSince1970
    ) -> State {
        let k = clean(key, 40)
        let v = clean(value, 120)
        guard !k.isEmpty, !v.isEmpty, secretFree([v])
        else { return state }
        var next = state
        // Newest explicit statement wins the conflict.
        if let i = next.prefs.firstIndex(where: {
            $0.key == k
        }) {
            next.prefs[i].value = v
            next.prefs[i].count += 1
            next.prefs[i].ts = now
        } else {
            next.prefs.insert(
                Pref(key: k, value: v, ts: now), at: 0)
            next.prefs = Array(next.prefs.prefix(maxPrefs))
        }
        next.lastTs = now
        return next
    }

    static func prefLabel(_ key: String) -> String {
        switch key {
        case "replyLength": return "返事の長さ"
        case "callName": return "呼び方"
        case "tone": return "口調"
        case "phrase": return "よく使う言い方"
        default: return key
        }
    }

    static func recordWorkType(
        _ state: State, name: String,
        now: Double = Date().timeIntervalSince1970
    ) -> State {
        let n = clean(name, 40)
        guard !n.isEmpty, secretFree([n]) else { return state }
        var next = state
        if let i = next.workTypes.firstIndex(where: {
            $0.name == n
        }) {
            next.workTypes[i].count += 1
            next.workTypes[i].ts = now
        } else {
            next.workTypes.insert(
                WorkType(name: n, ts: now), at: 0)
            next.workTypes = Array(
                next.workTypes.prefix(maxWorkTypes))
        }
        next.lastTs = now
        return next
    }

    private static let workTypeRules: [(String, String)] = [
        ("表作成", "表を|表に|一覧表|スプレッドシート"),
        ("メール作成", "メール文|メールを書|返信文"),
        ("翻訳", "翻訳|訳して"),
        ("要約", "要約|まとめて"),
        ("画像作成", "画像を(作|描)|イラスト"),
        ("SNS投稿文", "投稿文|ツイート文|SNS.*文"),
        ("調べもの", "調べて|調査"),
        ("プログラム", "コード|プログラム|スクリプト"),
        ("予定・リマインド", "リマインド|予定を|思い出させて"),
        ("文章作成", "文章を書|文を書いて|作文"),
    ]

    static func workType(of text: String) -> String? {
        workTypeRules.first {
            matches($0.1, text)
        }?.0
    }

    // MARK: - (4) Hour x app habits, suggestions only

    /// Known app names counted from explicit mentions.
    static let knownApps: [(String, String)] = [
        ("LINE", "LINE|ライン"),
        ("Instagram", "Instagram|インスタ"),
        ("YouTube", "YouTube|ユーチューブ"),
        ("TikTok", "TikTok|ティックトック"),
        ("Safari", "Safari|サファリ"),
        ("メール", "メールアプリ|メールを開"),
        ("カレンダー", "カレンダー"),
        ("写真", "写真アプリ|写真を開"),
        ("設定", "設定アプリ|設定を開"),
        ("マップ", "マップ|地図アプリ"),
        ("メモ", "メモアプリ|メモを開"),
        ("天気", "天気アプリ|天気を開"),
        ("音楽", "音楽アプリ|音楽をかけて"),
        ("X", "Xで|Xを|Xの投稿|Twitter|ツイッター"),
    ]

    static func mentionedApp(_ text: String) -> String? {
        knownApps.first { matches($0.1, text) }?.0
    }

    static func recordHabit(
        _ state: State, hour: Int, app: String,
        now: Double = Date().timeIntervalSince1970
    ) -> State {
        let a = clean(app, 60)
        guard (0...23).contains(hour), !a.isEmpty,
              secretFree([a]) else { return state }
        var next = state
        if let i = next.habits.firstIndex(where: {
            $0.hour == hour && $0.app == a
        }) {
            next.habits[i].count += 1
            next.habits[i].ts = now
        } else {
            next.habits.insert(
                Habit(hour: hour, app: a, ts: now), at: 0)
            next.habits = Array(
                next.habits.prefix(maxHabits))
        }
        next.lastTs = now
        return next
    }

    /// Suggestion cards for this hour from real counts.
    /// Proposal text only; never executes anything.
    static func habitSuggestions(
        _ state: State, hour: Int
    ) -> [String] {
        state.habits.filter { $0.hour == hour }
            .sorted {
                $0.count != $1.count
                    ? $0.count > $1.count : $0.ts > $1.ts
            }
            .prefix(3)
            .map {
                "\($0.hour)時台は\($0.app)を" +
                "\($0.count)回使っています。" +
                "開きますか？（提案だけ・自動実行なし）"
            }
    }

    // MARK: - (5) SNS post reactions

    static func recordSnsPost(
        _ state: State, title: String, likes: Int,
        views: Int, bookmarks: Int,
        now: Double = Date().timeIntervalSince1970
    ) -> State {
        let t = clean(title, 160)
        guard !t.isEmpty, secretFree([t])
        else { return state }
        var next = state
        let post = SnsPost(
            title: t, likes: max(0, likes),
            views: max(0, views),
            bookmarks: max(0, bookmarks), ts: now)
        if let i = next.snsPosts.firstIndex(where: {
            normalized($0.title) == normalized(t)
        }) {
            next.snsPosts[i] = post
        } else {
            next.snsPosts.insert(post, at: 0)
            next.snsPosts = Array(
                next.snsPosts.prefix(maxSnsPosts))
        }
        next.lastTs = now
        return next
    }

    static func snsPostType(_ title: String) -> String {
        if matches("[？?]|なぜ|どうして|どう思う", title) {
            return "質問型"
        }
        if matches("やってみた|使ってみた|試した", title) {
            return "体験型"
        }
        if matches("開始|リリース|公開|発表|登場", title) {
            return "告知型"
        }
        if matches("[0-9０-９]", title) { return "数字型" }
        return "その他"
    }

    struct SnsTypeStat: Equatable {
        var type: String
        var posts: Int
        var likes: Int
        var views: Int
        var bookmarks: Int
    }

    /// Real totals per post type, best first. Averages
    /// are shown by the view from these totals only.
    static func snsTypeStats(_ state: State)
        -> [SnsTypeStat] {
        var byType: [String: SnsTypeStat] = [:]
        for post in state.snsPosts {
            let type = snsPostType(post.title)
            var stat = byType[type] ?? SnsTypeStat(
                type: type, posts: 0, likes: 0,
                views: 0, bookmarks: 0)
            stat.posts += 1
            stat.likes += post.likes
            stat.views += post.views
            stat.bookmarks += post.bookmarks
            byType[type] = stat
        }
        return byType.values.sorted {
            let a = $0.likes + $0.bookmarks
            let b = $1.likes + $1.bookmarks
            return a != b ? a > b : $0.views > $1.views
        }
    }

    // MARK: - Delete / reset per section

    static func removeGap(_ state: State,
                          index: Int) -> State {
        var next = state
        guard next.gaps.indices.contains(index)
        else { return state }
        next.gaps.remove(at: index)
        return next
    }

    static func removeOpFail(_ state: State,
                             index: Int) -> State {
        var next = state
        guard next.opFails.indices.contains(index)
        else { return state }
        next.opFails.remove(at: index)
        return next
    }

    static func removePref(_ state: State,
                           index: Int) -> State {
        var next = state
        guard next.prefs.indices.contains(index)
        else { return state }
        next.prefs.remove(at: index)
        return next
    }

    static func removeWorkType(_ state: State,
                               index: Int) -> State {
        var next = state
        guard next.workTypes.indices.contains(index)
        else { return state }
        next.workTypes.remove(at: index)
        return next
    }

    static func removeHabit(_ state: State,
                            index: Int) -> State {
        var next = state
        guard next.habits.indices.contains(index)
        else { return state }
        next.habits.remove(at: index)
        return next
    }

    static func removeSnsPost(_ state: State,
                              index: Int) -> State {
        var next = state
        guard next.snsPosts.indices.contains(index)
        else { return state }
        next.snsPosts.remove(at: index)
        return next
    }

    static func clearGaps(_ state: State) -> State {
        var next = state
        next.gaps = []
        return next
    }

    static func clearOpFails(_ state: State) -> State {
        var next = state
        next.opFails = []
        return next
    }

    static func clearPrefs(_ state: State) -> State {
        var next = state
        next.prefs = []
        next.workTypes = []
        return next
    }

    static func clearHabits(_ state: State) -> State {
        var next = state
        next.habits = []
        return next
    }

    static func clearSnsPosts(_ state: State) -> State {
        var next = state
        next.snsPosts = []
        return next
    }

    private static let praise =
        "ありがとう|助かった|いいね|完璧|その通り|バッチリ|" +
        "thank(s| you)|great|perfect|exactly|that worked"
    private static let correct =
        "違う|ちがう|そうじゃない|間違い|まちがい|直して|" +
        "やり直し|うまくいかない|できない|エラー|" +
        "that's wrong|not that|try again|didn't work"
    private static let teach = [
        "(?:次から|いつも|毎回)(.{2,120})",
        "(?:手順|やり方)(?:は|：|:)\\s*(.{2,160})",
        "(?:from now on|always)\\s+(.{2,120})",
    ]

    private static func metric(
        _ label: String, _ s: String
    ) -> Int? {
        guard let g = firstGroup(
            "(?:" + label + ")\\s*[:：]?\\s*([0-9０-９,]+)", s)
        else { return nil }
        let digits = g.unicodeScalars.map { scalar -> String in
            if (0xFF10...0xFF19).contains(scalar.value) {
                return String(scalar.value - 0xFF10)
            }
            return String(scalar)
        }.joined().replacingOccurrences(of: ",", with: "")
        return Int(digits)
    }

    /// Learn from one user message; never consumes it.
    /// The five added sections learn only from explicit
    /// statements / reported real numbers; secrets are
    /// refused by the guard above. `hour` is the local
    /// hour for habit counting (injectable for tests).
    static func capture(
        _ state: State, text: String,
        now: Double = Date().timeIntervalSince1970,
        hour: Int? = nil
    ) -> State {
        let s = clean(text, 1000)
        guard !s.isEmpty,
              !AureaLongTermMemory.looksSecret(s)
        else { return state }
        var next = state
        for pattern in teach {
            if let g = firstGroup(pattern, s) {
                next = learnProcedure(next, title: g,
                                      src: "chat", now: now)
                break
            }
        }

        // Explicit reports for the five sections. A pure
        // report does not become the new topic.
        var reportOnly = false
        let quoted = firstGroup("「(.{2,160})」", s)
        let sourceURL = firstGroup(
            "(https?://[^\\s、。）)]+)", s) ?? ""

        // (1) Weak / unanswered -> refill queue;
        // researched -> learned with its source URL.
        if matches("調べた|調べ終わった|学習済みにして", s),
           !next.gaps.isEmpty {
            let index = quoted.flatMap { q in
                next.gaps.firstIndex {
                    normalized($0.question) ==
                        normalized(q)
                }
            } ?? next.gaps.firstIndex {
                $0.status == "queued"
            } ?? 0
            next = markGapLearned(
                next, index: index,
                sourceURL: sourceURL, now: now)
            reportOnly = true
        } else if matches(
            "答えられなかった|答えられてない|" +
            "分からなかった|わからなかった|弱かった|" +
            "調べておいて|調べといて|調べてほしい", s) {
            let question = quoted
                ?? (next.lastTopic.isEmpty
                    ? s : next.lastTopic)
            next = enqueueGap(
                next, question: question,
                sourceURL: sourceURL, now: now)
            reportOnly = true
        }

        // (2) Operation failure report with app / reason
        // / fix that worked. Display-only learning; the
        // approval gate and emergency stop are untouched.
        if matches("操作失敗|失敗した|できなかった", s),
           let app = mentionedApp(s)
               ?? firstGroup(
                   "操作失敗[:：]\\s*([^\\s/、]{1,30})", s) {
            let reason = firstGroup(
                "理由は([^。]{2,120})", s)
                ?? firstGroup(
                    "失敗した[:：]?([^。]{2,80})", s)
                ?? "操作に失敗"
            let fix = firstGroup(
                "(?:直った手順は|直し方は|解決策は)" +
                "([^。]{2,120})", s) ?? ""
            next = recordOpFailure(
                next, app: app, reason: reason,
                fix: fix, now: now)
            reportOnly = true
        }

        // (5) SNS reaction report with real numbers.
        if matches("投稿", s),
           metric("いいね", s) != nil ||
           metric("閲覧|表示回数", s) != nil ||
           metric("ブックマーク", s) != nil {
            let title = quoted ?? firstGroup(
                "投稿[:：]\\s*(.{2,80}?)" +
                "(?=\\s*(?:いいね|閲覧|表示回数|" +
                "ブックマーク)|$)", s)
            if let title {
                next = recordSnsPost(
                    next, title: title,
                    likes: metric("いいね", s) ?? 0,
                    views: metric("閲覧|表示回数", s) ?? 0,
                    bookmarks:
                        metric("ブックマーク", s) ?? 0,
                    now: now)
                reportOnly = true
            }
        }

        // (3) Explicit preferences only; newest wins.
        if matches(
            "(?:返事|回答|答え)は?(?:もっと)?" +
            "(?:短く|短めに|簡潔に)|" +
            "(?:もっと)?短くして|いつも短く", s) {
            next = setPref(next, key: "replyLength",
                           value: "短く", now: now)
            reportOnly = true
        } else if matches(
            "(?:返事|回答|答え)は?(?:もっと)?" +
            "(?:詳しく|長く|長めに)|" +
            "(?:もっと)?詳しくして|いつも詳しく", s) {
            next = setPref(next, key: "replyLength",
                           value: "詳しく", now: now)
            reportOnly = true
        }
        if let call = firstGroup(
            "([^\\s、。]{1,20})と呼んで", s) {
            next = setPref(next, key: "callName",
                           value: call + "と呼ぶ", now: now)
            reportOnly = true
        }
        if let tone = firstGroup(
            "(丁寧に|カジュアルに|敬語で|タメ口で)" +
            "(?:話して|返して|お願い|して)", s) {
            next = setPref(next, key: "tone",
                           value: tone, now: now)
            reportOnly = true
        }
        if let phrase = firstGroup(
            "「(.{2,60})」(?:って|と)(?:言って|言う)", s) {
            next = setPref(next, key: "phrase",
                           value: phrase, now: now)
            reportOnly = true
        }

        if matches(praise, s), !reportOnly,
           !next.lastTopic.isEmpty {
            next = recordOutcome(next, ok: true,
                                 topic: next.lastTopic,
                                 now: now)
        } else if matches(correct, s),
                  !next.lastTopic.isEmpty {
            var note = ""
            if let g = firstGroup("[、,]\\s*(.{2,120})$", s),
               !matches(correct, g) {
                note = clean(g)
            }
            next = recordOutcome(next, ok: false,
                                 topic: next.lastTopic,
                                 note: note, now: now)
        } else if !reportOnly {
            // (1) Same question again: count the repeat
            // before it becomes the current topic.
            next = noteGapRepeat(next, question: s,
                                 now: now)
            // (3) Requested work type, (4) hour x app.
            if let type = workType(of: s) {
                next = recordWorkType(next, name: type,
                                      now: now)
            }
            if let app = mentionedApp(s) {
                let h = hour ?? Calendar.current
                    .component(
                        .hour,
                        from: Date(
                            timeIntervalSince1970: now))
                next = recordHabit(next, hour: h,
                                   app: app, now: now)
            }
            next.turns += 1
            next.lastTopic = clean(s, 80)
            next.lastTs = now
        }
        return next
    }

    private static func grams(_ s: String) -> Set<String> {
        let t = Array(s.lowercased().filter { !$0.isWhitespace })
        guard t.count >= 2 else { return [] }
        return Set((0..<(t.count - 1)).map {
            String(t[$0...$0 + 1])
        })
    }

    /// Learned procedures relevant to the query, for chat,
    /// mixed with explicit preferences (always) and
    /// operation-failure advance warnings (when relevant).
    /// This is the memory payload merged in
    /// AureaServerClient.chat.
    static func payload(_ state: State,
                        query: String) -> [String] {
        let prefLines = state.prefs.prefix(4).map {
            "好み: " + prefLabel($0.key) + "は" + $0.value
        }
        let warnings = opFailWarnings(state, query: query)
        let q = grams(query)
        var scored: [(proc: Proc, score: Int)] = []
        for p in state.procs {
            var score = grams(p.title + " " + p.note)
                .intersection(q).count
            score += (p.ok - p.fail) * 2
            if p.src == "manual" { score += 3 }
            if score > 0 && p.ok >= p.fail {
                scored.append((proc: p, score: score))
            }
        }
        scored.sort {
            $0.score != $1.score
                ? $0.score > $1.score
                : $0.proc.ts > $1.proc.ts
        }
        var procLines: [String] = []
        for entry in scored.prefix(4) {
            let p = entry.proc
            var line = "学んだ手順: " + p.title
            if !p.note.isEmpty {
                line += "（" + p.note + "）"
            }
            line += " [成功\(p.ok)/失敗\(p.fail)]"
            if !AureaLongTermMemory.looksSecret(line) {
                procLines.append(line)
            }
        }
        return Array((prefLines + warnings + procLines)
            .filter {
                !AureaLongTermMemory.looksSecret($0)
            }
            .prefix(10))
    }

    static func addLoop(
        _ state: State, title: String,
        now: Double = Date().timeIntervalSince1970
    ) -> State {
        let t = clean(title, 160)
        guard !t.isEmpty,
              !AureaLongTermMemory.looksSecret(t)
        else { return state }
        var next = state
        next.loop.insert(LoopItem(title: t, stage: 0, ts: now),
                         at: 0)
        next.loop = Array(next.loop.prefix(maxLoop))
        next.lastTs = now
        return next
    }

    static func advanceLoop(_ state: State,
                            index: Int) -> State {
        var next = state
        guard next.loop.indices.contains(index),
              next.loop[index].stage < 3 else { return state }
        next.loop[index].stage += 1
        next.loop[index].ts = Date().timeIntervalSince1970
        return next
    }

    static func removeLoop(_ state: State,
                           index: Int) -> State {
        var next = state
        guard next.loop.indices.contains(index)
        else { return state }
        next.loop.remove(at: index)
        return next
    }

    static func removeProc(_ state: State,
                           index: Int) -> State {
        var next = state
        guard next.procs.indices.contains(index)
        else { return state }
        next.procs.remove(at: index)
        return next
    }
}
