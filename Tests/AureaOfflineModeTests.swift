// Tests for AureaOfflineMode (2026-12-27, preparing):
// confidential mode never falls back to the cloud,
// offline network work is held for approval (never
// auto-run), a missing model is stated honestly, and
// a model package is accepted only after hash / size
// / RAM / telemetry validation plus approval.
import Foundation

typealias OM = AureaOfflineMode

// Classification: on-device vs network vs approval.
expectEqual(OM.classify("この文章を要約して"),
            .onDevice)
expectEqual(OM.classify("コードを書いて"),
            .onDevice)
expectEqual(OM.classify("今日のニュースを調べて"),
            .needsNetwork)
expectEqual(OM.classify("ファイルをダウンロードして"),
            .needsNetwork)
expectEqual(OM.classify("このメールを送信して"),
            .needsApproval)
expectEqual(OM.classify("これを購入して"),
            .needsApproval)
expectEqual(OM.classify("こんにちは"), .onDevice)

// Online + not confidential: existing cloud path.
var d = OM.decide(text: "こんにちは",
                  connectivity: .online,
                  confidential: false,
                  modelReady: false,
                  emergencyStopped: false,
                  isOperation: false)
expectEqual(d.route, .cloud)
expect(d.mayUseNetwork)

// Confidential online, no model: never cloud.
d = OM.decide(text: "秘密の相談です",
              connectivity: .online,
              confidential: true,
              modelReady: false,
              emergencyStopped: false,
              isOperation: false)
expectEqual(d.route, .modelMissing)
expect(!d.mayUseNetwork)

// Confidential with a ready model: on-device only.
d = OM.decide(text: "要約して",
              connectivity: .online,
              confidential: true,
              modelReady: true,
              emergencyStopped: false,
              isOperation: false)
expectEqual(d.route, .onDeviceOnly)
expect(!d.mayUseNetwork)

// Offline network / approval work: held, not run.
for text in ["ニュースを調べて", "送信して",
             "購入して", "ダウンロードして"] {
    d = OM.decide(text: text,
                  connectivity: .offline,
                  confidential: false,
                  modelReady: true,
                  emergencyStopped: false,
                  isOperation: false)
    expectEqual(d.route, .holdForApproval, text)
    expect(!d.mayUseNetwork)
}

// Offline conversation without a model: honest.
d = OM.decide(text: "こんにちは",
              connectivity: .offline,
              confidential: false,
              modelReady: false,
              emergencyStopped: false,
              isOperation: false)
expectEqual(d.route, .modelMissing)

// Emergency stop blocks operations, not conversation
// routing (conversation still gets a local route).
d = OM.decide(text: "送信して",
              connectivity: .offline,
              confidential: false,
              modelReady: false,
              emergencyStopped: true,
              isOperation: true)
expectEqual(d.route, .emergencyBlocked)
d = OM.decide(text: "こんにちは",
              connectivity: .offline,
              confidential: false,
              modelReady: false,
              emergencyStopped: true,
              isOperation: false)
expect(d.route != .emergencyBlocked)

// Banner: explicit state, preparing, pending count.
var banner = OM.bannerText(connectivity: .offline,
                           confidential: false,
                           modelReady: false,
                           pendingCount: 2)
expect(banner?.contains("オフライン中") == true)
expect(banner?.contains("外部送信なし") == true)
expect(banner?.contains("モデル未導入・準備中")
       == true)
expect(banner?.contains("保留2件") == true)
banner = OM.bannerText(connectivity: .online,
                       confidential: true,
                       modelReady: false,
                       pendingCount: 0)
expect(banner?.contains("機密モード") == true)
banner = OM.bannerText(connectivity: .online,
                       confidential: false,
                       modelReady: false,
                       pendingCount: 3)
expect(banner?.contains("承認して再送") == true)
expect(banner?.contains("自動では送りません") == true)
expect(OM.bannerText(connectivity: .online,
                     confidential: false,
                     modelReady: false,
                     pendingCount: 0) == nil)

// Held replies say what can / cannot be done and
// never claim an answer was produced.
let held = OM.heldReply(
    text: "ニュースを調べて",
    decision: OM.Decision(route: .holdForApproval,
                          kind: .needsNetwork),
    connectivity: .offline, confidential: false)
expect(held.contains("保留"))
expect(held.contains("外部へは送信していません"))
expect(held.contains("自動では実行しません"))
let missing = OM.heldReply(
    text: "相談です",
    decision: OM.Decision(route: .modelMissing,
                          kind: .onDevice),
    connectivity: .online, confidential: true)
expect(missing.contains("AUREA AIモデル"))
expect(missing.contains("未導入"))
expect(missing.contains("準備中"))

// Package validation.
let sha = String(repeating: "a", count: 64)
func manifest(
    size: Int64 = 1_000_000_000,
    minRam: Int64 = 4_000_000_000,
    hash: String? = nil,
    source: String = "https://example.invalid/m",
    telemetry: Bool = true,
    remote: Bool = false,
    file: String = "model.pkg",
    format: String = OM.acceptedFormat
) -> OM.ModelManifest {
    OM.ModelManifest(
        packageId: "pkg-1", version: "1",
        fileName: file, format: format,
        sizeBytes: size, minRamBytes: minRam,
        sha256: hash ?? sha, sourceURL: source,
        telemetryVerified: telemetry,
        remoteCode: remote)
}
let ram: Int64 = 8_000_000_000
let free: Int64 = 20_000_000_000
func verdict(_ m: OM.ModelManifest,
             actual: String? = nil,
             confidential: Bool = true)
    -> OM.PackageVerdict {
    OM.validatePackage(
        m, actualSha256: actual ?? sha,
        deviceRamBytes: ram,
        freeStorageBytes: free,
        forConfidentialUse: confidential)
}
expectEqual(verdict(manifest()), .accepted)
expectEqual(verdict(manifest(), actual:
    String(repeating: "b", count: 64)),
    .rejected("hash_mismatch"))
expectEqual(verdict(manifest(size: 5_000_000_000)),
            .rejected("size_out_of_range"))
expectEqual(verdict(manifest(
    minRam: 16_000_000_000)),
    .rejected("ram_insufficient"))
expectEqual(verdict(manifest(telemetry: false)),
            .rejected("telemetry_unverified"))
expectEqual(verdict(manifest(telemetry: false),
                    confidential: false),
            .accepted)
expectEqual(verdict(manifest(remote: true)),
            .rejected("remote_code_rejected"))
expectEqual(verdict(manifest(file: "run.sh")),
            .rejected("file_name_rejected"))
expectEqual(verdict(manifest(file: "../model.pkg")),
            .rejected("file_name_rejected"))
expectEqual(verdict(manifest(
    source: "http://example.invalid/m")),
    .rejected("source_not_https"))
expectEqual(verdict(manifest(format: "unknown")),
            .rejected("format_not_accepted"))
expectEqual(verdict(manifest(hash: "xyz")),
            .rejected("hash_format_invalid"))

// Download / install / resend gates.
expect(OM.mayDownload(connectivity: .online,
                      confidential: true,
                      approved: true,
                      emergencyStopped: false))
expect(!OM.mayDownload(connectivity: .offline,
                       confidential: false,
                       approved: true,
                       emergencyStopped: false))
expect(!OM.mayDownload(connectivity: .online,
                       confidential: false,
                       approved: false,
                       emergencyStopped: false))
expect(OM.mayInstall(verdict: .accepted,
                     approved: true,
                     hashVerified: true,
                     emergencyStopped: false))
expect(!OM.mayInstall(verdict: .accepted,
                      approved: true,
                      hashVerified: false,
                      emergencyStopped: false))
expect(!OM.mayInstall(
    verdict: .rejected("hash_mismatch"),
    approved: true, hashVerified: true,
    emergencyStopped: false))
expect(OM.mayResendHeld(connectivity: .online,
                        confidential: false,
                        approved: true,
                        emergencyStopped: false))
expect(!OM.mayResendHeld(connectivity: .online,
                         confidential: true,
                         approved: true,
                         emergencyStopped: false))
expect(!OM.mayResendHeld(connectivity: .offline,
                         confidential: false,
                         approved: true,
                         emergencyStopped: false))
expect(!OM.mayResendHeld(connectivity: .online,
                         confidential: false,
                         approved: false,
                         emergencyStopped: false))

finish("AureaOfflineModeTests")
