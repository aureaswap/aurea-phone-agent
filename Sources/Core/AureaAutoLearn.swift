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

    /// 16言語ラベル（画面は既存画面と同じく日本語表示）。
    static let labels: [String: [String]] = [
        "en": ["Autonomous learning", "Learned procedures", "Success rate", "Outcomes", "Memories", "Improvement loop"],
        "ja": ["自律学習", "覚えた手順", "成功率", "成功・失敗", "長期記憶", "改善ループ"],
        "zh-cn": ["自主学习", "已学流程", "成功率", "成败", "长期记忆", "改进循环"],
        "zh-tw": ["自主學習", "已學流程", "成功率", "成敗", "長期記憶", "改進循環"],
        "ko": ["자율 학습", "배운 절차", "성공률", "성공·실패", "장기 기억", "개선 루프"],
        "es": ["Aprendizaje autónomo", "Procedimientos", "Éxito", "Resultados", "Memoria", "Bucle de mejora"],
        "fr": ["Apprentissage autonome", "Procédures", "Réussite", "Résultats", "Mémoire", "Boucle d'amélioration"],
        "de": ["Autonomes Lernen", "Verfahren", "Erfolgsquote", "Ergebnisse", "Gedächtnis", "Verbesserungsschleife"],
        "pt": ["Aprendizado autônomo", "Procedimentos", "Sucesso", "Resultados", "Memória", "Loop de melhoria"],
        "ru": ["Автономное обучение", "Процедуры", "Успех", "Исходы", "Память", "Цикл улучшений"],
        "ar": ["التعلم الذاتي", "الإجراءات", "النجاح", "النتائج", "الذاكرة", "حلقة التحسين"],
        "hi": ["स्वायत्त सीखना", "तरीके", "सफलता", "परिणाम", "स्मृति", "सुधार लूप"],
        "id": ["Pembelajaran otonom", "Prosedur", "Keberhasilan", "Hasil", "Memori", "Loop perbaikan"],
        "vi": ["Học tự chủ", "Quy trình", "Thành công", "Kết quả", "Ký ức", "Vòng cải tiến"],
        "th": ["การเรียนรู้อัตโนมัติ", "ขั้นตอน", "ความสำเร็จ", "ผลลัพธ์", "ความจำ", "วงจรปรับปรุง"],
        "tr": ["Özerk öğrenme", "Usuller", "Başarı", "Sonuçlar", "Hafıza", "İyileştirme döngüsü"],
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

    struct State: Codable, Equatable {
        var procs: [Proc] = []
        var loop: [LoopItem] = []
        var ok: Int = 0
        var fail: Int = 0
        var turns: Int = 0
        var lastTopic: String = ""
        var lastTs: Double = 0
        var rate: Int? {
            ok + fail == 0 ? nil : ok * 100 / (ok + fail)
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
        var next = learnProcedure(state, t, note: note,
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

    /// Learn from one user message; never consumes it.
    static func capture(
        _ state: State, text: String,
        now: Double = Date().timeIntervalSince1970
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
        if matches(praise, s), !next.lastTopic.isEmpty {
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
        } else {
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

    /// Learned procedures relevant to the query, for chat.
    static func payload(_ state: State,
                        query: String) -> [String] {
        let q = grams(query)
        return state.procs.map { p -> (Proc, Int) in
            var score = grams(p.title + " " + p.note)
                .intersection(q).count
            score += (p.ok - p.fail) * 2
            if p.src == "manual" { score += 3 }
            return (p, score)
        }.filter { $0.1 > 0 && $0.0.ok >= $0.0.fail }
            .sorted {
                $0.1 != $1.1 ? $0.1 > $1.1 : $0.0.ts > $1.0.ts
            }
            .prefix(4)
            .map {
                "学んだ手順: " + $0.0.title +
                ($0.0.note.isEmpty ? "" : "（" + $0.0.note + "）") +
                " [成功\($0.0.ok)/失敗\($0.0.fail)]"
            }
            .filter { !AureaLongTermMemory.looksSecret($0) }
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
