// Tests for AureaServiceSettings (build 103:
// AI service settings inside the smartphone AI).
import Foundation

expectEqual(AureaServiceSettings.title,
            "コネクター")
expect(AureaServiceSettings.lead
    .contains("このスマホAIの中で"))
expectEqual(AureaServiceSettings.connectorsLine,
            "528件・利用可能37件・キーで接続27件・準備中464件・ロゴ189件")
expectEqual(AureaConnectCatalog.items.count, 528)
expectEqual(AureaConnectCatalog.availableCount, 37)
expectEqual(AureaConnectCatalog.keyCount, 27)
expectEqual(AureaConnectCatalog.preparingCount, 464)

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
    "端末内保管は利用可能・自動系はすべてOFF")
expect(AureaServiceSettings.vaultStatusLine(
    autoSave: true, autoFill: false)
    .contains("同期は準備中"))
expect(AureaServiceSettings.vaultPreparingNotice
    .contains("既定はすべてOFF"))
expect(AureaServiceSettings.vaultPreparingNotice
    .contains("端末内の保管はこの画面で使えます"))
expect(AureaServiceSettings.vaultCountLine(3)
    .contains("3件"))
expect(AureaServiceSettings.vaultEntryError(
    site: "example.com", username: "me",
    secret: "x", currentCount: 0,
    emergencyStopped: false) == nil)
expect(AureaServiceSettings.vaultEntryError(
    site: "", username: "", secret: "x",
    currentCount: 0, emergencyStopped: false) != nil)
expect(AureaServiceSettings.vaultEntryError(
    site: "example.com", username: "", secret: "",
    currentCount: 0, emergencyStopped: false) != nil)
expect(AureaServiceSettings.vaultEntryError(
    site: "example.com", username: "", secret: "x",
    currentCount: 0, emergencyStopped: true) != nil)
expect(AureaServiceSettings.vaultEntryError(
    site: "example.com", username: "", secret: "x",
    currentCount: AureaServiceSettings.vaultMaxEntries,
    emergencyStopped: false) != nil)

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
