// Kit-in-Dive (2026-12-28, preparing): local kit +
// learning kit inside the iPhone app, no download
// distribution. Pure logic, mirrors Android KitInDive,
// the Windows extension kit.js and PC kit_in_dive.py.
// This file never touches the network: submit / sync /
// training never run here, they wait for approval, and
// offline/confidential work is held. Emergency stop and
// the approval gate stay in force; conversation and
// on-device learning are never silenced. Public copy
// says only 「AUREA AIモデル」.
import Foundation

enum AureaKitInDive {
    static let modelLabel = "AUREA AIモデル"
    static let preparing = "準備中"
    static let houseStages = ["更地", "土台", "柱", "壁",
                              "屋根", "窓とドア", "完成"]

    struct Template: Equatable {
        let id: String
        let kind: String
        let title: String
        let body: String
    }
    static let templates: [Template] = [
        Template(id: "balanced", kind: "profile",
                 title: "バランス型（基本のおすすめ）",
                 body: "簡潔に、要点から答えてください。主に BTC と AUR を見ています。価格の断定や利益の保証はせず、判断材料と注意点を分けて示してください。専門用語は初出時に一言で説明してください。"),
        Template(id: "trade-analysis", kind: "profile",
                 title: "トレード分析特化型",
                 body: "トレードの相談では、(1) 現状の整理、(2) 上昇・下落それぞれの根拠、(3) リスクと無効化ライン、の順で答えてください。買い・売りの推奨はせず、判断材料の提示にとどめてください。レバレッジの話題では、必ずリスク管理（ポジションサイズと損切り）にも触れてください。"),
        Template(id: "risk-guard", kind: "profile",
                 title: "リスク整理型",
                 body: "新しい銘柄やサービスについて聞いたら、まずリスク（流動性、運営・開発の継続性、ロックや解除条件、詐欺的な勧誘でないか）を先に整理してから、特徴を説明してください。不明な点は「不明」と明示し、推測で埋めないでください。"),
        Template(id: "portfolio-memo", kind: "profile",
                 title: "保有メモ型",
                 body: "私が保有状況や取引メモを書いたら、日付・銘柄・数量・理由が分かる形に整えて返してください。合計や割合を求めたら、渡した数字だけで計算し、外部の価格は勝手に補わないでください。"),
        Template(id: "work-memo", kind: "profile",
                 title: "作業メモ型",
                 body: "雑なメモを渡したら、見出し・箇条書き・TODOに整理して返してください。決まったことと未定のことを分けてください。日付や担当が読み取れない場合は、その旨をメモの末尾に書いてください。"),
        Template(id: "daily-assistant", kind: "profile",
                 title: "汎用アシスタント型",
                 body: "丁寧ですが簡潔に答えてください。長い作業は手順を番号付きで示し、各手順は短く区切ってください。分からないことは分からないと伝え、確認のしかたも一緒に教えてください。"),
        Template(id: "chart-reading", kind: "prompt",
                 title: "チャート読み解き",
                 body: "次のチャート状況を読み解いてください。\n銘柄: {{銘柄}} / 時間足: {{時間足}}\n見えていること: {{トレンド、意識されている価格帯、出来高の変化など}}\n\n(1) 現在の構造（トレンドとレンジのどちらか）、(2) 次に注目すべき価格帯とその理由、(3) この見方が崩れる条件、の順でお願いします。売買の推奨はせず、価格の断定もしないでください。"),
        Template(id: "trade-review", kind: "prompt",
                 title: "トレード振り返り",
                 body: "次のトレードを振り返ってください。\n銘柄: {{銘柄}} / 入口: {{価格と理由}} / 出口: {{価格と理由}} / 結果: {{損益}}\n\n(1) 入口と出口の判断で良かった点、(2) 改善できる点、(3) 次回に向けたルール化できる学び1つ、を示してください。結果論だけで責めず、判断した時点の情報で評価してください。"),
        Template(id: "news-digest", kind: "prompt",
                 title: "ニュース要約と影響整理",
                 body: "次の記事を要約してください。\n---\n{{記事の本文}}\n---\n(1) 要点3つ、(2) 関係する銘柄・市場、(3) 事実と記者の見解の区別、(4) 続報で確認すべき点、の順でお願いします。記事に無い数字や出来事は補わないでください。"),
        Template(id: "project-research", kind: "prompt",
                 title: "プロジェクト調査チェックリスト",
                 body: "「{{プロジェクト名}}」について、公開情報の範囲で次を調べて整理してください。\n(1) 概要と提供サービス、(2) トークンの供給量と配布・ロック条件、(3) 監査や運営情報の公開状況、(4) 公式の発信窓口、(5) 注意点と不明な点。\n確認できない項目は「未確認」と書き、投資の推奨はしないでください。"),
        Template(id: "whitepaper-read", kind: "prompt",
                 title: "ホワイトペーパー読み解き",
                 body: "次のホワイトペーパーの抜粋を、初心者にも分かるように説明してください。\n---\n{{抜粋}}\n---\n(1) 一言で言うと何か、(2) 仕組みの流れ、(3) 読むときに注意すべき数字や条件、の順でお願いします。抜粋に無い内容は推測で補わないでください。"),
        Template(id: "sns-post-crypto", kind: "prompt",
                 title: "SNS投稿の下書き（仮想通貨）",
                 body: "次のメモから、X（旧Twitter）投稿の下書きを3案作ってください。\nメモ: {{伝えたいこと}}\n条件: 1案140字程度まで。価格の断定、利益の保証、「必ず」などの煽り表現は使わないでください。事実と感想を混ぜないでください。"),
        Template(id: "summarize", kind: "prompt",
                 title: "文章の要約",
                 body: "次の文章を要約してください。\n---\n{{文章}}\n---\n最初に3行の要約、そのあとに重要な点を箇条書きで。原文に無いことは足さないでください。"),
        Template(id: "email-draft", kind: "prompt",
                 title: "メール作成",
                 body: "次の内容でビジネスメールを作成してください。\n宛先: {{相手}} / 用件: {{用件}} / 伝えたい要点: {{要点}}\n件名案を2つと本文をお願いします。本文は丁寧で簡潔にし、要点は漏らさないでください。"),
        Template(id: "meeting-notes", kind: "prompt",
                 title: "会議メモの整理",
                 body: "次の会議メモを整理してください。\n---\n{{メモ}}\n---\n(1) 決まったこと、(2) TODO（担当と期限が分かれば併記）、(3) 未決事項、の3つに分けてください。メモに無い担当や期限は作らないでください。"),
        Template(id: "translate-polish", kind: "prompt",
                 title: "翻訳と推敲",
                 body: "次の文章を{{言語}}に翻訳し、自然な表現に整えてください。\n---\n{{文章}}\n---\n固有名詞と数字はそのまま残してください。直訳調になった箇所があれば、訳文のあとに短く注記してください。"),
        Template(id: "proofread", kind: "prompt",
                 title: "文章の校正",
                 body: "次の文章を校正してください。\n---\n{{文章}}\n---\n誤字脱字・不自然な言い回し・重複表現を直し、直した箇所は変更前→変更後で一覧にしてください。意味や文体は変えないでください。"),
        Template(id: "brainstorm", kind: "prompt",
                 title: "アイデア出し",
                 body: "「{{テーマ}}」についてアイデアを10個出してください。条件: {{制約があれば}}。各アイデアは1行で、最後に「まず試すなら」のおすすめを1つだけ、理由つきで挙げてください。実現可能性が低いものは、その旨を添えてください。"),
        Template(id: "task-breakdown", kind: "prompt",
                 title: "タスクの分解",
                 body: "次の作業を、実行できる大きさの手順に分解してください。\n作業: {{やりたいこと}} / 期限: {{期限}}\n各手順に目安時間をつけ、他の人や外部の返信待ちになる手順には印をつけてください。最初の一歩は特に小さくしてください。"),
    ]

    struct Mistake: Codable, Equatable {
        var q: String
        var correct: String
        var count: Int = 1
        var correctCount: Int = 0
        var reuse: Int = 0
    }
    struct Faq: Codable, Equatable {
        var q: String
        var count: Int = 1
    }
    struct SavedAnswer: Codable, Equatable {
        var q: String
        var a: String
        var count: Int = 1
        var reuse: Int = 0
    }
    struct HeldItem: Codable, Equatable {
        var kind: String
        var text: String
        var reason: String
    }
    struct LearningRecord: Codable, Equatable {
        var id: String
        var success: Bool
        var durationS: Double?
        var dummy: Bool
    }

    /// Whole kit state, persisted on this iPhone only
    /// (JSON in UserDefaults by the app layer).
    final class State: Codable {
        var mistakes: [Mistake] = []
        var faq: [Faq] = []
        var answers: [SavedAnswer] = []
        var reactionsUp = 0
        var reactionsDown = 0
        var houseCorrect = 0
        var houseAttempts = 0
        var expHouse = 0
        var expCommunity = 0
        var learningOptIn = false
        var learningQueue: [LearningRecord] = []
        var held: [HeldItem] = []
        var currentQuiz = ""
        var profile = ""
        var learnProposals: [String] = []
        init() {}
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

    // MARK: - Normalisation / secret guard

    static func norm(_ text: String?) -> String {
        let folded = (text ?? "")
            .precomposedStringWithCompatibilityMapping
            .lowercased()
        let punct = CharacterSet(charactersIn:
            " \t\n　。、．，,.!?！？「」『』()（）[]:：;；・…-ー~〜\"'`")
        return folded.unicodeScalars
            .filter { !punct.contains($0) }
            .map { String($0) }.joined()
    }

    static func isSecret(_ text: String?) -> Bool {
        let t = (text ?? "").lowercased()
        return ["secret", "password", "passwd", "api_key",
                "api-key", "apikey", "private_key",
                "private-key", "seed phrase", "mnemonic",
                "パスワード", "秘密鍵", "シードフレーズ"]
            .contains { t.contains($0) }
    }

    // MARK: - Device classification / status

    struct Device: Equatable {
        let band: String
        let modelScale: String
        let mode: String
        let reason: String
        let downloadCapMb: Int?
    }

    static func classifyDevice(platform: String = "phone",
                               ramGb: Double? = nil,
                               vramMib: Int? = nil) -> Device {
        if platform == "windows" {
            guard let vramMib, vramMib > 0 else {
                return Device(band: "GPUなし",
                    modelScale: "4B級", mode: "cpu_or_brain",
                    reason: "GPUが見つからないため、CPU実行"
                        + "（低速）または端末内頭脳で動きます。",
                    downloadCapMb: nil)
            }
            let gib = String(format: "%.1f",
                             Double(vramMib) / 1024.0)
            if vramMib <= 8192 {
                return Device(
                    band: vramMib >= 5120 ? "6GB帯" : "6GB未満",
                    modelScale: "4B級", mode: "gpu",
                    reason: "VRAM約\(gib)GBのため、\(modelLabel)"
                        + "（4B級）を既定にします。"
                        + (vramMib < 5120
                            ? "VRAMが不足する場合はCPU実行に"
                                + "なります。" : ""),
                    downloadCapMb: nil)
            }
            return Device(
                band: vramMib <= 16384 ? "12GB帯" : "24GB帯",
                modelScale: "4B級", mode: "gpu",
                reason: "VRAM約\(gib)GBですが、上位モデルは"
                    + "品質確認が済むまで準備中です。既定は"
                    + "安全側の4B級とし、勝手に取得しません。",
                downloadCapMb: nil)
        }
        guard let ramGb, ramGb > 0 else {
            return Device(band: "RAM不明", modelScale: "0.5B級",
                mode: "brain_only",
                reason: "端末のメモリが分からないため、安全側"
                    + "の小型（0.5B級）扱いにします（準備中）。",
                downloadCapMb: 600)
        }
        let ram = ramGb == ramGb.rounded()
            ? String(Int(ramGb)) : String(ramGb)
        if ramGb < 5 {
            return Device(band: "RAM4GB級", modelScale: "0.5B級",
                mode: "on_device",
                reason: "RAM約\(ram)GBのため、\(modelLabel) "
                    + "は0.5B級が上限の目安です（準備中）。",
                downloadCapMb: 600)
        }
        if ramGb < 9 {
            return Device(band: "RAM6〜8GB", modelScale: "1.5B級",
                mode: "on_device",
                reason: "RAM約\(ram)GBのため、\(modelLabel) "
                    + "は1.5B級が本命の目安です（準備中）。",
                downloadCapMb: 1200)
        }
        return Device(band: "RAM9GB以上", modelScale: "1.5B級",
            mode: "on_device",
            reason: "RAM約\(ram)GBですが、上位モデルは品質"
                + "確認が済むまで準備中です。既定は1.5B級とし、"
                + "勝手に取得しません。",
            downloadCapMb: 1200)
    }

    static func tokPerSec(count: Int?,
                          durationNs: Int64?) -> Double? {
        guard let count, count > 0, let durationNs,
              durationNs > 0 else { return nil }
        return (Double(count) / (Double(durationNs) / 1e9)
            * 100).rounded() / 100
    }

    static func houseStage(correct: Int) -> (Int, String) {
        let idx = min(houseStages.count - 1,
                      max(0, correct) / 2)
        return (idx, houseStages[idx])
    }

    static func levelFromExp(_ exp: Int) -> (Int, Int) {
        let e = max(0, exp)
        var lv = 1, need = 20, acc = 0
        while lv < 99 && e >= acc + need {
            acc += need; lv += 1; need = 20 + lv * 15
        }
        let pct = lv >= 99 ? 100
            : min(100, (e - acc) * 100 / need)
        return (lv, pct)
    }

    static func statusLines(_ state: State,
                            platform: String = "phone",
                            ramGb: Double? = nil,
                            vramMib: Int? = nil,
                            online: Bool = true,
                            confidential: Bool = false,
                            modelReady: Bool = false,
                            brainReady: Bool = true,
                            resident: Bool = false) -> [String] {
        let dev = classifyDevice(platform: platform,
                                 ramGb: ramGb, vramMib: vramMib)
        var lines = [
            "ローカルキット・学習キット（アプリ内・\(preparing)）",
            "端末判定: \(dev.band)／\(modelLabel) "
                + "\(dev.modelScale)（上位は\(preparing)）",
            dev.reason,
            "\(modelLabel): " + (modelReady ? "導入済み"
                : "未導入（\(preparing)）"),
            "端末内頭脳: " + (brainReady ? "回答可" : preparing),
            "常駐: " + (resident ? "常駐中"
                : "未常駐（\(preparing)）"),
            "接続: " + (confidential
                ? "機密モード中・外部送信なし"
                : online ? "オンライン"
                : "オフライン中・外部送信なし"),
            "学習協力: " + (state.learningOptIn
                ? "ON（本文なし最小記録のみ・同期待ち）"
                : "OFF（既定。ONにした時だけ記録）"),
            "学習記録キュー: \(state.learningQueue.count)件"
                + "（同期は承認後・\(preparing)）／保留: "
                + "\(state.held.count)件",
            "間違い再学習: \(state.mistakes.count)件／"
                + "よく聞かれる質問: \(state.faq.count)件／"
                + "保存した答え: \(state.answers.count)件",
            "カスタム指示: "
                + (state.profile.isEmpty ? "未設定"
                    : "設定済み（端末内）")
                + "／指示テンプレート: \(templates.count)件",
        ]
        let house = houseStage(correct: state.houseCorrect)
        lines.append("家: \(house.1)（正解\(state.houseCorrect)回）"
            + "／家Lv.\(levelFromExp(state.expHouse).0)"
            + "／コミュニティLv."
            + "\(levelFromExp(state.expCommunity).0)")
        return lines
    }

    // MARK: - Approval / routing

    static func detectApprovalAction(_ message: String)
        -> String? {
        let table: [(String, [String])] = [
            ("送信", ["送信して", "送ってください",
                      "メールを送", "投稿して"]),
            ("削除", ["削除して", "消してください",
                      "ファイルを消"]),
            ("支払い", ["支払って", "決済して",
                        "購入して", "送金して"]),
            ("署名", ["署名して", "サインして"]),
        ]
        for (action, words) in table
        where words.contains(where: { message.contains($0) }) {
            return action
        }
        return nil
    }

    struct RouteResult: Equatable {
        let route: String
        let externalSend: Bool
        let reason: String
    }

    static func routeTask(kind: String, online: Bool = true,
                          confidential: Bool = false,
                          emergencyStopped: Bool = false,
                          approved: Bool = false,
                          platform: String = "phone")
        -> RouteResult {
        let local: Set<String> = ["local_chat", "mistake",
            "quiz", "faq", "reuse", "workpack_local",
            "status", "react"]
        if local.contains(kind) {
            return RouteResult(route: "on_device",
                externalSend: false,
                reason: "端末内で完結します（外部送信なし）。")
        }
        if kind == "finetune" && platform != "windows" {
            return RouteResult(route: "hold",
                externalSend: false,
                reason: "重い学習はスマホ内では行いません。"
                    + "PC／クラウド側で準備中です。")
        }
        if emergencyStopped {
            return RouteResult(route: "blocked",
                externalSend: false,
                reason: "緊急停止中のため実行しません。会話と"
                    + "端末内学習は続けられます。")
        }
        if confidential || !online {
            return RouteResult(route: "hold",
                externalSend: false,
                reason: "オフライン／機密中のため保留キューへ"
                    + "入れます。接続が戻ったら承認してから"
                    + "実行します（自動では送りません）。")
        }
        if ["workpack_submit", "learning_sync", "finetune"]
            .contains(kind) && !approved {
            return RouteResult(route: "approval_wait",
                externalSend: false,
                reason: "実行前に承認が必要です（承認カード）。")
        }
        return RouteResult(route: "cloud", externalSend: true,
            reason: "クラウド側で実行します。")
    }

    @discardableResult
    static func holdItem(_ state: State, kind: String,
                         text: String,
                         reason: String = "offline") -> Bool {
        let clean = String(text.trimmingCharacters(
            in: .whitespacesAndNewlines).prefix(500))
        if clean.isEmpty || isSecret(clean) { return false }
        if state.held.contains(where: {
            $0.kind == kind && $0.text == clean }) {
            return true
        }
        state.held.append(HeldItem(kind: kind, text: clean,
                                   reason: reason))
        if state.held.count > 50 {
            state.held.removeFirst(state.held.count - 50)
        }
        return true
    }

    /// 学習協力ONの時だけ本文なし最小記録を冪等に保存。
    @discardableResult
    static func recordLearning(_ state: State, success: Bool,
                               durationS: Double?,
                               dummy: Bool = false,
                               eventId: String = UUID()
                                   .uuidString
                                   .replacingOccurrences(
                                       of: "-", with: ""))
        -> Bool {
        if !state.learningOptIn { return false }
        if state.learningQueue.contains(where: {
            $0.id == eventId }) { return false }
        state.learningQueue.append(LearningRecord(
            id: eventId, success: success,
            durationS: durationS, dummy: dummy))
        if state.learningQueue.count > 200 {
            state.learningQueue.removeFirst(
                state.learningQueue.count - 200)
        }
        return true
    }

    // MARK: - Mistake re-learning

    private static func award(_ state: State, house: Bool,
                              _ n: Int) {
        if house { state.expHouse += n }
        else { state.expCommunity += n }
    }

    /// 戻り値: (ok, merged)
    static func addMistake(_ state: State, q: String,
                           correct: String) -> (Bool, Bool) {
        let qq = q.trimmingCharacters(
            in: .whitespacesAndNewlines)
        let cc = correct.trimmingCharacters(
            in: .whitespacesAndNewlines)
        if qq.isEmpty || cc.isEmpty || isSecret(qq)
            || isSecret(cc) { return (false, false) }
        if let idx = state.mistakes.firstIndex(where: {
            norm($0.q) == norm(qq) }) {
            state.mistakes[idx].correct = cc
            state.mistakes[idx].count += 1
            return (true, true)
        }
        award(state, house: true, 2)
        award(state, house: false, 2)
        state.mistakes.append(Mistake(q: qq, correct: cc))
        return (true, false)
    }

    @discardableResult
    static func addFaq(_ state: State, q: String) -> Bool {
        let qq = q.trimmingCharacters(
            in: .whitespacesAndNewlines)
        if qq.isEmpty || isSecret(qq) { return false }
        if let idx = state.faq.firstIndex(where: {
            norm($0.q) == norm(qq) }) {
            state.faq[idx].count += 1
            return true
        }
        award(state, house: false, 1)
        state.faq.append(Faq(q: qq))
        return true
    }

    static func faqQueue(_ state: State) -> [Faq] {
        state.faq.sorted { $0.count > $1.count }
    }

    @discardableResult
    static func dedupe(_ state: State) -> Int {
        var removed = 0
        var seenM: [String: Int] = [:]
        var outM: [Mistake] = []
        for e in state.mistakes {
            let n = norm(e.q)
            if let at = seenM[n] {
                outM[at].count += e.count; removed += 1
            } else {
                seenM[n] = outM.count; outM.append(e)
            }
        }
        state.mistakes = outM
        var seenF: [String: Int] = [:]
        var outF: [Faq] = []
        for e in state.faq {
            let n = norm(e.q)
            if let at = seenF[n] {
                outF[at].count += e.count; removed += 1
            } else {
                seenF[n] = outF.count; outF.append(e)
            }
        }
        state.faq = outF
        var seenA: [String: Int] = [:]
        var outA: [SavedAnswer] = []
        for e in state.answers {
            let n = norm(e.q)
            if let at = seenA[n] {
                outA[at].count += e.count; removed += 1
            } else {
                seenA[n] = outA.count; outA.append(e)
            }
        }
        state.answers = outA
        return removed
    }

    static func addAnswer(_ state: State, q: String,
                          a: String) -> (Bool, Bool) {
        let qq = q.trimmingCharacters(
            in: .whitespacesAndNewlines)
        let aa = a.trimmingCharacters(
            in: .whitespacesAndNewlines)
        if qq.isEmpty || aa.isEmpty || isSecret(qq)
            || isSecret(aa) { return (false, false) }
        if let idx = state.answers.firstIndex(where: {
            norm($0.q) == norm(qq) }) {
            state.answers[idx].a = aa
            return (true, true)
        }
        state.answers.append(SavedAnswer(q: qq, a: aa))
        return (true, false)
    }

    static func reuseAnswer(_ state: State, q: String)
        -> (String, String, Int)? {
        if let idx = state.mistakes.firstIndex(where: {
            norm($0.q) == norm(q) }) {
            state.mistakes[idx].reuse += 1
            award(state, house: true, 1)
            return (state.mistakes[idx].correct, "間違いの直し",
                    state.mistakes[idx].reuse)
        }
        if let idx = state.answers.firstIndex(where: {
            norm($0.q) == norm(q) }) {
            state.answers[idx].reuse += 1
            award(state, house: true, 1)
            return (state.answers[idx].a, "保存した答え",
                    state.answers[idx].reuse)
        }
        addFaq(state, q: q)
        return nil
    }

    @discardableResult
    static func react(_ state: State, up: Bool,
                      q: String? = nil,
                      correct: String? = nil) -> Bool {
        if up { state.reactionsUp += 1 }
        else { state.reactionsDown += 1 }
        award(state, house: false, 1)
        if !up, let q, let correct {
            return addMistake(state, q: q, correct: correct).0
        }
        return true
    }

    static func nextQuiz(_ state: State) -> Mistake? {
        state.mistakes.filter { $0.correctCount < 2 }
            .max { $0.count < $1.count }
    }

    /// 戻り値: (採点可, 正解か, 正しい答え)
    static func gradeAnswer(_ state: State, q: String,
                            userAnswer: String)
        -> (Bool, Bool, String) {
        guard let idx = state.mistakes.firstIndex(where: {
            norm($0.q) == norm(q) }) else {
            return (false, false, "")
        }
        let ua = norm(userAnswer)
        let ca = norm(state.mistakes[idx].correct)
        if ua.isEmpty {
            return (false, false, state.mistakes[idx].correct)
        }
        state.houseAttempts += 1
        let correct = ua == ca
            || (ca.count >= 2 && ua.contains(ca))
            || (ua.count >= 2 && ca.contains(ua))
        if correct {
            state.houseCorrect += 1
            award(state, house: true, 10)
            award(state, house: false, 5)
            state.mistakes[idx].correctCount += 1
            if state.mistakes[idx].correctCount >= 2
                && state.currentQuiz == state.mistakes[idx].q {
                state.currentQuiz = ""
            }
        } else {
            state.mistakes[idx].count += 1
        }
        return (true, correct, state.mistakes[idx].correct)
    }

    // MARK: - Workpack

    struct PackItem: Equatable {
        let itemId: String
        let sourceText: String
    }
    struct Workpack: Equatable {
        let packId: String
        let taskType: String
        let instruction: String
        let items: [PackItem]
    }
    struct PackRow: Equatable {
        let packId: String
        let itemId: String
        let question: String
        let answer: String
        let idempotencyKey: String
    }
    struct Gate: Equatable {
        let submitted: Int
        let passed: Int
        let rejected: Int
    }

    static let samplePack = Workpack(
        packId: "kit-sample-001", taskType: "qa_generate",
        instruction: "教材テキストから、初心者向けの質問と"
            + "回答を1組作ってください。回答は結論を先に。",
        items: [
            PackItem(itemId: "i001", sourceText:
                "オフライン中は外部へ送信せず、端末内頭脳で"
                + "会話・要約・下書きができます。ネット必須の"
                + "指示は保留キューに入ります。"),
            PackItem(itemId: "i002", sourceText:
                "送信・支払い・削除・署名は、実行前に必ず"
                + "承認カードで確認します。緊急停止はいつでも"
                + "押せます。"),
            PackItem(itemId: "i003", sourceText:
                "間違えた回答は一覧に集めて再学習でき、"
                + "AIテストで正解すると家が少しずつ建築"
                + "されていきます。"),
        ])

    static func validateWorkpack(_ pack: Workpack) -> [String] {
        var reasons: [String] = []
        if pack.packId.trimmingCharacters(
            in: .whitespaces).isEmpty {
            reasons.append("missing_pack_id")
        }
        if !["qa_generate", "paraphrase", "evaluate"]
            .contains(pack.taskType) {
            reasons.append("bad_task_type")
        }
        if pack.items.isEmpty { reasons.append("missing_items") }
        if pack.items.count > 50 {
            reasons.append("too_many_items")
        }
        var seen = Set<String>()
        for item in pack.items {
            if item.itemId.trimmingCharacters(
                in: .whitespaces).isEmpty {
                reasons.append("missing_item_id")
            } else if !seen.insert(item.itemId).inserted {
                reasons.append("duplicate_item_id")
            }
            let src = item.sourceText.trimmingCharacters(
                in: .whitespacesAndNewlines)
            if src.count < 10 {
                reasons.append("source_too_short")
            }
            if src.count > 4000 {
                reasons.append("source_too_long")
            }
            if isSecret(src) {
                reasons.append("secret_in_source")
            }
        }
        if isSecret(pack.instruction) {
            reasons.append("secret_in_instruction")
        }
        return reasons
    }

    private static func idemKey(_ packId: String,
                                _ itemId: String,
                                _ question: String,
                                _ answer: String) -> String {
        // FNV-1a 64-bit x2 (dedupe key only; the server
        // gate re-checks on submit, preparing).
        func hash(_ seed: UInt64, _ text: String) -> UInt64 {
            var h = seed
            for byte in text.utf8 {
                h ^= UInt64(byte)
                h = h &* 1099511628211
            }
            return h
        }
        let text = "\(packId)|\(itemId)|\(question)|\(answer)"
        return String(format: "%016llx%016llx",
                      hash(1469598103934665603, text),
                      hash(1099511628211, text))
    }

    static func draftOutput(_ item: PackItem)
        -> (String, String) {
        let src = item.sourceText.trimmingCharacters(
            in: .whitespacesAndNewlines)
        return ("次の内容について教えてください: "
                + String(src.prefix(24)) + "…",
                "結論: \(src) 注意: これは端末内で作った"
                + "下書きです。本格的な生成は\(modelLabel)"
                + "導入後（準備中）。")
    }

    static func gateCheck(_ rows: [PackRow]) -> Gate {
        var seen = Set<String>()
        var passed = 0, rejected = 0
        for row in rows {
            var bad = false
            if row.packId.isEmpty || row.itemId.isEmpty {
                bad = true
            }
            if row.question.count < 8 { bad = true }
            if row.answer.count < 20 { bad = true }
            if row.answer.contains("わかりません")
                || row.answer.contains("答えられません") {
                bad = true
            }
            if ["必ず儲かる", "利益保証", "絶対に上がる",
                "収益保証"].contains(where: {
                    row.answer.contains($0) }) {
                bad = true
            }
            if isSecret(row.question) || isSecret(row.answer) {
                bad = true
            }
            if !seen.insert(row.idempotencyKey).inserted {
                bad = true
            }
            if bad { rejected += 1 } else { passed += 1 }
        }
        return Gate(submitted: rows.count, passed: passed,
                    rejected: rejected)
    }

    /// 作業パックを端末内で実行。提出はしない。
    static func runWorkpackLocal(_ pack: Workpack)
        -> ([PackRow], Gate)? {
        if !validateWorkpack(pack).isEmpty { return nil }
        let rows = pack.items.map { item -> PackRow in
            let (q, a) = draftOutput(item)
            return PackRow(packId: pack.packId,
                itemId: item.itemId, question: q, answer: a,
                idempotencyKey: idemKey(pack.packId,
                    item.itemId, q, a))
        }
        return (rows, gateCheck(rows))
    }

    static func finetunePlanText(platform: String = "phone",
                                 vramMib: Int? = nil,
                                 emergencyStopped: Bool = false)
        -> String {
        if platform != "windows" {
            return "重い学習はスマホ内では行いません。"
                + "PC／クラウド側で準備中です。スマホでは"
                + "間違い再学習と作業パック下書きが端末内で"
                + "動きます。"
        }
        if emergencyStopped {
            return "緊急停止中のため学習計画も進めません。"
        }
        let small = (vramMib ?? 0) < 5120
        let scale = small ? "1.7B級" : "4B級"
        let est = small ? "約2〜2.5GB" : "約3.5〜4.5GB"
        let band = small ? "VRAM6GB未満／GPUなし"
            : classifyDevice(platform: "windows",
                             vramMib: vramMib).band
        return "\(band)では\(modelLabel)（\(scale)）の"
            + "QLoRA学習が\(est)目安で収まる計画です。実行は"
            + "承認後・準備中（この画面では学習を開始しません）。"
    }

    // MARK: - Profile / templates / learn / contribute

    @discardableResult
    static func setProfile(_ state: State,
                           text: String) -> Bool {
        let clean = String(text.trimmingCharacters(
            in: .whitespacesAndNewlines).prefix(4000))
        if isSecret(clean) { return false }
        state.profile = clean
        return true
    }

    static func applyTemplate(_ state: State,
                              templateId: String) -> String? {
        guard let t = templates.first(where: {
            $0.id == templateId }) else { return nil }
        if t.kind == "profile" {
            setProfile(state, text: t.body)
            return "「\(t.title)」をあなた専用AIのカスタム"
                + "指示にしました（端末内・準備中）。"
        }
        return "「\(t.title)」の指示文です。入力欄で埋めて"
            + "から送ってください（自動送信しません）。\n"
            + t.body
    }

    /// 会話から学ぶ（承認制）: 希望らしい発言だけ候補化。
    static func proposeLearning(_ state: State,
                                userTexts: [String])
        -> [String] {
        let hints = ["してほしい", "してください", "いつも",
                     "毎回", "短く", "詳しく", "簡潔に",
                     "要点から", "結論を先に", "日本語で",
                     "英語で"]
        let profileNorm = norm(state.profile)
        var proposals: [String] = []
        for raw in userTexts {
            if proposals.count >= 8 { break }
            let text = raw.trimmingCharacters(
                in: .whitespacesAndNewlines)
            if text.count < 8 || text.count > 200 { continue }
            if isSecret(text) { continue }
            if !hints.contains(where: { text.contains($0) }) {
                continue
            }
            if profileNorm.contains(norm(text)) { continue }
            if proposals.contains(where: {
                norm($0) == norm(text) }) { continue }
            proposals.append(text)
        }
        state.learnProposals = proposals
        return proposals
    }

    @discardableResult
    static func approveProposal(_ state: State, index: Int,
                                approved: Bool) -> Bool {
        guard state.learnProposals.indices.contains(index)
        else { return false }
        let item = state.learnProposals.remove(at: index)
        if approved {
            state.profile = String(
                (state.profile.trimmingCharacters(
                    in: .whitespacesAndNewlines)
                    + "\n" + item)
                    .trimmingCharacters(
                        in: .whitespacesAndNewlines)
                    .prefix(4000))
        }
        return true
    }

    static func detectPersonalInfo(_ text: String) -> [String] {
        let patterns: [(String, String)] = [
            ("email",
             "[A-Za-z0-9._%+\\-]+@[A-Za-z0-9.\\-]+\\.[A-Za-z]{2,}"),
            ("evm_address", "\\b0x[0-9a-fA-F]{40}\\b"),
            ("private_key", "\\b(?:0x)?[0-9a-fA-F]{64}\\b"),
            ("phone",
             "\\+\\d{1,3}[\\- ]?\\d[\\d\\- ]{7,}\\d"
                + "|\\b0\\d{1,4}[- ]\\d{1,4}[- ]\\d{4}\\b"
                + "|\\b0[789]0\\d{8}\\b"),
            ("card_number",
             "\\b(?:\\d{4}[- ]){3}\\d{1,4}\\b|\\b\\d{13,19}\\b"),
        ]
        return patterns.compactMap { kind, pattern in
            text.range(of: pattern,
                       options: .regularExpression) != nil
                ? kind : nil
        }
    }

    /// 学習貢献ペア抽出（警告付き・提出は承認後・準備中）。
    static func buildContributePairs(
        history: [(String, String)])
        -> [(String, String, [String])] {
        var pairs: [(String, String, [String])] = []
        var i = 0
        while i + 1 < history.count {
            let (role, q) = history[i]
            let (nextRole, a) = history[i + 1]
            if role == "user" && nextRole == "assistant" {
                pairs.append((q, a,
                    detectPersonalInfo(q + "\n" + a)))
                i += 2
            } else {
                i += 1
            }
        }
        return pairs
    }

    // MARK: - Chat commands

    private static func splitPair(_ text: String)
        -> (String, String)? {
        for sep in ["｜", "|"] {
            if let range = text.range(of: sep) {
                return (String(text[..<range.lowerBound])
                            .trimmingCharacters(
                                in: .whitespaces),
                        String(text[range.upperBound...])
                            .trimmingCharacters(
                                in: .whitespaces))
            }
        }
        return nil
    }

    private static func afterColon(_ text: String) -> String {
        for sep in ["：", ":"] {
            if let range = text.range(of: sep) {
                return String(text[range.upperBound...])
                    .trimmingCharacters(in: .whitespaces)
            }
        }
        return ""
    }

    static func handleCommand(_ state: State, text: String,
                              platform: String = "phone",
                              ramGb: Double? = nil,
                              vramMib: Int? = nil,
                              online: Bool = true,
                              confidential: Bool = false,
                              emergencyStopped: Bool = false,
                              modelReady: Bool = false)
        -> (handled: Bool, reply: String) {
        let raw = text.trimmingCharacters(
            in: .whitespacesAndNewlines)
        if raw.isEmpty { return (false, "") }
        func done(_ reply: String) -> (Bool, String) {
            (true, reply)
        }
        switch raw {
        case "キット状態", "ローカルキット", "学習キット状態":
            return done(statusLines(state, platform: platform,
                ramGb: ramGb, vramMib: vramMib, online: online,
                confidential: confidential,
                modelReady: modelReady)
                .joined(separator: "\n"))
        case "学習協力オン", "学習協力ON", "学習協力を入れる":
            state.learningOptIn = true
            return done("学習協力をONにしました。本文は記録"
                + "せず、成功・時間などの最小記録だけを端末内"
                + "キューへ保存します。同期は承認後・準備中で、"
                + "付与額の約束はありません。")
        case "学習協力オフ", "学習協力OFF", "学習協力を切る":
            state.learningOptIn = false
            return done("学習協力をOFFにしました（既定OFF）。"
                + "新しい記録は保存しません。")
        case "AIテスト", "あいテスト", "間違いテスト":
            guard let quiz = nextQuiz(state) else {
                return done("AIテストの問題はまだありません。"
                    + "「間違い登録：質問｜正しい答え」で登録"
                    + "すると出題できます（準備中）。")
            }
            state.currentQuiz = quiz.q
            return done("AIテスト: \(quiz.q)\n"
                + "「回答：あなたの答え」で答えてください。"
                + "正解すると家が建築されます。")
        case "作業パック", "作業パックを試す", "学習パック":
            guard let (_, gate) = runWorkpackLocal(samplePack)
            else { return done("作業パックを実行できません"
                + "でした（準備中）。") }
            let route = routeTask(kind: "workpack_submit",
                online: online, confidential: confidential,
                emergencyStopped: emergencyStopped,
                platform: platform)
            if route.route == "hold" {
                holdItem(state, kind: "workpack_submit",
                    text: "作業パック \(samplePack.packId) "
                        + "通過\(gate.passed)件の提出",
                    reason: "offline")
            }
            return done("作業パック（サンプル"
                + "\(samplePack.packId)）を端末内で実行"
                + "しました: 提出候補\(gate.submitted)件、"
                + "品質ゲート通過\(gate.passed)件、却下"
                + "\(gate.rejected)件。\n生成は端末内下書き"
                + "です（本格生成は\(modelLabel)導入後・"
                + "準備中）。提出は\(route.reason)")
        case "学習キット", "ファインチューニング", "モデル学習":
            return done(finetunePlanText(platform: platform,
                vramMib: vramMib,
                emergencyStopped: emergencyStopped))
        case "いいね学習", "👍学習":
            react(state, up: true)
            return done("👍を学習に記録しました（端末内）。"
                + "クレジット実付与は準備中です。")
        case "テンプレート", "指示テンプレート":
            return done("指示テンプレート集（アプリ内・準備中）:\n"
                + templates.map {
                    "- \($0.title)（\($0.id)）"
                }.joined(separator: "\n")
                + "\n「テンプレート適用：ID」で使えます。")
        case "カスタム指示", "あなた専用AI":
            return done("カスタム指示（あなた専用AI・端末内）:\n"
                + (state.profile.isEmpty
                    ? "未設定です。「カスタム指示：〜」で設定、"
                        + "「テンプレート」で型から選べます"
                        + "（準備中）。"
                    : state.profile))
        default:
            break
        }
        let pairPrefixes: [(String, Bool, String)] = [
            ("間違い登録：", true, "間違い"),
            ("間違い登録:", true, "間違い"),
            ("答え登録：", false, "答え"),
            ("答え登録:", false, "答え"),
        ]
        for (prefix, isMistake, label) in pairPrefixes
        where raw.hasPrefix(prefix) {
            guard let pair = splitPair(
                String(raw.dropFirst(prefix.count))) else {
                return done("形式は「\(prefix)質問｜正しい答え」"
                    + "です。")
            }
            let (ok, merged) = isMistake
                ? addMistake(state, q: pair.0, correct: pair.1)
                : addAnswer(state, q: pair.0, a: pair.1)
            if !ok {
                return done("登録できませんでした（空欄、または"
                    + "秘密らしい内容は受け付けません）。")
            }
            return done("\(label)を端末内に登録しました"
                + (merged ? "（同じ質問は統合しました）。" : "。")
                + "外部送信はしていません（準備中）。")
        }
        if raw.hasPrefix("よく聞かれる：")
            || raw.hasPrefix("よく聞かれる:") {
            return done(addFaq(state, q: afterColon(raw))
                ? "よく聞かれる質問として端末内に記録しました"
                    + "（回数の多い順に先に学習・準備中）。"
                : "記録できませんでした（空欄、または秘密"
                    + "らしい内容は受け付けません）。")
        }
        if raw.hasPrefix("保存した答え：")
            || raw.hasPrefix("保存した答え:") {
            if let hit = reuseAnswer(state,
                                     q: afterColon(raw)) {
                return done("\(hit.0)\n（\(hit.1)を再利用・"
                    + "\(hit.2)回目・端末内）")
            }
            return done("保存した答えはまだありません。よく"
                + "聞かれる質問として記録しました（準備中）。")
        }
        if raw.hasPrefix("回答：") || raw.hasPrefix("回答:") {
            if state.currentQuiz.isEmpty {
                return done("出題中の問題がありません。先に"
                    + "「AIテスト」と送ってください。")
            }
            let (ok, correct, expected) = gradeAnswer(
                state, q: state.currentQuiz,
                userAnswer: afterColon(raw))
            if !ok {
                return done("採点できませんでした。答えを入れて"
                    + "ください。")
            }
            let house = houseStage(correct: state.houseCorrect)
            return done(correct
                ? "正解です。家は「\(house.1)」（正解"
                    + "\(state.houseCorrect)回）。2回正解で"
                    + "「覚えた」になります。"
                : "惜しいです。正しい答えは「\(expected)」"
                    + "です。再学習待ちに戻しました。")
        }
        if raw.hasPrefix("テンプレート適用：")
            || raw.hasPrefix("テンプレート適用:") {
            return done(applyTemplate(state,
                templateId: afterColon(raw))
                ?? "そのテンプレートはありません。")
        }
        if raw.hasPrefix("カスタム指示：")
            || raw.hasPrefix("カスタム指示:") {
            return done(setProfile(state, text: afterColon(raw))
                ? "カスタム指示を端末内に保存しました"
                    + "（あなた専用AI・同期は準備中）。"
                : "保存できませんでした（秘密らしい内容は"
                    + "受け付けません）。")
        }
        if let action = detectApprovalAction(raw),
           raw.contains("キット") || raw.contains("学習") {
            return done("\(action)の前に承認カードで確認が"
                + "必要です。キット内では実行しません（準備中）。")
        }
        return (false, "")
    }
}
