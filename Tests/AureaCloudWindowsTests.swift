// Tests for AureaCloudWindows (2026-12-26): named
// machines, existing plan prices, Mac cloud-rental
// ban, power / operate / file gates, 16 languages.
// Nothing starts, sends or executes.
import Foundation

expectEqual(AureaCloudWindows.machines.count, 4)
expectEqual(
    Set(AureaCloudWindows.machines.map(\.id)),
    ["own_pc", "cloud_windows", "cloud_linux", "own_mac"])
expectEqual(
    AureaCloudWindows.machines.map(\.name),
    ["自分のPC", "クラウドWindows", "クラウドLinux", "自分のMac"])
expect(AureaCloudWindows.machines.allSatisfy {
    $0.status == .preparing
})
expect(AureaCloudWindows.note.contains("0台"))
expect(AureaCloudWindows.note.contains("実接続はありません"))
expect(AureaCloudWindows.sampleLabel.contains("サンプル"))
expect(AureaCloudWindows.screenSampleLabel.contains("サンプル"))
expectEqual(
    AureaCloudWindows.MachineStatus.allCases.map(\.label),
    ["準備中", "起動中", "停止中"])
expectEqual(
    AureaCloudWindows.machine(forId: "own_mac").name,
    "自分のMac")
expectEqual(
    AureaCloudWindows.machine(forId: nil).id,
    "cloud_windows")
expectEqual(
    AureaCloudWindows.machine(forId: "unknown").id,
    "cloud_windows")

// Existing dedicated-PC server plans, unchanged.
expectEqual(AureaCloudWindows.plans.count, 3)
let linuxMinimum = AureaCloudWindows.plans[0]
expectEqual(linuxMinimum.name, "Linux最小")
expectEqual(linuxMinimum.setupUSD, 49)
expectEqual(linuxMinimum.monthlyUSD, 29)
expectEqual(linuxMinimum.monthlyCredits, 10)
let linuxStandard = AureaCloudWindows.plans[1]
expectEqual(linuxStandard.name, "Linux標準")
expectEqual(linuxStandard.setupUSD, 49)
expectEqual(linuxStandard.monthlyUSD, 49)
expectEqual(linuxStandard.monthlyCredits, 34)
let windowsStandard = AureaCloudWindows.plans[2]
expectEqual(windowsStandard.name, "Windows標準")
expectEqual(windowsStandard.setupUSD, 99)
expectEqual(windowsStandard.monthlyUSD, 99)
expectEqual(windowsStandard.monthlyCredits, 100)
expectEqual(windowsStandard.priceLine,
            "初期$99／月$99／毎月100クレジット")
expectEqual(
    AureaCloudWindows.plans(forMachine:
        AureaCloudWindows.machine(forId: "cloud_windows"))
        .map(\.id),
    ["windows_standard"])
expectEqual(
    AureaCloudWindows.plans(forMachine:
        AureaCloudWindows.machine(forId: "cloud_linux"))
        .map(\.id),
    ["linux_minimum", "linux_standard"])
expect(AureaCloudWindows.plans(forMachine:
    AureaCloudWindows.machine(forId: "own_pc")).isEmpty)
expect(AureaCloudWindows.plans(forMachine:
    AureaCloudWindows.machine(forId: "own_mac")).isEmpty)

// Mac: own-Mac remote only, cloud rental not allowed.
let ownMac = AureaCloudWindows.machine(forId: "own_mac")
expect(!ownMac.cloudRentalAllowed)
expect(ownMac.detail.contains("規約上不可"))
expect(AureaCloudWindows.macNote.contains("自分のMac"))
expect(AureaCloudWindows.macNote.contains("規約上不可"))
expect(AureaCloudWindows.machine(
    forId: "cloud_windows").cloudRentalAllowed)
expect(AureaCloudWindows.machine(
    forId: "cloud_linux").cloudRentalAllowed)

// Gates: emergency stop blocks everything, no
// approval means no operation, and even an
// approved action only reports 準備中.
for action in [AureaCloudWindows.Action.power,
               .operate, .fileSend, .fileReceive] {
    expectEqual(AureaCloudWindows.gate(
        action: action, approved: true,
        emergencyStopped: true), .blockedEmergencyStop)
    expectEqual(AureaCloudWindows.gate(
        action: action, approved: false,
        emergencyStopped: false), .blockedNoApproval)
    expectEqual(AureaCloudWindows.gate(
        action: action, approved: true,
        emergencyStopped: false), .readyPreparing)
}
expectEqual(AureaCloudWindows.gate(
    action: .operate, hasInput: false, approved: true,
    emergencyStopped: false), .blockedEmptyInput)
expect(AureaCloudWindows.gateNotice(
    .readyPreparing, action: .power)
    .contains("実サーバー未契約のため起動・停止はしません（準備中）"))
expect(AureaCloudWindows.gateNotice(
    .blockedEmergencyStop, action: .fileSend)
    .contains("緊急停止中"))
expect(AureaCloudWindows.gateNotice(
    .blockedNoApproval, action: .operate)
    .contains("承認なしでは操作できません"))
expect(AureaCloudWindows.emergencyLine(
    emergencyStopped: true).contains("全て止まっています"))
expect(AureaCloudWindows.usageLine.contains("準備中"))
expect(AureaCloudWindows.usageLine
    .rangeOfCharacter(from: .decimalDigits) == nil)
expect(AureaCloudWindows.approvalTitle.contains("サンプル"))
expect(AureaCloudWindows.approvalSample.contains("サンプル"))

expectEqual(AureaCloudWindows.labels.count, 16)
expect(AureaCloudWindows.labels.values.allSatisfy {
    $0.count == 6
})
expectEqual(
    Set(AureaCloudWindows.labels.keys),
    ["en", "ja", "zh-cn", "zh-tw", "ko", "es", "fr",
     "de", "pt", "ru", "ar", "hi", "id", "vi", "th",
     "tr"])

// どこでも同じ環境: 3 surfaces, 4 sync domains,
// handoff steps and gates. Nothing syncs or hands
// over; approval never carries over as permission.
expectEqual(AureaCloudWindows.surfaces.map(\.id),
            ["phone", "windows", "cloud"])
expectEqual(AureaCloudWindows.syncDomains.map(\.id),
            ["settings", "conversation", "files",
             "approval"])
expectEqual(AureaCloudWindows.syncDomains.map(\.name),
            ["設定", "会話", "ファイル", "承認状態"])
expectEqual(AureaCloudWindows.handoffSteps.count, 4)
expect(AureaCloudWindows.sameEnvNote.contains("準備中"))
expect(AureaCloudWindows.sameEnvNote.contains(
    "同期済みの実データはまだありません"))
expect(AureaCloudWindows.sameEnvSample.contains("サンプル"))
expect(AureaCloudWindows.sameEnvSecretNote.contains(
    "平文で同期しません"))
expect(AureaCloudWindows.handoffReapproveNote.contains(
    "実行許可にはなりません"))
expect(AureaCloudWindows.syncDomains
    .first { $0.id == "approval" }!.conflictRule
    .contains("改めて1回ごとの承認"))
expectEqual(AureaCloudWindows.syncGate(
    approved: true, emergencyStopped: true),
    .blockedEmergencyStop)
expectEqual(AureaCloudWindows.syncGate(
    approved: false, emergencyStopped: false),
    .blockedNoApproval)
expectEqual(AureaCloudWindows.syncGate(
    approved: true, emergencyStopped: false),
    .readyPreparing)
expect(AureaCloudWindows.syncNotice(.readyPreparing)
    .contains("同期はしません"))
expectEqual(AureaCloudWindows.handoffGate(
    fromMachineId: "cloud_windows",
    toMachineId: "cloud_windows",
    approved: true, emergencyStopped: false),
    .blockedSameMachine)
expectEqual(AureaCloudWindows.handoffGate(
    fromMachineId: "own_pc",
    toMachineId: "cloud_windows",
    approved: true, emergencyStopped: true),
    .blockedEmergencyStop)
expectEqual(AureaCloudWindows.handoffGate(
    fromMachineId: "own_pc",
    toMachineId: "cloud_windows",
    approved: false, emergencyStopped: false),
    .blockedNoApproval)
expectEqual(AureaCloudWindows.handoffGate(
    fromMachineId: "own_pc",
    toMachineId: "cloud_windows",
    approved: true, emergencyStopped: false),
    .readyPreparing)
let handoffNotice = AureaCloudWindows.handoffNotice(
    .readyPreparing,
    from: AureaCloudWindows.machine(forId: "own_pc"),
    to: AureaCloudWindows.machine(forId: "cloud_windows"))
expect(handoffNotice.contains("引き継ぎはしません（準備中）"))
expect(handoffNotice.contains("自分のPC"))
expect(handoffNotice.contains("クラウドWindows"))
expectEqual(AureaCloudWindows.sameEnvLabels.count, 16)
expectEqual(Set(AureaCloudWindows.sameEnvLabels.keys),
            Set(AureaCloudWindows.labels.keys))
expect(AureaCloudWindows.sameEnvLabels.values.allSatisfy {
    $0.count == 6 && $0.allSatisfy { !$0.isEmpty }
})

let cloudWindowsHubIds =
    Set(AureaPreparingHub.items.map(\.id))
expect(cloudWindowsHubIds.contains("cloud_windows"))
