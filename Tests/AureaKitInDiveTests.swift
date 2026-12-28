// Tests for AureaKitInDive (2026-12-28, preparing):
// local kit + learning kit inside the app, same spec as
// Android KitInDive / Windows kit.js / PC kit_in_dive.py.
import Foundation

typealias K = AureaKitInDive

// Device classification.
expectEqual(K.classifyDevice(ramGb: 4).modelScale, "0.5B級")
expectEqual(K.classifyDevice(ramGb: 8).modelScale, "1.5B級")
expectEqual(K.classifyDevice(ramGb: 8).downloadCapMb, 1200)
expectEqual(K.classifyDevice(platform: "windows",
                             vramMib: 6144).band, "6GB帯")
expect(K.classifyDevice(ramGb: 16).reason
    .contains("勝手に取得しません"))
expectEqual(K.tokPerSec(count: 69,
                        durationNs: 1_000_000_000), 69)

// Status is honest about preparing pieces.
let s0 = K.State()
let status = K.statusLines(s0, ramGb: 8)
    .joined(separator: "\n")
expect(status.contains("AUREA AIモデル"))
expect(status.contains("未導入（準備中）"))
expect(status.contains("学習協力: OFF"))

// Approval + routing.
expectEqual(K.detectApprovalAction("購入して"), "支払い")
expect(K.detectApprovalAction("こんにちは") == nil)
expectEqual(K.routeTask(kind: "quiz", online: false).route,
            "on_device")
expectEqual(K.routeTask(kind: "workpack_submit",
                        online: false).route, "hold")
expectEqual(K.routeTask(kind: "learning_sync").route,
            "approval_wait")
expectEqual(K.routeTask(kind: "workpack_submit",
                        emergencyStopped: true).route, "blocked")
expectEqual(K.routeTask(kind: "finetune").route, "hold")

// Learning opt-in: off by default, minimal + idempotent.
let s = K.State()
expect(!K.recordLearning(s, success: true, durationS: 1.2,
                         eventId: "e1"))
expectEqual(s.learningQueue.count, 0)
s.learningOptIn = true
expect(K.recordLearning(s, success: true, durationS: 1.2,
                        eventId: "e1"))
expect(!K.recordLearning(s, success: true, durationS: 1.0,
                         eventId: "e1"))
expectEqual(s.learningQueue.count, 1)

// Mistakes / FAQ / dedupe / reuse.
expect(K.addMistake(s, q: "料金は？", correct: "$9から").0)
expect(K.addMistake(s, q: "料金は?", correct: "$9から").1)
expectEqual(s.mistakes.count, 1)
expectEqual(s.mistakes[0].count, 2)
expect(!K.addMistake(s, q: "password is x", correct: "y").0)
K.addFaq(s, q: "使い方")
K.addFaq(s, q: "料金")
K.addFaq(s, q: "料金")
expectEqual(K.faqQueue(s).first?.q, "料金")
s.faq.append(K.Faq(q: "料金？", count: 2))
expectEqual(K.dedupe(s), 1)
expectEqual(K.reuseAnswer(s, q: "料金は")?.1, "間違いの直し")
expect(K.reuseAnswer(s, q: "未知の質問") == nil)

// Quiz / house / levels.
let s2 = K.State()
K.addMistake(s2, q: "首都は？", correct: "東京")
expectEqual(K.nextQuiz(s2)?.q, "首都は？")
expect(!K.gradeAnswer(s2, q: "首都は？",
                      userAnswer: "大阪").1)
expect(K.gradeAnswer(s2, q: "首都は",
                     userAnswer: "東京です").1)
expect(K.gradeAnswer(s2, q: "首都は？",
                     userAnswer: "東京").1)
expectEqual(K.houseStage(correct: s2.houseCorrect).1, "土台")
expect(K.nextQuiz(s2) == nil)
expectEqual(K.levelFromExp(1_000_000_000).0, 99)

// Workpack + gate + finetune plan.
let wp = K.runWorkpackLocal(K.samplePack)
expectEqual(wp?.1.submitted, 3)
expectEqual(wp?.1.passed, 3)
if let rows = wp?.0 {
    expectEqual(K.gateCheck(rows + [rows[0]]).rejected, 1)
}
let secretPack = K.Workpack(
    packId: "p1", taskType: "qa_generate", instruction: "",
    items: [K.PackItem(itemId: "i1",
        sourceText: "password を教えてくださいね")])
expect(K.validateWorkpack(secretPack)
    .contains("secret_in_source"))
expect(K.finetunePlanText().contains("スマホ内では行いません"))
expect(K.finetunePlanText(platform: "windows", vramMib: 6144)
    .contains("4B級"))

// Profile / templates / learn proposals / contribute.
expectEqual(K.templates.count, 19)
expect(K.applyTemplate(s, templateId: "balanced")?
    .contains("カスタム指示") == true)
expect(s.profile.contains("要点から"))
expect(K.applyTemplate(s, templateId: "summarize")?
    .contains("指示文") == true)
expect(!K.setProfile(s, text: "password は x"))
let proposals = K.proposeLearning(s, userTexts: [
    "いつも結論を先に短く答えてほしい", "今日の天気は？"])
expectEqual(proposals.count, 1)
expect(K.approveProposal(s, index: 0, approved: true))
expect(s.profile.contains("結論を先に"))
let pairs = K.buildContributePairs(history: [
    ("user", "連絡先は a@example.com です"),
    ("assistant", "承知しました"),
])
expectEqual(pairs.count, 1)
expect(pairs[0].2.contains("email"))

// Chat command flow + encode round trip.
let s3 = K.State()
expect(K.handleCommand(s3, text: "キット状態", ramGb: 8)
    .reply.contains("RAM6〜8GB"))
expect(K.handleCommand(s3, text: "間違い登録：首都は？｜東京")
    .handled)
expect(K.handleCommand(s3, text: "AIテスト").reply
    .contains("首都は？"))
expect(K.handleCommand(s3, text: "回答：東京").reply
    .contains("正解"))
let wpReply = K.handleCommand(s3, text: "作業パック",
                              online: false)
expect(wpReply.reply.contains("品質ゲート通過3件"))
expectEqual(s3.held.count, 1)
expect(!K.handleCommand(s3, text: "今日はいい天気ですね")
    .handled)
let restored = K.decode(K.encode(s3))
expectEqual(restored.mistakes.count, 1)
expectEqual(restored.mistakes.first?.correct, "東京")
expectEqual(restored.held.count, 1)

// Public copy hygiene.
for t in K.templates {
    expect(!t.body.lowercased().contains("qwen"))
    expect(!t.body.contains("オープンソース"))
}
print("AureaKitInDiveTests: PASS")
