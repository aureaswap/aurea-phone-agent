import Foundation

// 複雑な指示 (準備中): decompose, approval gate,
// observe -> act -> verify loop, recovery ladder,
// queued extra instructions, emergency stop.

let plan0 = AureaComplexOps.makePlan(
    "メールを開いて、未読を検索して、"
        + "それから返信を送信して、古いメールを削除して、"
        + "本を購入して、料金を支払って")
expectEqual(plan0.steps.map { $0.kind },
            [.navigate, .observe, .send, .delete,
             .purchase, .pay])
expect(plan0.steps.dropFirst(2).allSatisfy {
    AureaComplexOps.needsApproval($0.kind)
})

var loop = AureaComplexOps.makePlan("設定を開いて")
expectEqual(AureaComplexOps.nextDecision(loop).action,
            "observe")
loop = AureaComplexOps.advance(loop, "screenReady")
expectEqual(AureaComplexOps.nextDecision(loop).action,
            "act")
loop = AureaComplexOps.advance(loop, "acted")
expectEqual(AureaComplexOps.nextDecision(loop).action,
            "verify")
loop = AureaComplexOps.advance(loop, "verifiedOk")
expectEqual(AureaComplexOps.nextDecision(loop).action,
            "complete")
expectEqual(loop.steps[0].status, .done)

var gate = AureaComplexOps.makePlan("返信を送信して")
let decision = AureaComplexOps.nextDecision(gate)
expectEqual(decision.action, "requestApproval")
expectEqual(decision.card?.title, "承認が必要です")
expectEqual(decision.card?.allowLabel, "許可")
expectEqual(decision.card?.denyLabel, "許可しない")
gate = AureaComplexOps.advance(gate, "denied")
expectEqual(gate.steps[0].status, .skipped)

var ladder = AureaComplexOps.makePlan("ボタンを押して")
var notes: [String] = []
for _ in 0..<3 {
    ladder = AureaComplexOps.advance(ladder, "screenReady")
    ladder = AureaComplexOps.advance(ladder, "acted")
    ladder = AureaComplexOps.advance(ladder, "verifiedNg")
    notes.append(ladder.steps[0].note)
}
expectEqual(ladder.steps[0].status, .failed)
expect(notes[0].contains("再確認"))
expect(notes[1].contains("別の方法"))
expect(notes[2].contains("次の手"))

var recovered = AureaComplexOps.makePlan("ボタンを押して")
recovered = AureaComplexOps.advance(
    recovered, "failed:notFound")
recovered = AureaComplexOps.advance(
    recovered, "screenReady")
recovered = AureaComplexOps.advance(recovered, "acted")
recovered = AureaComplexOps.advance(
    recovered, "verifiedOk")
expectEqual(recovered.steps[0].status, .recovered)

let advice = AureaComplexOps.failureAdvice("offline")
expect(advice.selfDiag)
expect(advice.nextHand.contains("自己診断"))

var queued = AureaComplexOps.makePlan(
    "Aを開いて、Bを開いて")
queued = AureaComplexOps.queueInstruction(
    queued, "Cを検索して")!
expectEqual(queued.steps.map { $0.text },
            ["Aを開いて", "Cを検索して", "Bを開いて"])
expect(AureaComplexOps.queueInstruction(
    AureaComplexOps.makePlan("Aを開いて"),
    "Aを開いて") == nil)

var stopped = AureaComplexOps.makePlan("返信を送信して")
stopped = AureaComplexOps.advance(stopped, "approved")
stopped = AureaComplexOps.advance(
    stopped, "emergencyStop")
expectEqual(AureaComplexOps.nextDecision(stopped).action,
            "halted")
stopped = AureaComplexOps.advance(stopped, "releaseStop")
expectEqual(AureaComplexOps.nextDecision(stopped).action,
            "requestApproval")

let lines = AureaComplexOps.progressLines(
    AureaComplexOps.makePlan("設定を開いて、返信を送信して"))
expect(lines[0].contains("0／2"))
expect(lines[1].contains("今ここ"))
expect(lines[2].contains("承認が必要"))

// Submission wiring (2026-12-27): approval steps
// gate the whole plan, emergency stop blocks it,
// secret-shaped steps are held back, and the
// progress head drops 準備中 only when told to.
let runPlan = AureaComplexOps.makePlan(
    "設定を開いて、返信を送信して")
expectEqual(
    AureaComplexOps.approvalSteps(runPlan).count, 1)
expect(!AureaComplexOps.canRun(
    runPlan, emergencyStopped: false,
    approvalGranted: false))
expect(AureaComplexOps.canRun(
    runPlan, emergencyStopped: false,
    approvalGranted: true))
expect(!AureaComplexOps.canRun(
    runPlan, emergencyStopped: true,
    approvalGranted: true))
let safePlan = AureaComplexOps.makePlan("設定を開いて")
expect(AureaComplexOps.canRun(
    safePlan, emergencyStopped: false,
    approvalGranted: false))
let secretPlan = AureaComplexOps.makePlan(
    "設定を開いて、パスワードを入力して")
let submission = AureaComplexOps
    .submissionGoals(secretPlan)
expectEqual(submission.goals, ["設定を開いて"])
expectEqual(submission.heldBack, 1)
expect(AureaComplexOps.progressLines(
    safePlan, preparing: false)[0]
    .contains("準備中") == false)
expect(AureaComplexOps.progressLines(safePlan)[0]
    .contains("準備中"))
