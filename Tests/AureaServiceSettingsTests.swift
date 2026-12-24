// Tests for AureaServiceSettings (build 102:
// AI service settings inside the smartphone AI).
import Foundation

expectEqual(AureaServiceSettings.title,
            "AIサービス設定")
expect(AureaServiceSettings.lead
    .contains("このスマホAIの中で"))
expectEqual(AureaServiceSettings.connectorsLine,
            "利用可能25件・キーで接続27件・準備中50件")
expectEqual(AureaConnectCatalog.items.count, 102)
expectEqual(AureaConnectCatalog.availableCount, 25)
expectEqual(AureaConnectCatalog.keyCount, 27)
expectEqual(AureaConnectCatalog.preparingCount, 50)

// Vault: preparing, default OFF, sync never on.
let vaultDefault = AureaServiceSettings
    .vaultSettings(autoSave: false, autoFill: false,
                   emergencyStopped: false)
expect(!vaultDefault.autoSave)
expect(!vaultDefault.autoFill)
expect(!vaultDefault.syncEnabled)
let vaultOn = AureaServiceSettings
    .vaultSettings(autoSave: true, autoFill: true,
                   emergencyStopped: true)
expect(vaultOn.autoSave && vaultOn.autoFill)
expect(!vaultOn.syncEnabled)
expect(vaultOn.emergencyStopped)
expectEqual(AureaServiceSettings.vaultStatusLine(
    autoSave: false, autoFill: false),
    "準備中・すべてOFF")
expect(AureaServiceSettings.vaultStatusLine(
    autoSave: true, autoFill: false)
    .contains("同期は準備中"))
expect(AureaServiceSettings.vaultPreparingNotice
    .contains("既定はすべてOFF"))

// LINE remote: receiver status only, preparing
// shown as-is, execution never claimed live.
expectEqual(AureaServiceSettings.lineStatusURL,
            "https://aureaswap.com/api/line/status")
let preparingBody = Data(
    "{\"ok\":false,\"status\":\"preparing\","
        .appending("\"configured\":false}")
        .utf8)
expectEqual(AureaServiceSettings.lineState(
    httpStatus: 503, body: preparingBody),
    .preparing)
expectEqual(AureaServiceSettings.lineState(
    httpStatus: 503, body: nil), .preparing)
let readyBody = Data(
    "{\"ok\":true,\"status\":\"preparing\","
        .appending("\"configured\":true}")
        .utf8)
expectEqual(AureaServiceSettings.lineState(
    httpStatus: 200, body: readyBody), .ready)
expect(AureaServiceSettings.LineState.ready.label
    .contains("実行は準備中"))
expectEqual(AureaServiceSettings.lineState(
    httpStatus: 500, body: nil), .unreachable)
expect(AureaServiceSettings.linePreparingNotice
    .contains("承認が必須"))
