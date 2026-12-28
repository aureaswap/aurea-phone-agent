// On-device offline brain (2026-12-28, preparing).
// Pure logic: no network, no code execution, no
// unknown-code loading. Answers only inside its
// bundled scope -- BM25-style knowledge search over
// a small bundled pack (Japanese bigrams), daily
// conversation, extractive summary, template draft,
// dictionary translation, arithmetic, and an
// operation planner that returns an approval-waiting
// plan and never executes state changes. Anything
// outside scope is held with one clarifying
// question; nothing is fabricated. Public copy says
// only 「AUREA AIモデル」; this brain is distinct
// from the quantized model (modelReady keeps its
// meaning). Mirrors Android OfflineBrain.
import Foundation

enum AureaOfflineBrain {
    struct Entry: Equatable {
        let id: String
        let title: String
        let keywords: String
        let answer: String
    }
    struct Result: Equatable {
        let text: String
        let answered: Bool
        var needsApproval: Bool = false
        var steps: [String] = []
        /// Internal only; never shown to the user.
        var sourceId: String? = nil
    }

    static let brainLabel =
        "端末内頭脳で回答可（準備中）／"
        + "AUREA AIモデルは未導入（準備中）"

    static let pack: [Entry] = [
        Entry(id: "offline-use", title: "オフラインでできること",
              keywords: "オフライン 機内モード ネットなし できること",
              answer: "オフラインでも、会話・要約・文章の下書き・計算・翻訳（辞書の範囲）・端末内の知識検索・操作の手順計画はこの端末だけで完結します。検索・最新情報・送信・決済・ダウンロードは保留に入れ、接続が戻ったら承認してから実行します（自動では実行しません）。"),
        Entry(id: "confidential", title: "機密モード",
              keywords: "機密モード 外部送信 プライバシー 秘密",
              answer: "機密モードは、オンラインでも外部へ送信しない設定です。クラウドへ勝手に切り替えることはありません。答えられない内容は端末内の保留に入り、機密モードを切って承認した時だけ再送できます。"),
        Entry(id: "emergency-stop", title: "緊急停止",
              keywords: "緊急停止 止める ストップ 操作を止める",
              answer: "緊急停止を入れると、端末操作・送信・決済などの状態変更はすべて止まります。会話は止まりません。再開は緊急停止を切ってからで、保留中の操作が自動で実行されることはありません。"),
        Entry(id: "approval", title: "承認ゲート",
              keywords: "承認 許可 確認 送信 決済 購入 削除",
              answer: "送信・購入・決済・削除・予約・投稿などの状態変更は、実行前に必ずあなたの承認が必要です。計画だけを先に作り、承認するまで実行しません。"),
        Entry(id: "pending", title: "保留キュー",
              keywords: "保留 キュー 再送 接続が戻ったら",
              answer: "オフラインや機密モード中に受けた、ネットが必要な依頼は端末内の保留に入ります。接続が戻っても自動では送らず、あなたが承認タップした時だけ再送します。"),
        Entry(id: "password-safety", title: "パスワードの守り方",
              keywords: "パスワード 守る 安全 使い回し 二段階認証",
              answer: "パスワードはサービスごとに変え、長くランダムなものを使い、二段階認証を入れるのが基本です。パスワードをチャットやメールに貼らないでください。入力は公式アプリ・公式サイトの入力欄だけで行います。"),
        Entry(id: "phishing", title: "詐欺メールの見分け方",
              keywords: "詐欺 フィッシング 怪しいメール リンク 添付",
              answer: "怪しいメールや営業メールのリンク・添付ファイルは開かないでください。公式の通知は、メール内リンクではなく公式サイトへ直接アクセスして確認します。送信元ドメインが公式と違うものは開かずに置いておくのが安全です。"),
        Entry(id: "backup", title: "バックアップ",
              keywords: "バックアップ 保存 復元 データを守る",
              answer: "大事なデータは、端末内だけに置かず別の場所にもコピーを置くのが基本です。復元できるか時々確かめると、いざという時に慌てません。"),
        Entry(id: "battery", title: "電池の節約",
              keywords: "電池 バッテリー 充電 節約 減りが早い",
              answer: "電池の減りが早い時は、画面の明るさを下げる、使っていないアプリを閉じる、位置情報やBluetoothを必要な時だけ入れる、で長持ちします。充電しながらの高温は電池を傷めるので避けてください。"),
        Entry(id: "water-boil", title: "水の沸点",
              keywords: "水 沸点 何度 沸騰",
              answer: "水は通常の気圧（1気圧）で100℃で沸騰します。標高が高い場所では気圧が下がるため、沸点も下がります。"),
        Entry(id: "sleep", title: "睡眠の目安",
              keywords: "睡眠 何時間 眠い 寝不足",
              answer: "成人の睡眠は一般に7〜9時間が目安とされます。寝る前の強い光やカフェインを避け、起きる時刻をそろえると眠りやすくなります。"),
        Entry(id: "hydration", title: "水分補給",
              keywords: "水分 水を飲む 脱水 熱中症",
              answer: "喉が渇く前に少しずつ水を飲むのが水分補給の基本です。暑い日や運動時は汗で塩分も失われるため、水分と塩分を一緒に補ってください。体調が悪い時は無理せず医療機関へ相談してください。"),
        Entry(id: "aurea-model", title: "AUREA AIモデル",
              keywords: "AUREA AIモデル モデル 未導入 準備中",
              answer: "AUREA AIモデルはこの端末に未導入です（準備中）。いまは端末内頭脳の範囲（会話・要約・下書き・計算・翻訳の辞書範囲・端末内知識検索・手順計画）だけがネットなしで完結します。範囲外は保留に入れ、捏造して答えません。"),
        Entry(id: "credits", title: "クレジット",
              keywords: "クレジット 料金 残高 使い方",
              answer: "クレジットの残高や料金の最新表示は、接続できる時にアプリ内の表示で確認してください。オフラインでは古い数字を出さないため、ここでは金額を断定しません。"),
        Entry(id: "points", title: "ポイント",
              keywords: "ポイント 貯まる 特典 残高",
              answer: "ポイントの残高は接続できる時にアプリ内の表示が正本です。オフラインでは数字を作らず、表示確認を保留に回します。"),
        Entry(id: "voice", title: "音声で話す",
              keywords: "音声 声 話しかける 読み上げ",
              answer: "音声で話しかけると、聞き取りは端末側で行い、返事は声でも返します。オフラインでは端末内頭脳の範囲だけ答え、範囲外は保留に入れます。"),
        Entry(id: "screen-share", title: "画面共有",
              keywords: "画面共有 画面を見せる 操作してもらう",
              answer: "画面共有を始めると、画面を見ながら操作の手伝いができます。状態変更は承認してから実行し、緊急停止でいつでも止められます。"),
        Entry(id: "file-organize", title: "ファイル整理",
              keywords: "ファイル整理 整理 フォルダ 片付け",
              answer: "ファイル整理は、まず一覧と分類案を作り、移動・削除は承認してから実行します。オフラインでも分類案までは端末内で作れます。"),
        Entry(id: "summary-how", title: "要約の頼み方",
              keywords: "要約 まとめ 頼み方 文章",
              answer: "要約は「要約して：」の後に文章を貼ると、端末内で要点を抜き出して返します。外部へは送信しません。"),
        Entry(id: "draft-how", title: "下書きの頼み方",
              keywords: "下書き 文章を書いて 頼み方 手紙 メール文",
              answer: "下書きは「○○の下書きを書いて」と頼むと、端末内でたたき台を作ります。送信はしません。内容を直してから、送る時は承認して実行します。"),
        Entry(id: "calc-how", title: "計算の頼み方",
              keywords: "計算 足し算 掛け算 割り算 パーセント",
              answer: "計算は「1280×3+450」のように式を書くと端末内で計算します。四則演算と括弧、パーセントに対応します。"),
        Entry(id: "translate-how", title: "翻訳の頼み方",
              keywords: "翻訳 英語で 日本語で 辞書",
              answer: "翻訳は「ありがとうを英語で」のように頼むと、端末内辞書の範囲で答えます。辞書に無い言葉は捏造せず、保留に入れます。"),
        Entry(id: "plan-how", title: "操作の頼み方",
              keywords: "操作 手順 やって 開いて タップ",
              answer: "操作は「○○して」と頼むと、手順に分解して計画を返します。状態変更の手順は承認待ちになり、承認するまで実行しません。"),
        Entry(id: "unknown-hold", title: "分からない時",
              keywords: "分からない 答えられない 保留 確認",
              answer: "分からない時は、推測で答えず保留に入れて1つだけ確認します。接続が戻ったら承認して調べ直せます。"),
        Entry(id: "earth", title: "地球",
              keywords: "地球 太陽 距離 一年 自転",
              answer: "地球は太陽の周りを約365.25日で1周し、自転は約24時間です。太陽までの平均距離は約1億5千万kmです。"),
        Entry(id: "japan-capital", title: "日本の首都",
              keywords: "日本 首都 東京",
              answer: "日本の首都は東京です。"),
        Entry(id: "week", title: "一週間",
              keywords: "一週間 何日 曜日",
              answer: "一週間は7日です。"),
        Entry(id: "hour", title: "時間の換算",
              keywords: "1時間 何分 1分 何秒 換算",
              answer: "1時間は60分、1分は60秒です。1日は24時間です。"),
        Entry(id: "storage-unit", title: "容量の単位",
              keywords: "GB MB KB 容量 単位 ギガ",
              answer: "容量はKB、MB、GB、TBの順に大きくなり、1GBは約1000MBです（表示方法により1024MBと数える場合もあります）。"),
        Entry(id: "wifi-off", title: "機内モード",
              keywords: "機内モード Wi-Fi 通信を切る",
              answer: "機内モードを入れると携帯回線やWi-Fiなどの通信が切れます。この状態でも端末内頭脳の範囲はそのまま使えます。"),
    ]

    // MARK: - BM25-style search (Japanese bigrams)

    private static func bigrams(_ s: String) -> [String] {
        let stop: Set<String> = [
            "った", "ては", "では", "には", "のは", "はど",
            "どう", "うだ", "だっ", "です", "ます", "して",
            "ください", "くだ", "ださ", "さい", "こと",
            "もの", "ため", "から", "まで", "れる", "られ",
        ]
        let chars = Array(s.lowercased().filter {
            !$0.isWhitespace
                && !"、。？！?!・:：".contains($0)
        })
        if chars.count < 2 { return [String(chars)] }
        return (0..<(chars.count - 1)).map {
            String(chars[$0...($0 + 1)])
        }.filter { !stop.contains($0) }
    }
    private static let docTokens: [[String]] = pack.map {
        bigrams($0.title + $0.keywords + $0.answer)
    }
    private static let docFreq: [String: Int] = {
        var m: [String: Int] = [:]
        for doc in docTokens {
            for tok in Set(doc) { m[tok, default: 0] += 1 }
        }
        return m
    }()
    private static let avgLen: Double =
        Double(docTokens.map(\.count).reduce(0, +))
        / Double(max(docTokens.count, 1))

    static let searchThreshold = 2.2

    static func search(
        _ query: String
    ) -> (entry: Entry?, score: Double) {
        let q = Set(bigrams(query))
        if q.isEmpty { return (nil, 0) }
        let n = Double(pack.count)
        var best: Entry?
        var bestScore = 0.0
        for i in pack.indices {
            let doc = docTokens[i]
            var tf: [String: Int] = [:]
            for tok in doc { tf[tok, default: 0] += 1 }
            var score = 0.0
            for tok in q {
                guard let f = tf[tok] else { continue }
                let df = Double(docFreq[tok] ?? 0)
                let idf = log(1 + (n - df + 0.5) / (df + 0.5))
                let denom = Double(f) + 1.5
                    * (0.25 + 0.75 * Double(doc.count) / avgLen)
                score += idf * Double(f) * 2.5 / denom
            }
            let head = pack[i].title + pack[i].keywords
            if q.contains(where: { head.contains($0) }) {
                score *= 1.6
            }
            if score > bestScore {
                bestScore = score; best = pack[i]
            }
        }
        return (best, bestScore)
    }

    // MARK: - Dictionary translation (bounded)

    private static let dict: [String: String] = [
        "ありがとう": "thank you",
        "こんにちは": "hello",
        "おはよう": "good morning",
        "こんばんは": "good evening",
        "さようなら": "goodbye",
        "はい": "yes",
        "いいえ": "no",
        "お願いします": "please",
        "すみません": "excuse me / sorry",
        "水": "water",
        "ご飯": "meal / rice",
        "家": "house / home",
        "学校": "school",
        "仕事": "work",
        "電車": "train",
        "駅": "station",
        "空港": "airport",
        "病院": "hospital",
        "薬": "medicine",
        "天気": "weather",
        "雨": "rain",
        "晴れ": "sunny",
        "雪": "snow",
        "今日": "today",
        "明日": "tomorrow",
        "昨日": "yesterday",
        "今": "now",
        "友達": "friend",
        "家族": "family",
        "猫": "cat",
        "犬": "dog",
        "本": "book",
        "電話": "phone",
        "お金": "money",
        "時間": "time",
        "場所": "place",
        "右": "right",
        "左": "left",
        "大きい": "big",
        "小さい": "small",
        "新しい": "new",
        "古い": "old",
        "暑い": "hot",
        "寒い": "cold",
        "嬉しい": "happy",
        "疲れた": "tired",
    ]

    // MARK: - Arithmetic (safe parser, no eval)

    private struct CalcParser {
        let chars: [Character]
        var pos = 0
        var atEnd: Bool { pos == chars.count }
        func peek() -> Character? {
            pos < chars.count ? chars[pos] : nil
        }
        mutating func parseExpr() -> Double? {
            guard var v = parseTerm() else { return nil }
            while peek() == "+" || peek() == "-" {
                let op = chars[pos]; pos += 1
                guard let r = parseTerm() else { return nil }
                v = op == "+" ? v + r : v - r
            }
            return v
        }
        mutating func parseTerm() -> Double? {
            guard var v = parseFactor() else { return nil }
            while peek() == "*" || peek() == "/" {
                let op = chars[pos]; pos += 1
                guard let r = parseFactor() else { return nil }
                if op == "/" && r == 0 { return nil }
                v = op == "*" ? v * r : v / r
            }
            return v
        }
        mutating func parseFactor() -> Double? {
            var v: Double
            if peek() == "(" {
                pos += 1
                guard let inner = parseExpr() else { return nil }
                v = inner
                if peek() != ")" { return nil }
                pos += 1
            } else if peek() == "-" {
                pos += 1
                guard let inner = parseFactor() else {
                    return nil
                }
                v = -inner
            } else if peek() == "+" {
                pos += 1
                guard let inner = parseFactor() else {
                    return nil
                }
                v = inner
            } else {
                let start = pos
                while let c = peek(), c.isNumber || c == "." {
                    pos += 1
                }
                if start == pos { return nil }
                guard let num = Double(
                    String(chars[start..<pos])) else {
                    return nil
                }
                v = num
            }
            if peek() == "%" { pos += 1; v /= 100 }
            return v
        }
    }

    static func calculate(_ expr: String) -> Double? {
        let s = expr.replacingOccurrences(of: "×", with: "*")
            .replacingOccurrences(of: "x", with: "*")
            .replacingOccurrences(of: "÷", with: "/")
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "　", with: "")
        if s.isEmpty
            || !s.allSatisfy({
                $0.isNumber || "+-*/().%".contains($0)
            })
            || !s.contains(where: \.isNumber)
            || !s.contains(where: { "+-*/%".contains($0) }) {
            return nil
        }
        var parser = CalcParser(chars: Array(s))
        guard let v = parser.parseExpr(), parser.atEnd,
              !v.isNaN, !v.isInfinite else { return nil }
        return v
    }

    private static func fmtNum(_ v: Double) -> String {
        if v == v.rounded() && abs(v) < 1e15 {
            return String(Int64(v))
        }
        var s = String(format: "%.6f", v)
        while s.hasSuffix("0") { s.removeLast() }
        if s.hasSuffix(".") { s.removeLast() }
        return s
    }

    // MARK: - Extractive summary

    static func summarize(
        _ body: String, maxSentences: Int = 3
    ) -> String? {
        var sentences: [String] = []
        var cur = ""
        for c in body {
            cur.append(c)
            if "。！？!?".contains(c) {
                sentences.append(cur); cur = ""
            }
        }
        if !cur.isEmpty { sentences.append(cur) }
        sentences = sentences
            .map { $0.trimmingCharacters(
                in: .whitespacesAndNewlines) }
            .filter { $0.count >= 4 }
        if sentences.isEmpty { return nil }
        if sentences.count <= maxSentences {
            return sentences.joined()
        }
        var freq: [String: Int] = [:]
        for s in sentences {
            for b in bigrams(s) { freq[b, default: 0] += 1 }
        }
        let scored = sentences.enumerated().map { i, s in
            let bs = Set(bigrams(s))
            let score = Double(
                bs.reduce(0) { $0 + (freq[$1] ?? 0) })
                / Double(bs.count + 1)
            return (i, s, score)
        }
        return scored.sorted { $0.2 > $1.2 }
            .prefix(maxSentences)
            .sorted { $0.0 < $1.0 }
            .map(\.1).joined()
    }

    // MARK: - Operation planner (never executes)

    private static let stateChange = [
        "削除", "消して", "購入", "買って", "支払", "決済",
        "送金", "振り込", "送信", "送って", "投稿", "予約",
        "ダウンロード", "インストール", "ログイン",
        "電話して", "かけて", "変更して", "設定して",
        "オンにして", "オフにして", "入れて", "切って",
    ]
    private static let operation = [
        "開いて", "タップ", "押して", "スクロール",
        "入力して", "検索して", "調べて", "確認して",
        "見せて", "表示して", "戻って", "進んで",
    ] + stateChange

    static func isOperationRequest(_ text: String) -> Bool {
        operation.contains(where: { text.contains($0) })
            && !text.contains("とは")
            && !text.contains("って何")
    }

    static func plan(
        _ text: String, emergencyStopped: Bool
    ) -> Result {
        var parts = [text]
        for sep in ["してから", "そして", "、", "。"] {
            parts = parts.flatMap {
                $0.components(separatedBy: sep)
            }
        }
        let cleaned = parts
            .map { $0.trimmingCharacters(
                in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let rawSteps = Array(
            (cleaned.count > 1 ? cleaned : [text])
                .prefix(6))
        let steps = rawSteps.enumerated().map { i, p in
            let approval = stateChange.contains(
                where: { p.contains($0) })
            return "\(i + 1). \(p)"
                + (approval ? "（状態変更・承認が必要）"
                            : "（確認・表示のみ）")
        }
        let needsApproval = rawSteps.contains { p in
            stateChange.contains(where: { p.contains($0) })
        }
        let head: String
        if emergencyStopped {
            head = "緊急停止中なので実行しません。"
                + "計画だけ置いておきます。"
        } else if needsApproval {
            head = "計画を作りました。状態変更の手順は"
                + "承認待ちです。承認するまで実行しません。"
        } else {
            head = "計画を作りました。"
                + "表示・確認だけの手順です。"
        }
        return Result(
            text: head + "\n" + steps.joined(separator: "\n"),
            answered: true, needsApproval: needsApproval,
            steps: steps)
    }

    // MARK: - Conversation

    private static let smalltalk: [([String], String)] = [
        (["こんにちは", "こんにちわ"],
         "こんにちは。オフラインでも、会話・要約・下書き・計算・翻訳（辞書範囲）・手順計画はこの端末で完結します。何をしましょうか。"),
        (["おはよう"],
         "おはようございます。今日はまず何から進めますか。オフラインの範囲ならそのまま手伝えます。"),
        (["こんばんは"],
         "こんばんは。今日の残りで片付けたいことがあれば、端末内でできる範囲から進めます。"),
        (["ありがとう"],
         "どういたしまして。他にも端末内でできることがあれば、そのまま続けてください。"),
        (["疲れた", "つかれた"],
         "お疲れさまです。少し休んで、水分を取ってください。急ぎでない依頼は保留に入れて、後で承認して進めることもできます。"),
        (["眠い", "ねむい"],
         "眠い時は無理しないのが一番です。短く仮眠するか、今日の残りを小さく区切って進めましょう。何を先に片付けますか。"),
        (["嬉しい", "うれしい", "やった"],
         "それは良かったです。その調子で、次に進めたいことがあれば教えてください。"),
        (["元気"],
         "元気です。あなたはどうですか。今日やることを一緒に整理しましょうか。"),
        (["暇", "ひま"],
         "では、端末内でできることからどうぞ。要約・下書き・計算・翻訳・手順計画ならネットなしで完結します。"),
        (["おやすみ"],
         "おやすみなさい。保留中の依頼はこの端末に残り、自動では実行されません。"),
    ]
    private static let networkOnly = [
        "最新", "ニュース", "天気予報", "株価", "為替",
        "いま何時", "現在時刻",
    ]

    static func answer(
        _ text: String, emergencyStopped: Bool = false
    ) -> Result {
        let t = text.trimmingCharacters(
            in: .whitespacesAndNewlines)
        if t.isEmpty {
            return Result(text: "何をしましょうか。",
                          answered: false)
        }
        if isOperationRequest(t) {
            return plan(t, emergencyStopped: emergencyStopped)
        }
        // Arithmetic anywhere in the text.
        if let range = t.range(
            of: "[0-9][0-9,]*\\.?[0-9]*\\s*[-+*/×÷x]\\s*"
                + "[0-9(][0-9,\\.\\s\\-+*/×÷x()%]*",
            options: .regularExpression) {
            let expr = String(t[range])
            if t.contains("計算") || t.contains("いくつ")
                || t.contains("=") || t.contains("は？")
                || t.count <= expr.count + 8,
               let v = calculate(expr) {
                return Result(
                    text: "\(expr.trimmingCharacters(in: .whitespaces)) = \(fmtNum(v)) です。",
                    answered: true)
            }
        }
        if t.contains("要約") || t.contains("まとめて") {
            var body = ""
            if let r = t.range(of: "：") {
                body = String(t[r.upperBound...])
            } else if let r = t.range(of: ":") {
                body = String(t[r.upperBound...])
            } else if t.count > 90 {
                body = t
            }
            if !body.isEmpty, let sum = summarize(body) {
                return Result(text: "要約です。\(sum)",
                              answered: true)
            }
            return Result(
                text: "要約できます。確認させてください："
                    + "要約したい文章を「要約して：」の後に"
                    + "貼ってもらえますか。",
                answered: false)
        }
        if t.contains("下書き") || t.contains("文章を書いて")
            || t.contains("文面") {
            var topic = t
            for w in ["下書きを書いて", "下書きして", "下書き",
                      "文章を書いて", "文面"] {
                topic = topic.replacingOccurrences(
                    of: w, with: "")
            }
            topic = topic.trimmingCharacters(
                in: CharacterSet(
                    charactersIn: " 　のを：:"))
            if topic.isEmpty { topic = "ご連絡" }
            return Result(
                text: "下書きのたたき台です"
                    + "（送信はしていません）。\n"
                    + "件名：\(topic)\n\n"
                    + "お世話になっております。\n"
                    + "\(topic) についてご連絡いたします。\n"
                    + "（要点をここに1〜3行で入れてください）\n"
                    + "ご確認のほど、よろしくお願いいたします。\n\n"
                    + "直したい所を教えてもらえれば、"
                    + "端末内で書き直します。",
                answered: true)
        }
        if let r = t.range(of: "(.+?)(を|は)英語で",
                           options: .regularExpression) {
            let matched = String(t[r])
            let word = matched
                .replacingOccurrences(of: "を英語で", with: "")
                .replacingOccurrences(of: "は英語で", with: "")
                .trimmingCharacters(
                    in: CharacterSet(
                        charactersIn: " 　「」"))
            if let hit = dict[word] {
                return Result(
                    text: "「\(word)」は英語で \"\(hit)\" です。",
                    answered: true)
            }
            return Result(
                text: "その言葉は端末内辞書にありません。"
                    + "捏造せず保留に入れます。"
                    + "確認させてください："
                    + "別の言い方でも大丈夫ですか。",
                answered: false)
        }
        if let r = t.range(of: "(.+?)(を|は)日本語で",
                           options: .regularExpression) {
            let matched = String(t[r])
            let word = matched
                .replacingOccurrences(of: "を日本語で", with: "")
                .replacingOccurrences(of: "は日本語で", with: "")
                .trimmingCharacters(
                    in: CharacterSet(
                        charactersIn: " \"「」"))
                .lowercased()
            if let hit = dict.first(
                where: { $0.value == word })?.key {
                return Result(
                    text: "\"\(word)\" は日本語で「\(hit)」です。",
                    answered: true)
            }
            return Result(
                text: "その言葉は端末内辞書にありません。"
                    + "捏造せず保留に入れます。"
                    + "確認させてください："
                    + "別の言い方でも大丈夫ですか。",
                answered: false)
        }
        for (keys, reply) in smalltalk
        where keys.contains(where: { t.contains($0) }) {
            return Result(text: reply, answered: true)
        }
        if networkOnly.contains(where: { t.contains($0) }) {
            return Result(
                text: "それは最新の情報が必要で、"
                    + "オフラインでは確認できません。"
                    + "捏造せず保留に入れます。"
                    + "接続が戻ったら承認して調べます。",
                answered: false)
        }
        let (entry, score) = search(t)
        let headHit = entry.map { e in
            bigrams(t).contains {
                (e.title + e.keywords).contains($0)
            }
        } ?? false
        if let entry, headHit, score >= searchThreshold {
            return Result(text: entry.answer,
                          answered: true,
                          sourceId: entry.id)
        }
        return Result(
            text: "端末内の知識では断定できません。"
                + "捏造せず保留に入れます。"
                + "確認させてください：これはAUREAの"
                + "使い方のことですか、それとも日常のことですか。",
            answered: false)
    }
}
