import Foundation

// 自己診断＋追加指示 (準備中): real states only,
// queued instructions apply at the step boundary.

let checks = AureaSelfDiag.diagnose(
    AureaSelfDiag.Probe(
        online: true, notifications: false,
        microphone: true, signedIn: false))
expectEqual(checks.count, 10)
expect(AureaSelfDiag.summaryLine(checks)
    .contains("準備中"))
expect(AureaSelfDiag.reportLines(checks)
    .contains { $0.contains("あなたのタップが必要") })

var run = AureaSelfDiag.Running(
    current: "手順1", remaining: ["手順2"])
run = AureaSelfDiag.queueInstruction(run, "追加で確認")!
expectEqual(run.current, "手順1")
let advanced = AureaSelfDiag.advance(run)
expectEqual(advanced.current, "追加で確認")
expectEqual(advanced.remaining, ["手順2"])
expect(AureaSelfDiag.queueInstruction(
    run, "手順1") == nil)
expect(AureaSelfDiag.queueInstruction(
    AureaSelfDiag.Running(
        current: "a", remaining: [],
        emergencyStop: true), "b") == nil)
