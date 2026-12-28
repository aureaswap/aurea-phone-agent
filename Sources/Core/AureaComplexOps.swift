// 複雑な指示への対応 (2026-12-26, 準備中,
// Android ComplexOps / Windows complex-ops.js parity).
// Pure logic: a long multi-step instruction is
// decomposed into a plan and run as plan -> observe
// screen -> act -> verify -> recover on failure.
// Send / purchase / delete / contract / pay steps
// always need a fresh approval card; a denied step is
// skipped; emergency stop halts everything and
// releasing it clears approvals; mid-run extra
// instructions are decomposed and inserted right after
// the current step; failure walks a recovery ladder
// (wait and re-observe, alternative route,
// self-diagnosis) and only then fails with a reason
// and a concrete next hand.
import Foundation

enum AureaComplexOps {
    static let title = "複雑な指示（準備中）"
    static let menuLabel = "複雑な指示を計画して実行（準備中）"
    static let maxSteps = 20
    static let maxQueuedSteps = 10
    static let maxAttempts = 3

    enum Kind: Equatable {
        case observe, navigate, input, act, send
        case purchase, delete, contract, pay, verify
    }

    enum Phase: Equatable { case observe, act, verify }

    enum Status: Equatable {
        case pending, running, waitingApproval
        case done, recovered, failed, skipped
    }

    struct Step: Equatable {
        var id: Int
        var text: String
        var kind: Kind
        var phase: Phase = .observe
        var status: Status = .pending
        var attempts: Int = 0
        var approved: Bool = false
        var queued: Bool = false
        var note: String = ""
    }

    struct Plan: Equatable {
        var goal: String
        var steps: [Step]
        var truncated: Bool = false
        var emergencyStop: Bool = false
        var queuedTexts: [String] = []
    }

    struct ApprovalCard: Equatable {
        var title: String
        var what: String
        var whereLabel: String
        var risk: String
        var reversible: Bool
        var allowLabel: String
        var denyLabel: String
    }

    struct Decision: Equatable {
        var action: String
        var stepIndex: Int
        var reason: String
        var card: ApprovalCard? = nil
    }

    private static let kindWords: [(Kind, [String])] = [
        (.pay, ["支払", "振込", "送金", "決済",
                "pay ", "payment", "transfer money"]),
        (.purchase, ["購入", "買って", "買う", "注文",
                     "buy", "purchase", "order "]),
        (.contract, ["契約", "申し込", "申込", "登録して",
                     "subscribe", "sign up", "contract"]),
        (.delete, ["削除", "消して", "消す",
                   "delete", "remove "]),
        (.send, ["送信", "送って", "投稿", "返信",
                 "send", "post ", "reply", "submit"]),
        (.verify, ["確認", "チェック", "確かめ",
                   "verify", "check "]),
        (.observe, ["見て", "探し", "調べ", "検索",
                    "look", "search", "find "]),
        (.input, ["入力", "書いて", "記入",
                  "type ", "enter ", "fill "]),
        (.navigate, ["開いて", "開く", "移動", "行って",
                     "open ", "go to", "navigate"]),
    ]

    static func needsApproval(_ kind: Kind) -> Bool {
        switch kind {
        case .send, .purchase, .delete, .contract, .pay:
            return true
        default:
            return false
        }
    }

    private static func norm(_ s: String) -> String {
        var out = s.split(whereSeparator: {
            $0 == " " || $0 == "\t" || $0 == "\n"
        }).joined(separator: " ")
        while out.hasSuffix("、") || out.hasSuffix("。") {
            out.removeLast()
        }
        return out.trimmingCharacters(in: .whitespaces)
    }

    static func classify(_ text: String) -> Kind {
        let t = " " + norm(text).lowercased() + " "
        for (kind, words) in kindWords {
            if words.contains(where: { t.contains($0) }) {
                return kind
            }
        }
        return .act
    }

    static func decompose(
        _ text: String) -> (steps: [Step], truncated: Bool) {
        var joined = text
            .replacingOccurrences(of: "\r\n", with: "。")
            .replacingOccurrences(of: "\n", with: "。")
        for connector in ["それから", "その後で", "その後",
                          "、次に", "次に", "そして",
                          "してから", "終わったら",
                          "できたら", "and then",
                          "after that", "then,", "next,"] {
            joined = joined.replacingOccurrences(
                of: connector, with: "。")
        }
        let parts = joined
            .components(separatedBy: CharacterSet(
                charactersIn: "。；;"))
            .map { norm($0) }
            .filter { !$0.isEmpty }
        var split: [String] = []
        for p in parts {
            let segs = p.components(separatedBy: "、")
                .map { norm($0) }.filter { !$0.isEmpty }
            if segs.count > 1
                && segs.allSatisfy({ $0.count >= 4 }) {
                split += segs
            } else {
                split.append(p)
            }
        }
        var merged: [String] = []
        for s in split {
            if s.count < 3, let last = merged.last {
                merged[merged.count - 1] = last + "、" + s
            } else {
                merged.append(s)
            }
        }
        var truncated = false
        var texts = merged
        if texts.count > maxSteps {
            truncated = true
            let tail = texts.dropFirst(maxSteps - 1)
                .joined(separator: "、")
            texts = Array(texts.prefix(maxSteps - 1))
                + [tail]
        }
        let steps = texts.enumerated().map { i, s in
            Step(id: i + 1, text: String(s.prefix(200)),
                 kind: classify(s))
        }
        return (steps, truncated)
    }

    static func makePlan(_ text: String) -> Plan {
        let d = decompose(text)
        return Plan(goal: String(norm(text).prefix(200)),
                    steps: d.steps, truncated: d.truncated)
    }

    static func currentIndex(_ plan: Plan) -> Int {
        plan.steps.firstIndex {
            $0.status == .pending || $0.status == .running
                || $0.status == .waitingApproval
        } ?? -1
    }

    static func kindLabel(_ kind: Kind) -> String {
        switch kind {
        case .observe: return "画面確認"
        case .navigate: return "移動"
        case .input: return "入力"
        case .act: return "操作"
        case .send: return "送信"
        case .purchase: return "購入"
        case .delete: return "削除"
        case .contract: return "契約・申込み"
        case .pay: return "支払い"
        case .verify: return "確認"
        }
    }

    static func approvalCard(_ step: Step) -> ApprovalCard {
        let reversible: Bool
        let risk: String
        switch step.kind {
        case .delete:
            reversible = false
            risk = "消したものは元に戻せない場合があります"
        case .pay, .purchase:
            reversible = false
            risk = "お金が発生します"
        case .contract:
            reversible = false
            risk = "契約・申込みが確定します"
        case .send:
            reversible = false
            risk = "相手に届き、取り消せない場合があります"
        default:
            reversible = true
            risk = "相手に届き、取り消せない場合があります"
        }
        return ApprovalCard(
            title: "承認が必要です", what: step.text,
            whereLabel: kindLabel(step.kind), risk: risk,
            reversible: reversible,
            allowLabel: "許可", denyLabel: "許可しない")
    }

    static func nextDecision(_ plan: Plan) -> Decision {
        if plan.emergencyStop {
            return Decision(
                action: "halted", stepIndex: -1,
                reason: "緊急停止中です。解除するまで操作しません")
        }
        let i = currentIndex(plan)
        if i < 0 {
            return Decision(action: "complete",
                            stepIndex: -1,
                            reason: "全ての手順が終わりました")
        }
        let step = plan.steps[i]
        if needsApproval(step.kind) && !step.approved {
            return Decision(
                action: "requestApproval", stepIndex: i,
                reason: kindLabel(step.kind)
                    + "は承認が必要です",
                card: approvalCard(step))
        }
        switch step.phase {
        case .observe:
            return Decision(action: "observe", stepIndex: i,
                            reason: "操作の前に画面を確認します")
        case .act:
            return Decision(action: "act", stepIndex: i,
                            reason: step.text)
        case .verify:
            return Decision(
                action: "verify", stepIndex: i,
                reason: "操作の結果を画面で再確認します")
        }
    }

    struct Advice: Equatable {
        var reason: String
        var nextHand: String
        var selfDiag: Bool
    }

    static func failureAdvice(_ kind: String) -> Advice {
        switch kind {
        case "notFound":
            return Advice(
                reason: "目的のボタンや欄が見つかりませんでした",
                nextHand: "画面をスクロールして探し直すか、別の開き方を試します",
                selfDiag: false)
        case "unchanged":
            return Advice(
                reason: "操作しても画面が変わりませんでした",
                nextHand: "少し待って再確認し、変わらなければ別の方法を試します",
                selfDiag: false)
        case "timeout":
            return Advice(
                reason: "読み込みが終わりませんでした",
                nextHand: "待ってから再確認し、ダメなら戻って開き直します",
                selfDiag: false)
        case "offline":
            return Advice(
                reason: "接続が切れている可能性があります",
                nextHand: "自己診断で接続を確認してから続けます",
                selfDiag: true)
        case "permission":
            return Advice(
                reason: "許可が足りない可能性があります",
                nextHand: "自己診断で許可の状態を確認し、必要な設定を開きます",
                selfDiag: true)
        case "accessibility":
            return Advice(
                reason: "画面操作の許可が切れている可能性があります",
                nextHand: "自己診断でユーザー補助の状態を確認します",
                selfDiag: true)
        default:
            return Advice(
                reason: "うまくいきませんでした",
                nextHand: "画面を確認し直して、別の方法を試します",
                selfDiag: false)
        }
    }

    private static func failStep(
        _ step: Step, _ kind: String) -> Step {
        var s = step
        s.attempts += 1
        let advice = failureAdvice(kind)
        if advice.selfDiag && s.attempts < maxAttempts {
            s.status = .running
            s.phase = .observe
            s.note = advice.reason
                + "。自己診断で直してから続けます"
        } else if s.attempts >= maxAttempts {
            s.status = .failed
            s.note = advice.reason
                + "。次の手：" + advice.nextHand
        } else if s.attempts == 1 {
            s.status = .running
            s.phase = .observe
            s.note = advice.reason
                + "。待って画面を再確認します"
        } else {
            s.status = .running
            s.phase = .observe
            s.note = advice.reason + "。別の方法で試します"
        }
        return s
    }

    static func advance(
        _ plan: Plan, _ event: String) -> Plan {
        var p = plan
        if event == "emergencyStop" {
            p.emergencyStop = true
            return p
        }
        if event == "releaseStop" {
            p.emergencyStop = false
            for idx in p.steps.indices {
                if needsApproval(p.steps[idx].kind) {
                    p.steps[idx].approved = false
                }
                if p.steps[idx].status == .running
                    || p.steps[idx].status
                        == .waitingApproval {
                    p.steps[idx].status = .pending
                    p.steps[idx].phase = .observe
                }
            }
            return p
        }
        if p.emergencyStop { return p }
        let i = currentIndex(p)
        if i < 0 { return p }
        var step = p.steps[i]
        switch event {
        case "approved":
            step.approved = true
            step.status = .running
            step.phase = .observe
        case "denied":
            step.status = .skipped
            step.note = "許可されなかったため、この手順は行いません"
        case "screenReady":
            step.status = .running
            step.phase = .act
        case "screenNotReady":
            step.attempts += 1
            if step.attempts >= maxAttempts {
                let adv = failureAdvice("timeout")
                step.status = .failed
                step.note = adv.reason
                    + "。次の手：" + adv.nextHand
            } else {
                step.status = .running
                step.phase = .observe
                step.note = "読み込みを待って画面を再確認します（"
                    + String(step.attempts) + "回目）"
            }
        case "acted":
            step.status = .running
            step.phase = .verify
        case "verifiedOk":
            step.status = step.attempts > 0
                ? .recovered : .done
            step.note = step.attempts > 0
                ? "回復して完了しました" : "完了しました"
        case "verifiedNg":
            step = failStep(step, "unchanged")
        default:
            if event.hasPrefix("failed:") {
                step = failStep(
                    step,
                    String(event.dropFirst("failed:".count)))
            }
        }
        p.steps[i] = step
        return p
    }

    static func queueInstruction(
        _ plan: Plan, _ text: String) -> Plan? {
        let t = norm(text)
        if t.isEmpty || plan.emergencyStop { return nil }
        if plan.queuedTexts.contains(t) { return nil }
        let i = currentIndex(plan)
        if i >= 0 && plan.steps[i].text == t { return nil }
        let added = decompose(t).steps
        let queuedCount = plan.steps.filter {
            $0.queued
        }.count
        if queuedCount + added.count > maxQueuedSteps {
            return nil
        }
        var p = plan
        let marked = added.map { s -> Step in
            var out = s
            out.queued = true
            return out
        }
        let at = i >= 0 ? i + 1 : p.steps.count
        p.steps.insert(contentsOf: marked, at: at)
        for idx in p.steps.indices {
            p.steps[idx].id = idx + 1
        }
        p.queuedTexts.append(t)
        return p
    }

    /// Steps that must pass the approval card before
    /// the plan may be submitted (send / purchase /
    /// delete / contract / pay).
    static func approvalSteps(_ plan: Plan) -> [Step] {
        plan.steps.filter { needsApproval($0.kind) }
    }

    /// A plan may run only with steps, outside
    /// emergency stop, and after the approval card
    /// when it contains approval steps.
    static func canRun(
        _ plan: Plan, emergencyStopped: Bool,
        approvalGranted: Bool
    ) -> Bool {
        !emergencyStopped && !plan.emergencyStop
            && !plan.steps.isEmpty
            && (approvalSteps(plan).isEmpty
                || approvalGranted)
    }

    /// Step goals handed to the execution engine in
    /// order. Secret-shaped steps are never submitted;
    /// the caller reports how many were held back.
    static func submissionGoals(
        _ plan: Plan
    ) -> (goals: [String], heldBack: Int) {
        var goals: [String] = []
        var held = 0
        for step in plan.steps {
            if AureaSharedSpace.containsSecret(step.text) {
                held += 1
            } else {
                goals.append(step.text)
            }
        }
        return (goals, held)
    }

    static func progressLines(
        _ plan: Plan, preparing: Bool = true
    ) -> [String] {
        let done = plan.steps.filter {
            $0.status == .done || $0.status == .recovered
        }.count
        let failed = plan.steps.filter {
            $0.status == .failed
        }.count
        let skipped = plan.steps.filter {
            $0.status == .skipped
        }.count
        let current = currentIndex(plan)
        var head = "進捗：" + String(done) + "／"
            + String(plan.steps.count) + " 完了"
        if failed > 0 {
            head += "、失敗 " + String(failed)
        }
        if skipped > 0 {
            head += "、見送り " + String(skipped)
        }
        if plan.emergencyStop { head += "（緊急停止中）" }
        if preparing { head += "（準備中）" }
        var lines = [head]
        for (i, s) in plan.steps.enumerated() {
            let mark: String
            let label: String
            switch s.status {
            case .pending: mark = "・"; label = "これから"
            case .running: mark = "▶"; label = "実行中"
            case .waitingApproval:
                mark = "？"; label = "承認待ち"
            case .done: mark = "○"; label = "成功"
            case .recovered:
                mark = "◎"; label = "回復して成功"
            case .failed: mark = "×"; label = "失敗"
            case .skipped: mark = "−"; label = "見送り"
            }
            var line = mark + " " + String(i + 1) + ". "
                + s.text + "（" + kindLabel(s.kind)
                + "・" + label + "）"
            if needsApproval(s.kind) && !s.approved
                && (s.status == .pending
                    || s.status == .waitingApproval) {
                line += "（承認が必要）"
            }
            if i == current { line += " ← 今ここ" }
            if !s.note.isEmpty { line += "：" + s.note }
            lines.append(line)
        }
        return lines
    }
}
