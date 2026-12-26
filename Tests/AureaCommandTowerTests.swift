// Tests for AureaCommandTower (2026-12-26).
import Foundation

expectEqual(AureaCommandTower.sections.count, 6)
expectEqual(AureaCommandTower.titles.count, 16)
expectEqual(AureaCommandTower.titles["ja"], "司令塔")
expect(!AureaCommandTower.canAct(emergencyStopped: true))
expect(AureaCommandTower.canAct(emergencyStopped: false))
expect(AureaCommandTower.summaryLine(
    AureaCommandTower.Snapshot()).contains("承認待ち 0件"))
