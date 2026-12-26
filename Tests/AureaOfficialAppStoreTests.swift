// Tests for AureaOfficialAppStore (2026-12-26):
// official-only catalog, approved 0件 + sample,
// update comparison, emergency-stop gate, 16 labels.
import Foundation

expectEqual(AureaOfficialAppStore.labels.count, 16)
expect(AureaOfficialAppStore.labels.values.allSatisfy {
    $0.count == 8
})
expectEqual(
    AureaOfficialAppStore.labels["ja"]?.first,
    "公式アプリと更新")
expectEqual(
    AureaMenuLabels.label("appStore"),
    "公式アプリと更新（準備中）")

let official = AureaOfficialAppStore.officialApps(
    versionName: "0.1", build: 107)
expectEqual(official.count, 1)
expect(official[0].installed)
expect(!official[0].sample)
expect(official[0].detail.contains("107"))
expectEqual(AureaOfficialAppStore.approvedApps.count, 0)
expect(AureaOfficialAppStore.sampleEntry.sample)
expect(!AureaOfficialAppStore.sampleEntry.installed)
expect(AureaOfficialAppStore.approvedZeroLine
    .contains("0件"))

expect(AureaOfficialAppStore.updateState(
    currentBuild: 106, latestKnownBuild: 107)
    == .updateAvailable)
expect(AureaOfficialAppStore.updateState(
    currentBuild: 107, latestKnownBuild: 107)
    == .upToDate)
expect(AureaOfficialAppStore.updateState(
    currentBuild: 108, latestKnownBuild: 107)
    == .newerThanKnown)
expect(AureaOfficialAppStore.updateState(
    currentBuild: nil, latestKnownBuild: 107)
    == .unknown)
let checkLines = AureaOfficialAppStore.updateCheckLines(
    currentBuild: 106, latestKnownBuild: 107,
    latestKnownVersion: "0.1")
expect(checkLines[0].contains("新しいビルド"))
expect(checkLines[1].contains("準備中"))

expect(!AureaOfficialAppStore.canOperate(
    emergencyStopped: true))
expect(AureaOfficialAppStore.canOperate(
    emergencyStopped: false))
expect(AureaOfficialAppStore.emergencyLine
    .contains("緊急停止中"))
expect(AureaOfficialAppStore.versionLine(
    versionName: "0.1", build: 107)
    .contains("ビルド 107"))
expect(AureaOfficialAppStore.versionLine(
    versionName: nil, build: nil)
    .contains("読み取れません"))
expect(AureaOfficialAppStore.reviewChecklist
    .contains { $0.contains("署名") })
expect(AureaOfficialAppStore.reviewChecklist
    .contains { $0.contains("準備中") })
expectEqual(
    AureaOfficialAppStore.latestKnownAndroidBuild, 150)
expectEqual(AureaOfficialAppStore.latestKnownIosBuild, 107)
