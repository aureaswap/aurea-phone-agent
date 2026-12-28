// Tests for AureaWorkHistory (2026-12-27): the
// 作業ログ履歴 screen merges only real records —
// this iPhone's work log, the notice inbox and the
// AgentFleet task queue — with status filters and
// counts, UTC-only times, per-row devices, secret
// masking, and an honest 準備中・未接続 line for
// Windows while no real connection exists.
import Foundation

var fleet = AureaAgentFleet.defaultFleet()
let vert = fleet.agents[0]
let winMachine = fleet.machines(of: vert)[0]
let phoneMachine = fleet.machines(of: vert)[2]

// No work yet: only the real (empty) records, and
// Windows honestly reads 準備中・未接続.
var entries = AureaWorkHistory.build(
    workLog: [], notices: [], fleet: fleet)
expectEqual(entries.count, 0)
expectEqual(AureaWorkHistory.counts(entries)
    .map(\.count), [0, 0, 0, 0, 0])
expectEqual(AureaWorkHistory.counts(entries)
    .map(\.filter.label),
    ["全部", "実行中", "完了", "失敗", "承認待ち"])
let winNote = AureaWorkHistory.windowsNotice(fleet)
expect(winNote != nil)
expect(winNote!.contains("準備中・未接続"))
expect(winNote!.contains("1台"))

// Local work log -> 完了 on iPhone; notice inbox ->
// 承認待ち / 完了 on iPhone.
let workLog = [
    AureaWorkLog.entry(kind: "memoryAdded",
                       detail: "好きな色は緑", at: 1000),
    AureaWorkLog.entry(kind: "pinSet",
                       detail: "大事な話", at: 3000),
]
let notices = [
    AureaNoticeInbox.entry(kind: "approvalWaiting",
                           at: 2000)!,
    AureaNoticeInbox.entry(kind: "completed",
                           at: 4000)!,
]
entries = AureaWorkHistory.build(
    workLog: workLog, notices: notices, fleet: fleet)
expectEqual(entries.count, 4)
expectEqual(entries.map(\.at), [4000, 3000, 2000, 1000])
expect(entries.allSatisfy { $0.device == "iPhone" })
expectEqual(AureaWorkHistory
    .filtered(entries, .completed).count, 3)
expectEqual(AureaWorkHistory
    .filtered(entries, .awaitingApproval).count, 1)
expectEqual(AureaWorkHistory
    .filtered(entries, .running).count, 0)
expectEqual(AureaWorkHistory
    .filtered(entries, .failed).count, 0)

// Fleet queue: state-changing work for the Windows
// machine waits for approval; plain work queues as
// 待機中（準備中・未接続）, never 実行中, while the
// machine is not really connected.
expect(fleet.enqueueTask(
    agentId: vert.id, title: "Windowsで資料を送る",
    stateChanging: true, machineId: winMachine.id,
    now: 5000).ok)
expect(fleet.enqueueTask(
    agentId: vert.id, title: "Windowsで調べ物",
    stateChanging: false, machineId: winMachine.id,
    now: 6000).ok)
expect(fleet.enqueueTask(
    agentId: vert.id, title: "iPhoneで確認",
    stateChanging: false, machineId: phoneMachine.id,
    now: 7000).ok)
entries = AureaWorkHistory.build(
    workLog: workLog, notices: notices, fleet: fleet)
expectEqual(entries.count, 7)
let winRows = entries.filter {
    $0.device.contains("Windows")
}
expectEqual(winRows.count, 2)
expect(winRows.allSatisfy { $0.agent == "ヴェルト" })
expectEqual(AureaWorkHistory
    .filtered(entries, .awaitingApproval).count, 2)
expectEqual(AureaWorkHistory
    .filtered(entries, .running).count, 0)
expectEqual(entries.filter {
    $0.status == .queuedPreparing
}.count, 2)
expectEqual(AureaWorkHistory.counts(entries)
    .map(\.count), [7, 0, 3, 0, 2])

// Approval while offline stays queued; a verified
// connection is the only way work becomes 実行中,
// and only a real finish makes 完了 / 失敗 rows.
let approvalId = fleet.tasks.first {
    $0.status == .awaitingApproval
}!.id
expect(fleet.approveTask(taskId: approvalId,
                         now: 8000).ok)
expectEqual(fleet.tasks.first {
    $0.id == approvalId
}!.status, .queuedPreparing)
expect(fleet.markVerifiedOnline(
    machineId: winMachine.id, verified: true).ok)
expect(AureaWorkHistory.windowsNotice(fleet) == nil)
expect(fleet.enqueueTask(
    agentId: vert.id, title: "Windowsで実行する作業",
    stateChanging: false, machineId: winMachine.id,
    now: 9000).ok)
let runningId = fleet.tasks.last!.id
expectEqual(fleet.tasks.last!.status, .running)
entries = AureaWorkHistory.build(
    workLog: [], notices: [], fleet: fleet)
expectEqual(AureaWorkHistory
    .filtered(entries, .running).count, 1)
expect(fleet.finishTask(taskId: runningId,
                        failed: true, now: 9500).ok)
entries = AureaWorkHistory.build(
    workLog: [], notices: [], fleet: fleet)
expectEqual(AureaWorkHistory
    .filtered(entries, .failed).count, 1)
expectEqual(entries.first!.at, 9500)
// Finishing twice / unknown tasks are refused.
expect(!fleet.finishTask(taskId: runningId,
                         failed: false).ok)
expect(!fleet.finishTask(taskId: "nope",
                         failed: false).ok)

// Emergency stop: running work becomes 停止 (shown
// under 全部), new work is refused.
expect(fleet.enqueueTask(
    agentId: vert.id, title: "止まる作業",
    stateChanging: false, machineId: winMachine.id,
    now: 10000).ok)
fleet.setEmergencyStop(true, now: 11000)
entries = AureaWorkHistory.build(
    workLog: [], notices: [], fleet: fleet)
expectEqual(entries.filter {
    $0.status == .stopped
}.count, 1)
expect(!fleet.enqueueTask(
    agentId: vert.id, title: "新規",
    stateChanging: false).ok)
fleet.setEmergencyStop(false)

// Secrets are masked before storage and display.
var secretFleet = AureaAgentFleet.defaultFleet()
let sVert = secretFleet.agents[0]
expect(secretFleet.enqueueTask(
    agentId: sVert.id,
    title: "password=hunter2secret を使う作業",
    stateChanging: true, now: 100).ok)
expect(!secretFleet.tasks.last!.title
    .contains("hunter2secret"))
let secretEntries = AureaWorkHistory.build(
    workLog: [], notices: [], fleet: secretFleet)
expect(!secretEntries[0].title
    .contains("hunter2secret"))
expect(secretEntries[0].title.contains("[redacted]"))

// UTC only: 2026-12-27 00:00 UTC, no JST rendering;
// unknown times say so instead of inventing one.
expectEqual(AureaWorkHistory.utcText(1798329600),
            "2026-12-27 00:00 UTC")
expectEqual(AureaWorkHistory.utcText(0),
            "時刻不明（UTC）")
expect(!AureaWorkHistory.note.contains("JST"))

// Old saved fleet state (no timestamps, no
// completed/failed) still decodes; its rows show
// 時刻不明 instead of a made-up time.
let legacy = """
{"agents":[{"id":"ag1","name":"ヴェルト",\
"machineIds":["mc1"],"activeMachineId":"mc1"}],\
"machines":[{"id":"mc1","agentId":"ag1",\
"kind":"windows-pc","label":"Windows PC",\
"capabilities":["pc"],"online":false,\
"status":"preparing"}],\
"tasks":[{"id":"tk1","agentId":"ag1",\
"machineId":"mc1","title":"昔の作業",\
"stateChanging":true,\
"status":"awaiting_approval"}],\
"emergencyStop":false,"seq":3}
"""
let decoded = AureaAgentFleet.decode(
    Data(legacy.utf8))
expect(decoded != nil)
let legacyEntries = AureaWorkHistory.build(
    workLog: [], notices: [], fleet: decoded!)
expectEqual(legacyEntries.count, 1)
expectEqual(legacyEntries[0].at, 0)
expect(AureaWorkHistory.line(legacyEntries[0])
    .contains("時刻不明（UTC）"))
expect(AureaWorkHistory.line(legacyEntries[0])
    .contains("【承認待ち】"))
expect(AureaWorkHistory.line(legacyEntries[0])
    .contains("Windows PC"))

// New state round-trips with timestamps/statuses.
let roundTrip = AureaAgentFleet.decode(
    AureaAgentFleet.encode(fleet))
expectEqual(roundTrip, fleet)

finish("AureaWorkLogHistoryTests")
