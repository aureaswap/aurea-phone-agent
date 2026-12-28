// Tests for AureaCommandTower (2026-12-26).
import Foundation

expectEqual(AureaCommandTower.sections.count, 6)
expectEqual(AureaCommandTower.titles.count, 16)
expectEqual(AureaCommandTower.titles["ja"], "司令塔")
expect(!AureaCommandTower.canAct(emergencyStopped: true))
expect(AureaCommandTower.canAct(emergencyStopped: false))
expect(AureaCommandTower.summaryLine(
    AureaCommandTower.Snapshot())
    .contains("承認待ち 0件（準備中）"))
// Unloaded unread is never shown as a real 0.
expect(AureaCommandTower.summaryLine(
    AureaCommandTower.Snapshot()).contains("未読は未確認"))
var loadedSnap = AureaCommandTower.Snapshot()
loadedSnap.unreadNotifications = 0
expect(AureaCommandTower.summaryLine(loadedSnap)
    .contains("未読 0件（実数）"))
