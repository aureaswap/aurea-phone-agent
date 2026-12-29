// Device-data AI (2026-12-28, preparing): reads text the
// user pastes from a file / table / screen numbers and
// analyses it on this iPhone only. Pure logic, no network
// API: nothing here sends, pays, deletes or signs -- those
// next steps are only classified as 「承認が必要」.
// Permissions are per category and default OFF; while the
// emergency stop is on, new reads are blocked. Personal /
// secret-looking strings are redacted before any summary
// leaves this layer, and an outbound payload is capped at
// 2000 characters with no raw text when a secret was found.
// Trade words never become a recommendation: tendency only,
// with 「投資助言はしません」 stated. Public copy says only
// 「AUREA AIモデル」.
import Foundation

enum AureaDeviceDataAi {
    static let modelLabel = "AUREA AIモデル"
    static let preparing = "準備中"
    static let payloadCap = 2000
    static let bigChangePct = 20.0

    enum Category: String, Codable, CaseIterable {
        case file, table, screen
        var label: String {
            switch self {
            case .file: return "ファイル"
            case .table: return "表"
            case .screen: return "画面"
            }
        }
    }

    /// Per-category read permission, persisted on this
    /// iPhone only (JSON in UserDefaults by the app layer).
    /// Every category defaults OFF.
    final class State: Codable {
        var fileAllowed = false
        var tableAllowed = false
        var screenAllowed = false
        init() {}
        func allowed(_ category: Category) -> Bool {
            switch category {
            case .file: return fileAllowed
            case .table: return tableAllowed
            case .screen: return screenAllowed
            }
        }
        func setAllowed(_ category: Category, _ on: Bool) {
            switch category {
            case .file: fileAllowed = on
            case .table: tableAllowed = on
            case .screen: screenAllowed = on
            }
        }
    }

    static func encode(_ state: State) -> String {
        guard let data = try? JSONEncoder().encode(state),
              let text = String(data: data, encoding: .utf8)
        else { return "" }
        return text
    }

    static func decode(_ text: String?) -> State {
        guard let text, !text.isEmpty,
              let data = text.data(using: .utf8),
              let state = try? JSONDecoder()
                  .decode(State.self, from: data)
        else { return State() }
        return state
    }

    // MARK: - Redaction (personal / secret strings)

    struct Redaction: Equatable {
        var text: String
        var kinds: [String] = []
        var count: Int = 0
        var hasSecret: Bool { count > 0 }
    }

    /// Mask emails, phone numbers, 16-digit card-like
    /// numbers and long token / API-key-like strings.
    /// Order matters: card before phone, email before token.
    static func redact(_ raw: String) -> Redaction {
        var out = Redaction(text: raw)
        let rules: [(String, String, String)] = [
            ("メール",
             "[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}",
             "[メール伏せ字]"),
            ("カード番号",
             "\\b(?:\\d[ -]?){15}\\d\\b",
             "[カード番号伏せ字]"),
            ("電話番号",
             "(?:\\+81[- ]?|0)\\d{1,4}[- ]\\d{1,4}[- ]\\d{3,4}",
             "[電話番号伏せ字]"),
            ("秘密トークン",
             "(?i)(?:sk|api[_-]?key|token|secret|password)"
                 + "[\\s:=]*[A-Za-z0-9_\\-]{8,}",
             "[秘密伏せ字]"),
            ("長いトークン",
             "\\b(?=[A-Za-z0-9_\\-]*\\d)"
                 + "(?=[A-Za-z0-9_\\-]*[A-Za-z])"
                 + "[A-Za-z0-9_\\-]{24,}\\b",
             "[トークン伏せ字]"),
        ]
        for (kind, pattern, mask) in rules {
            guard let re = try? NSRegularExpression(
                pattern: pattern) else { continue }
            let range = NSRange(out.text.startIndex...,
                                in: out.text)
            let hits = re.numberOfMatches(
                in: out.text, range: range)
            if hits > 0 {
                out.count += hits
                if !out.kinds.contains(kind) {
                    out.kinds.append(kind)
                }
                out.text = re.stringByReplacingMatches(
                    in: out.text, range: range,
                    withTemplate: mask)
            }
        }
        return out
    }

    // MARK: - Approval classification (never executed here)

    /// Send / pay / delete / sign wording is classified as
    /// needing approval. This layer never performs it.
    static func detectApprovalAction(_ text: String)
        -> String? {
        let table: [(String, [String])] = [
            ("送信", ["送信", "送って", "メールして",
                      "投稿して", "共有して"]),
            ("支払い", ["支払", "購入", "買って", "決済",
                        "課金", "振込", "送金"]),
            ("削除", ["削除", "消して", "消去", "破棄"]),
            ("署名", ["署名", "サインして", "承認して実行"]),
        ]
        for (label, words) in table
        where words.contains(where: { text.contains($0) }) {
            return label
        }
        return nil
    }

    static func hasTradeWords(_ text: String) -> Bool {
        ["売買", "エントリー", "ロング", "ショート",
         "損切り", "利確", "買い時", "売り時", "買うべき",
         "売るべき"].contains { text.contains($0) }
    }

    // MARK: - Category detection

    static func lines(_ text: String) -> [String] {
        text.split(whereSeparator: { $0 == "\n" || $0 == "\r" })
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    static func delimiter(_ rows: [String]) -> Character? {
        let tabRows = rows.filter { $0.contains("\t") }.count
        if tabRows >= 1, tabRows * 2 >= rows.count {
            return "\t"
        }
        let commaRows = rows.filter { $0.contains(",") }.count
        if commaRows >= 2, commaRows * 2 >= rows.count {
            return ","
        }
        return nil
    }

    static func cells(_ row: String,
                      delimiter: Character?) -> [String] {
        guard let delimiter else { return [row] }
        return row.split(separator: delimiter,
                         omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
    }

    /// A cell that is just a number (currency / % / pt and
    /// thousands separators tolerated).
    static func number(_ cell: String) -> Double? {
        var s = cell.trimmingCharacters(in: .whitespaces)
        for token in ["¥", "$", "€", "%", "pt", "円", " "] {
            s = s.replacingOccurrences(of: token, with: "")
        }
        // Thousands separators only inside a plain number.
        if s.contains(","), !s.contains("\t") {
            let stripped = s.replacingOccurrences(
                of: ",", with: "")
            if Double(stripped) != nil { s = stripped }
        }
        if s.hasPrefix("+") { s = String(s.dropFirst()) }
        guard !s.isEmpty,
              s.range(of: "^-?\\d+(\\.\\d+)?$",
                      options: .regularExpression) != nil
        else { return nil }
        return Double(s)
    }

    /// Category from content: screen wording or a bare
    /// number list -> screen; delimited rows -> table;
    /// anything else (prose) -> file.
    static func classify(_ text: String) -> Category {
        let rows = lines(text)
        if text.contains("画面") || text.contains("スクショ") {
            return .screen
        }
        if rows.count >= 2, delimiter(rows) != nil {
            return .table
        }
        if rows.count >= 2 {
            let numeric = rows.filter {
                number($0) != nil
                    || $0.split(separator: ":").last.map {
                        number(String($0)) != nil } == true
                    || $0.split(separator: "：").last.map {
                        number(String($0)) != nil } == true
            }.count
            if numeric * 5 >= rows.count * 3 {
                return .screen
            }
        }
        return .file
    }

    // MARK: - Analysis (on-device only)

    struct ColumnStats: Equatable {
        var column: Int
        var count: Int
        var sum: Double
        var average: Double
        var min: Double
        var max: Double
        var first: Double
        var last: Double
        var change: Double { last - first }
        var changePct: Double? {
            first == 0 ? nil : (last - first) / abs(first) * 100
        }
    }

    struct NextStep: Equatable {
        var text: String
        var needsApproval: Bool
    }

    struct Analysis {
        var category: Category
        var rowCount: Int
        var columnCount: Int
        var columns: [ColumnStats] = []
        var missingCells: Int = 0
        var duplicateRows: Int = 0
        var summarySentences: [String] = []
        var findings: [String] = []
        var nextSteps: [NextStep] = []
        var redaction: Redaction
        var approvalAction: String?
        var tradeWords: Bool = false
    }

    static func isMissing(_ cell: String) -> Bool {
        ["", "-", "—", "–", "null", "NULL", "欠け", "未入力"]
            .contains(cell.trimmingCharacters(
                in: .whitespaces))
    }

    /// Extractive summary: score sentences by repeated
    /// character-bigram frequency, keep the top 3 in their
    /// original order. Redacted before scoring output.
    static func summarize(_ text: String,
                          limit: Int = 3) -> [String] {
        var sentences: [String] = []
        var current = ""
        for ch in text {
            current.append(ch)
            if "。．.!?！？\n".contains(ch) {
                let s = current.trimmingCharacters(
                    in: .whitespacesAndNewlines)
                if s.count >= 4 { sentences.append(s) }
                current = ""
            }
        }
        let tail = current.trimmingCharacters(
            in: .whitespacesAndNewlines)
        if tail.count >= 4 { sentences.append(tail) }
        guard sentences.count > limit else {
            return sentences.map { redact($0).text }
        }
        var freq: [String: Int] = [:]
        for s in sentences {
            let chars = Array(s)
            guard chars.count >= 2 else { continue }
            for i in 0..<(chars.count - 1) {
                freq[String([chars[i], chars[i + 1]]),
                     default: 0] += 1
            }
        }
        let scored = sentences.enumerated().map {
            (index, s) -> (Int, Int) in
            let chars = Array(s)
            var score = 0
            if chars.count >= 2 {
                for i in 0..<(chars.count - 1) {
                    score += freq[String(
                        [chars[i], chars[i + 1]])] ?? 0
                }
            }
            return (index, score)
        }
        let top = scored.sorted { $0.1 > $1.1 }
            .prefix(limit).map { $0.0 }.sorted()
        return top.map { redact(sentences[$0]).text }
    }

    static func analyze(_ text: String,
                        category: Category) -> Analysis {
        let rows = lines(text)
        let delim = delimiter(rows)
        let grid = rows.map { cells($0, delimiter: delim) }
        let columnCount = grid.map { $0.count }.max() ?? 0
        var result = Analysis(
            category: category, rowCount: rows.count,
            columnCount: columnCount,
            redaction: redact(text),
            approvalAction: detectApprovalAction(text),
            tradeWords: hasTradeWords(text))

        var missing = 0
        for row in grid {
            missing += max(0, columnCount - row.count)
            missing += row.filter { isMissing($0) }.count
        }
        result.missingCells = missing

        var seen = Set<String>()
        var duplicates = 0
        for row in rows {
            if seen.contains(row) { duplicates += 1 }
            seen.insert(row)
        }
        result.duplicateRows = duplicates

        for col in 0..<columnCount {
            let values = grid.compactMap { row -> Double? in
                guard col < row.count else { return nil }
                if let value = number(row[col]) {
                    return value
                }
                // 「残高: 1200」style screen lines.
                if columnCount == 1,
                   let tail = row[col]
                       .split(whereSeparator: {
                           $0 == ":" || $0 == "：" }).last {
                    return number(String(tail))
                }
                return nil
            }
            guard values.count >= 2,
                  let first = values.first,
                  let last = values.last,
                  let lo = values.min(),
                  let hi = values.max() else { continue }
            let sum = values.reduce(0, +)
            result.columns.append(ColumnStats(
                column: col + 1, count: values.count, sum: sum,
                average: sum / Double(values.count),
                min: lo, max: hi, first: first, last: last))
        }

        if result.columns.isEmpty || category == .file {
            result.summarySentences = summarize(text)
        }

        // Findings: missing / duplicates / big change /
        // plain tendency. No recommendation, ever.
        if rows.isEmpty {
            result.findings.append("読み取る本文が空です。")
        }
        if missing > 0 {
            result.findings.append(
                "欠けセルが\(missing)件あります。")
        }
        if duplicates > 0 {
            result.findings.append(
                "重複行が\(duplicates)件あります。")
        }
        for col in result.columns {
            if let pct = col.changePct,
               abs(pct) >= bigChangePct {
                result.findings.append(
                    "\(col.column)列目は最初→最後で"
                    + "\(fmt(pct))%と大きく変化しています。")
            } else if col.change > 0 {
                result.findings.append(
                    "\(col.column)列目は増加傾向です。")
            } else if col.change < 0 {
                result.findings.append(
                    "\(col.column)列目は減少傾向です。")
            } else {
                result.findings.append(
                    "\(col.column)列目は横ばいです。")
            }
        }
        if result.redaction.hasSecret {
            result.findings.append(
                "個人情報・秘密情報らしき文字列を"
                + "\(result.redaction.count)件伏せ字にしました（"
                + result.redaction.kinds.joined(separator: "・")
                + "）。原文は外部へ送りません。")
        }

        // Next steps, each tagged with approval need.
        if missing > 0 {
            result.nextSteps.append(NextStep(
                text: "欠けセルの元の値を端末内で確認する",
                needsApproval: false))
        }
        if duplicates > 0 {
            result.nextSteps.append(NextStep(
                text: "重複行を削除するか確認する",
                needsApproval: true))
        }
        if let action = result.approvalAction {
            result.nextSteps.append(NextStep(
                text: "「\(action)」は承認が必要です。"
                    + "ここでは実行しません",
                needsApproval: true))
        }
        result.nextSteps.append(NextStep(
            text: "伏せ字済み要約だけを外へ送るか確認する",
            needsApproval: true))
        return result
    }

    static func fmt(_ value: Double) -> String {
        if value == value.rounded(), abs(value) < 1e15 {
            return String(Int(value))
        }
        var s = String(format: "%.2f", value)
        while s.hasSuffix("0") { s.removeLast() }
        if s.hasSuffix(".") { s.removeLast() }
        return s
    }

    static func analysisLines(_ a: Analysis) -> [String] {
        var out = ["端末データAI（\(preparing)）"
            + "カテゴリ: \(a.category.label)"]
        out.append("行数: \(a.rowCount) / 列数: \(a.columnCount)"
            + " / 欠けセル: \(a.missingCells)"
            + " / 重複行: \(a.duplicateRows)")
        for col in a.columns {
            var line = "\(col.column)列目 数値\(col.count)件"
                + " 合計\(fmt(col.sum)) 平均\(fmt(col.average))"
                + " 最小\(fmt(col.min)) 最大\(fmt(col.max))"
                + " 最初\(fmt(col.first))→最後\(fmt(col.last))"
                + " 変化\(fmt(col.change))"
            if let pct = col.changePct {
                line += "（\(fmt(pct))%）"
            }
            out.append(line)
        }
        if !a.summarySentences.isEmpty {
            out.append("要約（抽出・上位"
                + "\(a.summarySentences.count)文）:")
            out += a.summarySentences.map { "・\($0)" }
        }
        if !a.findings.isEmpty {
            out.append("気づき:")
            out += a.findings.map { "・\($0)" }
        }
        if a.tradeWords {
            out.append("売買に関する語がありましたが、"
                + "投資助言はしません。傾向の説明のみです。")
        }
        out.append("次の一手:")
        out += a.nextSteps.map {
            "・" + $0.text + "［" + ($0.needsApproval
                ? "承認が必要" : "承認不要") + "］"
        }
        return out
    }

    /// Outbound payload: redacted summary plus only the
    /// needed part, capped at 2000 characters. When a
    /// secret was found the raw text is never included.
    static func outboundPayload(_ text: String,
                                category: Category) -> String {
        let a = analyze(text, category: category)
        var payload = analysisLines(a)
            .joined(separator: "\n")
        if !a.redaction.hasSecret {
            let excerpt = a.redaction.text
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !excerpt.isEmpty {
                payload += "\n---\n" + excerpt
            }
        }
        if payload.count > payloadCap {
            payload = String(payload.prefix(payloadCap))
        }
        return payload
    }

    // MARK: - Status + chat commands

    static func statusLines(_ state: State,
                            emergencyStopped: Bool = false)
        -> [String] {
        var out = ["端末データAI（\(preparing)）"
            + "\(modelLabel)が端末内で読みます。"
            + "外部送信はしません。"]
        for category in Category.allCases {
            out.append("\(category.label): "
                + (state.allowed(category) ? "ON" : "OFF"))
        }
        out.append(emergencyStopped
            ? "緊急停止中: 新規読み取りはブロック中です。"
            : "緊急停止: OFF")
        out.append("使い方:「端末データ許可：ファイル オン」"
            + "「端末データ読んで：<本文>」"
            + "（表・画面も同じ形）")
        return out
    }

    static func category(named word: String) -> Category? {
        switch word {
        case "ファイル", "file": return .file
        case "表", "table": return .table
        case "画面", "screen": return .screen
        default: return nil
        }
    }

    /// Chat commands, handled on-device before any network
    /// decision. Returns handled=false for ordinary chat.
    static func handleCommand(_ state: State, text: String,
                              emergencyStopped: Bool = false)
        -> (handled: Bool, reply: String) {
        let trimmed = text.trimmingCharacters(
            in: .whitespacesAndNewlines)
        if trimmed == "端末データ状態"
            || trimmed == "端末データ 状態" {
            return (true, statusLines(
                state, emergencyStopped: emergencyStopped)
                .joined(separator: "\n"))
        }
        if trimmed.hasPrefix("端末データ許可") {
            let rest = trimmed.dropFirst("端末データ許可".count)
                .trimmingCharacters(in: CharacterSet(
                    charactersIn: "：: 　"))
            let parts = rest.split(whereSeparator: {
                $0 == " " || $0 == "　" }).map(String.init)
            guard parts.count >= 2,
                  let category = category(named: parts[0])
            else {
                return (true, "許可の形は"
                    + "「端末データ許可：ファイル オン」です"
                    + "（表・画面も同じ形、オフで止めます）。")
            }
            let on: Bool
            switch parts[1].lowercased() {
            case "オン", "on", "許可": on = true
            case "オフ", "off", "停止": on = false
            default:
                return (true, "オン／オフで指定してください。"
                    + "例「端末データ許可：表 オン」")
            }
            state.setAllowed(category, on)
            var reply = "\(category.label)の読み取り許可を"
                + (on ? "ON" : "OFF") + "にしました。"
            if on, emergencyStopped {
                reply += "ただし緊急停止中は新規読み取りを"
                    + "ブロックします。"
            }
            return (true, reply)
        }
        if trimmed.hasPrefix("端末データ読んで") {
            var body = String(
                trimmed.dropFirst("端末データ読んで".count))
            if body.hasPrefix("：") || body.hasPrefix(":") {
                body = String(body.dropFirst())
            }
            body = body.trimmingCharacters(
                in: .whitespacesAndNewlines)
            if emergencyStopped {
                return (true, "緊急停止中のため、"
                    + "新規読み取りはブロックしています。"
                    + "本文は読んでいません。")
            }
            guard !body.isEmpty else {
                return (true, "読む本文を付けてください。"
                    + "例「端末データ読んで：<本文>」")
            }
            let category = classify(body)
            guard state.allowed(category) else {
                return (true, "この本文は「\(category.label)」"
                    + "カテゴリですが、許可がOFFのため"
                    + "読んでいません。先に"
                    + "「端末データ許可：\(category.label) オン」"
                    + "と送ってください。")
            }
            let analysis = analyze(body, category: category)
            return (true, analysisLines(analysis)
                .joined(separator: "\n"))
        }
        return (false, "")
    }
}
