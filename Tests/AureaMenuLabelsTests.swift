// Tests for AureaMenuLabels: clear menu names,
// 16 languages, ja fallback.
import Foundation

expectEqual(AureaMenuLabels.languages.count, 16)
expectEqual(AureaMenuLabels.table.count, 67)
for (_, row) in AureaMenuLabels.table {
    expectEqual(row.count, 16)
    expect(row.allSatisfy { !$0.isEmpty })
}
UserDefaults.standard.set(
    "ja", forKey: AureaAgentNext.languageDefaultsKey)
expectEqual(AureaMenuLabels.label("place"), "位置情報")
expectEqual(AureaMenuLabels.label("features"), "機能一覧")
expectEqual(
    AureaMenuLabels.label("screenShare"), "画面共有を始める")
expectEqual(AureaMenuLabels.label("inviteCode"), "招待コード")
UserDefaults.standard.set(
    "en", forKey: AureaAgentNext.languageDefaultsKey)
expectEqual(AureaMenuLabels.label("place"), "Location")
UserDefaults.standard.set(
    "xx", forKey: AureaAgentNext.languageDefaultsKey)
expectEqual(AureaMenuLabels.label("place"), "位置情報")

// Menu catalog (2026-12-26 reorg): 49 items in
// 6 categories, search, frequent, preparing pill.
expectEqual(AureaMenuLabels.items.count, 49)
expectEqual(
    Set(AureaMenuLabels.items.map(\.id)).count, 49)
expectEqual(AureaMenuLabels.categories.count, 6)
for category in AureaMenuLabels.categories {
    expect(AureaMenuLabels.items.contains {
        $0.category == category
    })
}
expectEqual(AureaMenuLabels.items.filter {
    $0.category == "earn" }.count, 9)
expectEqual(AureaMenuLabels.items.filter {
    $0.category == "agent" }.count, 14)
expectEqual(AureaMenuLabels.items.filter {
    $0.category == "community" }.count, 9)
expectEqual(AureaMenuLabels.items.filter {
    $0.category == "useful" }.count, 8)
expectEqual(AureaMenuLabels.items.filter {
    $0.category == "settings" }.count, 5)
expectEqual(AureaMenuLabels.items.filter {
    $0.category == "safety" }.count, 4)
for item in AureaMenuLabels.items {
    expect(AureaMenuLabels.table[item.id] != nil)
    expect(!item.icon.isEmpty)
}
UserDefaults.standard.set(
    "ja", forKey: AureaAgentNext.languageDefaultsKey)
expectEqual(
    AureaMenuLabels.label("catFrequent"), "よく使う")
expectEqual(AureaMenuLabels.label("preparing"), "準備中")
expectEqual(
    AureaMenuLabels.displayLabel(
        AureaMenuLabels.item("credits")!),
    "クレジット・有料プラン")
expectEqual(AureaMenuLabels.filtered(
    query: "クレジット") {
    AureaMenuLabels.displayLabel($0)
}.map(\.id), ["credits"])
expectEqual(AureaMenuLabels.filtered(
    query: "  ") {
    AureaMenuLabels.displayLabel($0)
}.count, 49)
expect(AureaMenuLabels.filtered(
    query: "存在しない名前") {
    AureaMenuLabels.displayLabel($0)
}.isEmpty)
// Frequent: defaults first, then tap counts win.
expectEqual(
    AureaMenuLabels.frequentIds(counts: [:]),
    ["today", "credits", "notices", "approvals"])
expectEqual(
    AureaMenuLabels.frequentIds(counts: [
        "friends": 5, "today": 2, "help": 5]),
    ["friends", "help", "today", "credits"])
let menuDefaults = UserDefaults(
    suiteName: "aurea-menu-test")!
menuDefaults.removeObject(
    forKey: AureaMenuLabels.frequentStorageKey)
AureaMenuLabels.recordUse(
    "friends", defaults: menuDefaults)
let menuCounts = AureaMenuLabels.recordUse(
    "friends", defaults: menuDefaults)
expectEqual(menuCounts["friends"], 2)
expectEqual(
    AureaMenuLabels.loadFrequentCounts(
        defaults: menuDefaults)["friends"], 2)
menuDefaults.removeObject(
    forKey: AureaMenuLabels.frequentStorageKey)
