import Foundation

/// Long-term personal memory (2026-12-26), Mem0-style design kept
/// on-device and separate from the shared learning KB. Facts are
/// extracted only from explicit user statements, grouped by
/// category, conflicts resolve to the newest statement, and only
/// memories relevant to the current message are recalled.
/// Nothing is uploaded; secret-looking text is refused.
/// Server sync is in preparation.
enum AureaLongTermMemory {
    enum Category: String {
        case preference, decision, person, schedule, fact, note
    }

    struct Extracted: Equatable {
        let text: String
        let category: Category
        let key: String
    }

    static func looksSecret(_ s: String) -> Bool {
        let n = s.lowercased()
        let words = ["パスワード", "password", "暗証番号", "秘密鍵",
                     "シードフレーズ", "seed phrase", "apiキー",
                     "api key", "アクセストークン", "認証コード",
                     "カード番号", "マイナンバー"]
        if words.contains(where: { n.contains($0) }) { return true }
        return s.range(of: #"0x[0-9a-fA-F]{64}"#,
                       options: .regularExpression) != nil
    }

    private static func frag(_ s: String) -> String {
        var t = s.trimmingCharacters(
            in: CharacterSet(charactersIn: "、,。. "))
        if t.hasSuffix("です") { t = String(t.dropLast(2)) }
        if t.hasSuffix("だよ") { t = String(t.dropLast(2)) }
        return String(t.prefix(80))
    }

    private struct Rule {
        let category: Category
        let pattern: String
        let make: ([String]) -> String
        let key: ([String]) -> String
    }

    private static let rules: [Rule] = [
        Rule(category: .fact,
             pattern: #"(?:私の名前は|名前は)([^\s、。]{1,30})(?:です|だ|と申します)"#,
             make: { "名前は" + frag($0[1]) }, key: { _ in "name" }),
        Rule(category: .preference,
             pattern: #"([^\s、。]{1,20})と呼んで"#,
             make: { frag($0[1]) + "と呼ぶ" }, key: { _ in "callname" }),
        Rule(category: .fact,
             pattern: #"誕生日は([^\s、。]{1,20})"#,
             make: { "誕生日は" + frag($0[1]) }, key: { _ in "birthday" }),
        Rule(category: .fact,
             pattern: #"([^\s、。]{2,20})に住んで(?:いる|います|る)"#,
             make: { frag($0[1]) + "に住んでいる" }, key: { _ in "home" }),
        Rule(category: .fact,
             pattern: #"(?:私の)?仕事は([^\s、。]{2,30})(?:です|だ)"#,
             make: { "仕事は" + frag($0[1]) }, key: { _ in "work" }),
        Rule(category: .preference,
             pattern: #"(?:私は|僕は|俺は)?([^\s、。？?]{1,30})が(?:大好き|好き)(?:です|だ)?(?:[。、]|$)"#,
             make: { frag($0[1]) + "が好き" },
             key: { "like:" + frag($0[1]).lowercased() }),
        Rule(category: .preference,
             pattern: #"(?:私は|僕は|俺は)?([^\s、。？?]{1,30})(?:が|は)(?:苦手|嫌い|きらい)(?:です|だ)?(?:[。、]|$)"#,
             make: { frag($0[1]) + "は苦手" },
             key: { "like:" + frag($0[1]).lowercased() }),
        Rule(category: .decision,
             pattern: #"([^\s、。]{2,40})に(?:決めた|決めました|決定した)"#,
             make: { frag($0[1]) + "に決めた" }, key: { _ in "" }),
        Rule(category: .person,
             pattern: #"(妻|夫|母|父|娘|息子|友達|友人|彼女|彼氏|上司|同僚)(?:の名前)?は([^\s、。]{1,20})(?:さん)?(?:です|だ)"#,
             make: { $0[1] + "は" + frag($0[2]) + "さん" },
             key: { "person:" + $0[1] }),
        Rule(category: .schedule,
             pattern: #"((?:今日|明日|明後日|今週|来週|今月|来月)[^\s、。]{0,30}?(?:予定|会議|予約|面接|病院|旅行|出張|締切|期限)[^\s、。]{0,20})"#,
             make: { frag($0[1]) }, key: { _ in "" }),
    ]

    static func extract(_ message: String) -> [Extracted] {
        let s = String(message.prefix(1000))
        if s.isEmpty || looksSecret(s) { return [] }
        var out: [Extracted] = []
        for rule in rules {
            guard let re = try? NSRegularExpression(pattern: rule.pattern),
                  let m = re.firstMatch(
                    in: s, range: NSRange(s.startIndex..., in: s))
            else { continue }
            var groups: [String] = []
            for i in 0..<m.numberOfRanges {
                if let r = Range(m.range(at: i), in: s) {
                    groups.append(String(s[r]))
                } else { groups.append("") }
            }
            let text = rule.make(groups)
            if text.count < 3 || text.contains("？") ||
                looksSecret(text) { continue }
            let e = Extracted(text: text, category: rule.category,
                              key: rule.key(groups))
            if !out.contains(where: { $0.text == e.text }) {
                out.append(e)
            }
        }
        return out
    }

    /// Merge extracted facts; newest statement wins conflicts.
    static func merge(notes: [String],
                      extracted: [Extracted])
        -> (notes: [String], saved: [String]) {
        var cur = notes
        var saved: [String] = []
        for e in extracted {
            if e.key.hasPrefix("like:") {
                let subject = String(e.key.dropFirst(5))
                cur.removeAll {
                    $0 == subject + "が好き" || $0 == subject + "は苦手"
                }
            } else if e.key == "home" {
                cur.removeAll { $0.hasSuffix("に住んでいる") }
            } else if e.key == "callname" {
                cur.removeAll { $0.hasSuffix("と呼ぶ") }
            } else if e.key == "name" {
                cur.removeAll { $0.hasPrefix("名前は") }
            } else if e.key == "birthday" {
                cur.removeAll { $0.hasPrefix("誕生日は") }
            } else if e.key == "work" {
                cur.removeAll { $0.hasPrefix("仕事は") }
            } else if e.key.hasPrefix("person:") {
                let p = String(e.key.dropFirst(7)) + "は"
                cur.removeAll { $0.hasPrefix(p) }
            }
            if !cur.contains(e.text) {
                cur.append(e.text)
                saved.append(e.text)
            }
        }
        return (Array(cur.suffix(100)), saved)
    }

    static func capture(notes: [String], message: String)
        -> (notes: [String], saved: [String]) {
        merge(notes: notes, extracted: extract(message))
    }

    private static func grams(_ s: String) -> Set<String> {
        let t = Array(s.lowercased().filter { !$0.isWhitespace })
        guard t.count >= 2 else { return [] }
        return Set((0..<(t.count - 1)).map { String(t[$0...$0 + 1]) })
    }

    /// Relevant memories for the current message.
    static func recallFor(notes: [String], query: String,
                          limit: Int = 8) -> [String] {
        let q = grams(query)
        return notes.map { note -> (String, Int) in
            var score = grams(note).intersection(q).count
            if (note.contains("予定") || note.contains("会議")) &&
                ["予定", "いつ", "明日", "来週", "会議"]
                    .contains(where: { query.contains($0) }) {
                score += 5
            }
            return (note, score)
        }.filter { $0.1 > 0 }
            .sorted { $0.1 > $1.1 }
            .prefix(limit).map { $0.0 }
    }
}
