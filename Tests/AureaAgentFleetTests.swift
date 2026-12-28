// Tests for AureaAgentFleet (2026-12-27): same
// shape as the Web core — per-agent machines,
// switching, capability routing, approval wait,
// emergency stop, secret-field refusal, other
// agents' machines unusable, registration never
// online. Nothing connects or executes.
import Foundation

// Initial cards match the Web composition.
var fleet = AureaAgentFleet.defaultFleet()
expectEqual(fleet.agents.map(\.name),
            ["ヴェルト", "ボルト", "ナイト教授"])
expectEqual(fleet.machines.count, 7)
expectEqual(fleet.onlineCount, 0)
expect(fleet.machines.allSatisfy {
    !$0.online && $0.status == .preparing
})
expect(fleet.machines.allSatisfy {
    $0.status.label == "準備中・未接続"
})
let vert = fleet.agents[0]
let bolt = fleet.agents[1]
let night = fleet.agents[2]
expectEqual(fleet.machines(of: vert).map(\.label),
            ["Windows PC", "Chrome", "iPhone"])
expectEqual(fleet.machines(of: vert).map(\.kind),
            [.windowsPc, .browser, .iphone])
expectEqual(fleet.machines(of: bolt).map(\.label),
            ["クラウドPC", "ブラウザ"])
expectEqual(fleet.machines(of: night).map(\.label),
            ["Linux PC", "ブラウザ"])
expectEqual(vert.activeMachineId,
            fleet.machines(of: vert)[0].id)
expect(AureaAgentFleet.note.contains("未接続"))
expect(AureaAgentFleet.note.contains("オンライン"))
expectEqual(AureaAgentFleet.labels.count, 16)
for (_, row) in AureaAgentFleet.labels {
    expectEqual(row.count, 6)
    expect(row.allSatisfy { !$0.isEmpty })
}
expectEqual(AureaAgentFleet.Kind.allCases.count, 6)

// Add machine: stays preparing, never online.
expect(fleet.addMachine(
    agentId: bolt.id, kind: .android,
    label: "Android").ok)
expectEqual(fleet.machines(of: bolt).count, 3)
expectEqual(fleet.onlineCount, 0)
expectEqual(fleet.addMachine(
    agentId: bolt.id, kind: .browser, label: "  ").reason,
    "label_required")
expectEqual(fleet.addMachine(
    agentId: "nope", kind: .browser,
    label: "x").reason, "agent_not_found")

// Secret-shaped fields are refused.
expectEqual(fleet.addMachine(
    agentId: bolt.id, kind: .browser, label: "x",
    extraFieldNames: ["api_key"]).reason,
    "secret_field_rejected")
expectEqual(fleet.enqueueTask(
    agentId: bolt.id, title: "調べる",
    stateChanging: false,
    extraFieldNames: ["password"]).reason,
    "secret_field_rejected")
expect(AureaAgentFleet.secretField(
    in: ["label", "kind"]) == nil)
expect(AureaAgentFleet.secretField(
    in: ["auth_token"]) != nil)

// Switching: own machine only.
let vertIphone = fleet.machines(of: vert)[2]
expect(fleet.switchActive(
    agentId: vert.id, machineId: vertIphone.id).ok)
expectEqual(fleet.agent(vert.id)?.activeMachineId,
            vertIphone.id)
expectEqual(fleet.switchActive(
    agentId: bolt.id, machineId: vertIphone.id).reason,
    "not_owned_by_agent")

// Delegate: offline queues as preparing, never runs.
expect(fleet.enqueueTask(
    agentId: vert.id, title: "ニュースを調べる",
    stateChanging: false).ok)
expectEqual(fleet.tasks.last?.status, .queuedPreparing)
expectEqual(fleet.tasks.last?.machineId, vertIphone.id)

// Capability routing picks an owned machine that
// has the capability (active iPhone has no browser).
expect(fleet.enqueueTask(
    agentId: vert.id, title: "ブラウザで確認",
    stateChanging: false, capability: "browser").ok)
expectEqual(fleet.machine(fleet.tasks.last?.machineId)?
    .capabilities.contains("browser"), true)
expectEqual(fleet.tasks.last?.agentId, vert.id)

// Other agents' machines cannot be targeted.
expectEqual(fleet.enqueueTask(
    agentId: bolt.id, title: "他人の端末",
    stateChanging: false,
    machineId: vertIphone.id).reason,
    "not_owned_by_agent")
expectEqual(fleet.enqueueTask(
    agentId: bolt.id, title: "  ",
    stateChanging: false).reason, "title_required")

// State-changing work waits for approval; approval
// while offline only queues as preparing.
expect(fleet.enqueueTask(
    agentId: night.id, title: "メールを送信",
    stateChanging: true).ok)
let approvalTask = fleet.tasks.last!
expectEqual(approvalTask.status, .awaitingApproval)
expect(fleet.approveTask(taskId: approvalTask.id).ok)
expectEqual(fleet.tasks.last?.status, .queuedPreparing)
expectEqual(fleet.approveTask(
    taskId: approvalTask.id).reason,
    "not_awaiting_approval")

// Online only via real verification.
let nightLinux = fleet.machines(of: night)[0]
expectEqual(fleet.markVerifiedOnline(
    machineId: nightLinux.id, verified: false).reason,
    "verification_required")
expectEqual(fleet.onlineCount, 0)

// Emergency stop blocks new work and approval, and
// stops running work (running simulated via a
// verified machine in this test only).
var live = AureaAgentFleet.defaultFleet()
let liveNight = live.agents[2]
let liveLinux = live.machines(of: liveNight)[0]
expect(live.markVerifiedOnline(
    machineId: liveLinux.id, verified: true).ok)
expectEqual(live.onlineCount, 1)
expect(live.enqueueTask(
    agentId: liveNight.id, title: "実行中の作業",
    stateChanging: false).ok)
expectEqual(live.tasks.last?.status, .running)
live.setEmergencyStop(true)
expectEqual(live.tasks.last?.status, .stopped)
expectEqual(live.enqueueTask(
    agentId: liveNight.id, title: "新規",
    stateChanging: false).reason, "emergency_stop")
expectEqual(live.approveTask(taskId: "tk999").reason,
    "emergency_stop")
live.setEmergencyStop(false)
expect(live.enqueueTask(
    agentId: liveNight.id, title: "再開後の作業",
    stateChanging: false).ok)

// Persistence round-trips on-device state.
let data = AureaAgentFleet.encode(fleet)
expect(data != nil)
expectEqual(AureaAgentFleet.decode(data), fleet)
expect(AureaAgentFleet.decode(nil) == nil)
expect(AureaAgentFleet.decode(Data([0x00])) == nil)
let suite = "aurea-agent-fleet-tests"
let defaults = UserDefaults(suiteName: suite)!
defaults.removePersistentDomain(forName: suite)
expectEqual(AureaAgentFleet.load(defaults: defaults)
    .agents.count, 3)
AureaAgentFleet.save(fleet, defaults: defaults)
expectEqual(AureaAgentFleet.load(defaults: defaults),
            fleet)
defaults.removePersistentDomain(forName: suite)

// Screen peek: never a fake frame; honest
// preparing + per-kind last step + safety lines.
var peekFleet = AureaAgentFleet.defaultFleet()
let peekVert = peekFleet.agents[0]
let peekWin = peekFleet.machines(of: peekVert)[0]
let peekIphone = peekFleet.machines(of: peekVert)[2]
let peekOffline = peekFleet.peekScreen(
    machineId: peekWin.id)
expect(peekOffline.ok)
expectEqual(peekOffline.state, "preparing_not_connected")
expect(!peekOffline.canView)
expect(!peekOffline.online)
expect(peekOffline.guide.contains("読み込み直し"))
expect(peekOffline.guide.contains("本人操作"))
expect(AureaAgentFleet.peekNoFrame
    .contains("実画面は表示されていません"))
expect(AureaAgentFleet.peekNoFrame.contains("サンプル"))
expect(AureaAgentFleet.peekSafety.contains {
    $0.contains("秘密情報") && $0.contains("遮断")
})
expect(AureaAgentFleet.peekSafety.contains {
    $0.contains("承認待ち")
        && $0.contains("操作はできません")
})
expect(AureaAgentFleet.peekSafety.contains {
    $0.contains("緊急停止") && $0.contains("遮断")
})
expect(AureaAgentFleet.Kind.allCases.allSatisfy {
    $0.connectionGuide.contains("最後の1点")
})
expect(peekFleet.peekScreen(machineId: peekIphone.id)
    .guide.contains("画面共有を開始"))
expectEqual(peekFleet.peekScreen(
    machineId: "mc999").reason, "machine_not_found")
expect(peekFleet.enqueueTask(
    agentId: peekVert.id, title: "送信する",
    stateChanging: true).ok)
let peekTask = peekFleet.tasks.last!
expectEqual(peekFleet.peekScreen(
    machineId: peekTask.machineId,
    taskId: peekTask.id).taskTitle, "送信する")
expectEqual(peekFleet.peekScreen(
    machineId: peekIphone.id,
    taskId: peekTask.id).reason,
    "task_not_on_machine")
expectEqual(peekFleet.peekScreen(
    machineId: peekWin.id, taskId: "tk999").reason,
    "task_not_found")
// Verified online still shows no invented frame, and
// approval-waiting work stays behind the gate.
expect(peekFleet.markVerifiedOnline(
    machineId: peekTask.machineId, verified: true).ok)
let peekGated = peekFleet.peekScreen(
    machineId: peekTask.machineId, taskId: peekTask.id)
expectEqual(peekGated.state, "awaiting_approval")
expect(!peekGated.canView)
expect(peekFleet.approveTask(taskId: peekTask.id).ok)
let peekNoFrame = peekFleet.peekScreen(
    machineId: peekTask.machineId, taskId: peekTask.id)
expectEqual(peekNoFrame.state, "frame_source_preparing")
expect(!peekNoFrame.canView)
// Emergency stop (fleet or app-wide) blocks peek.
peekFleet.setEmergencyStop(true)
expectEqual(peekFleet.peekScreen(
    machineId: peekTask.machineId,
    taskId: peekTask.id).state,
    "blocked_emergency_stop")
peekFleet.setEmergencyStop(false)
expectEqual(peekFleet.peekScreen(
    machineId: peekTask.machineId,
    taskId: peekTask.id,
    appEmergencyStopped: true).state,
    "blocked_emergency_stop")

finish("AureaAgentFleetTests")
