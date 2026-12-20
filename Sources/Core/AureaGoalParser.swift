// AUREA Phone Agent goal parsing (added 2026-12-19, Apache-2.0 fork
// modification). Swift port of the Android client's GoalParser: splits
// compound goals (「メモを開いてテストと入力して」) into app / tap label /
// type text / deterministic action, and guards against tapping the goal
// text echoed back from our own instruction field.
import Foundation

struct AureaParsedGoal {
    var appName: String?
    var tapLabel: String?
    var typeText: String?
    /// "swipe_up" (scroll down), "swipe_down" (scroll up) or "back".
    var action: String?
}

enum AureaGoalParser {
    private static func groups(_ pattern: String, _ text: String) -> [String]? {
        guard let re = try? NSRegularExpression(pattern: pattern),
              let m = re.firstMatch(in: text, range: NSRange(text.startIndex..., in: text))
        else { return nil }
        return (0..<m.numberOfRanges).map { i in
            guard let r = Range(m.range(at: i), in: text) else { return "" }
            return String(text[r])
        }
    }

    /// Browser names as spoken/typed -> the app name to open.
    /// A bare 「ブラウザ」 means Safari (the system browser).
    private static func browserApp(_ name: String) -> String {
        switch name.lowercased() {
        case "chrome", "クローム", "グーグルクローム": return "Chrome"
        default: return "Safari"
        }
    }

    private static func clean(_ name: String) -> String {
        name.trimmingCharacters(in: CharacterSet(charactersIn: "「」\"' \t\n"))
    }

    static func parse(_ goal: String) -> AureaParsedGoal {
        var g = goal.trimmingCharacters(in: .whitespacesAndNewlines)
        while g.hasSuffix("。") || g.hasSuffix(".") { g.removeLast() }
        g = g.trimmingCharacters(in: .whitespacesAndNewlines)
        if g.isEmpty { return AureaParsedGoal() }
        // Voice transcripts arrive spaced ("Safari で 天気 を 検索して")
        // or with kana browser names; normalize like the server does.
        g = g.replacingOccurrences(of: "さふぁーり", with: "サファリ")
            .replacingOccurrences(of: "さふぁり", with: "サファリ")
            .replacingOccurrences(of: "くろーむ", with: "クローム")
        if let re = try? NSRegularExpression(
            pattern: "([ぁ-ヿ㐀-鿿])\\s+") {
            g = re.stringByReplacingMatches(
                in: g, range: NSRange(g.startIndex..., in: g),
                withTemplate: "$1")
        }
        if let re = try? NSRegularExpression(
            pattern: "\\s+([ぁ-ヿ㐀-鿿])") {
            g = re.stringByReplacingMatches(
                in: g, range: NSRange(g.startIndex..., in: g),
                withTemplate: "$1")
        }
        // Folder/file goals are the server folder flow's: never
        // pre-open a nonexistent app named e.g. "ダウンロードフォルダ"
        // (Spotlight search would strand the run before the loop).
        if g.contains("フォルダ") ||
            groups(#"^(ファイル|マイファイル)で.+を(検索して|検索し|探して)$"#, g) != nil {
            return AureaParsedGoal()
        }

        // Order matters: compound forms before single forms.
        let rules: [(String, ([String]) -> AureaParsedGoal)] = [
            // 「Safariで天気を検索して」: open that browser, search query.
            (#"(?i)^(Safari|Chrome|サファリ|クローム|グーグルクローム|ブラウザ)で(.+?)を(?:検索して|検索し|検索|調べて|調べ|ググって|ググり)$"#,
             { AureaParsedGoal(appName: browserApp($0[1]), typeText: clean($0[2])) }),
            (#"^(.+?)を(?:開いて|開き|起動して|起動し)[、,]?\s*(.+?)を(?:タップして|タップし|押して|押し|クリックして|クリックし)$"#,
             { AureaParsedGoal(appName: clean($0[1]), tapLabel: clean($0[2])) }),
            (#"(?i)^open\s+(.+?)\s+and\s+tap\s+(.+)$"#,
             { AureaParsedGoal(appName: clean($0[1]), tapLabel: clean($0[2])) }),
            (#"^(.+?)を(?:開いて|開き|起動して|起動し)[、,]?\s*(.+?)(?:と|を)(?:入力して|入力し|書いて|書き|タイプして|タイプし)$"#,
             { AureaParsedGoal(appName: clean($0[1]), typeText: clean($0[2])) }),
            (#"(?i)^open\s+(.+?)\s+and\s+type\s+(.+)$"#,
             { AureaParsedGoal(appName: clean($0[1]), typeText: clean($0[2])) }),
            (#"^(.+?)を(?:開いて|開き|起動して|起動し)[、,]?\s*(下|上)(?:に|へ)?(?:スクロールして|スクロールし|スクロール|スワイプして|スワイプし)$"#,
             { AureaParsedGoal(appName: clean($0[1]), action: $0[2] == "下" ? "swipe_up" : "swipe_down") }),
            (#"^(.+?)を(?:開いて|開き|起動して|起動し)[、,]?\s*(?:戻って|戻る|バックして|バックし)$"#,
             { AureaParsedGoal(appName: clean($0[1]), action: "back") }),
            (#"(?i)^open\s+(.+?)\s+and\s+scroll\s+(down|up)$"#,
             { AureaParsedGoal(appName: clean($0[1]), action: $0[2].lowercased() == "down" ? "swipe_up" : "swipe_down") }),
            (#"(?i)^open\s+(.+?)\s+and\s+(?:go\s+)?back$"#,
             { AureaParsedGoal(appName: clean($0[1]), action: "back") }),
            (#"^(下|上)(?:に|へ)?(?:スクロールして|スクロールし|スクロール|スワイプして|スワイプし)$"#,
             { AureaParsedGoal(action: $0[1] == "下" ? "swipe_up" : "swipe_down") }),
            (#"^(?:戻って|戻る|バックして)$"#, { _ in AureaParsedGoal(action: "back") }),
            (#"(?i)^(Safari|Chrome|サファリ|クローム|ブラウザ)で(?:戻って|戻る|バックして)$"#,
             { _ in AureaParsedGoal(action: "back") }),
            (#"(?i)^scroll\s+(down|up)$"#,
             { AureaParsedGoal(action: $0[1].lowercased() == "down" ? "swipe_up" : "swipe_down") }),
            (#"(?i)^(?:go\s+)?back$"#, { _ in AureaParsedGoal(action: "back") }),
            (#"^(.+?)を(?:開いて|開き|起動して|起動し)$"#,
             { AureaParsedGoal(appName: clean($0[1])) }),
            (#"^(.+?)を(?:タップして|タップし|押して|押し|クリックして|クリックし)$"#,
             { AureaParsedGoal(tapLabel: clean($0[1])) }),
            (#"^(.+?)(?:と|を)(?:入力して|入力し|書いて|書き|タイプして|タイプし)$"#,
             { AureaParsedGoal(typeText: clean($0[1])) }),
            (#"(?i)^open\s+(.+)$"#, { AureaParsedGoal(appName: clean($0[1])) }),
            (#"(?i)^tap\s+(.+)$"#, { AureaParsedGoal(tapLabel: clean($0[1])) }),
            (#"(?i)^type\s+(.+)$"#, { AureaParsedGoal(typeText: clean($0[1])) }),
        ]
        for (pattern, make) in rules {
            if let g2 = groups(pattern, g) { return make(g2) }
        }
        return AureaParsedGoal()
    }

    /// True when a proposed target is just the goal text echoed back from
    /// our own instruction field. Such targets must never execute.
    static func isGoalEcho(label: String, goal: String) -> Bool {
        let l = label.trimmingCharacters(in: .whitespacesAndNewlines)
        let g = goal.trimmingCharacters(in: .whitespacesAndNewlines)
        if l.isEmpty || g.isEmpty { return false }
        if l == g || l.contains(g) { return true }
        let p = parse(g)
        if let app = p.appName, let tap = p.tapLabel,
           l.contains(app), l.contains(tap),
           l.contains("を開いて") || l.contains("をタップ") { return true }
        if let app = p.appName, p.action != nil, l.contains(app),
           l.contains("を開いて") || l.contains("スクロール") || l.contains("戻って") { return true }
        if let app = p.appName, let type = p.typeText,
           l.contains(app), l.contains(type),
           l.contains("を開いて") || l.contains("と入力") || l.contains("を入力") { return true }
        return false
    }
}
