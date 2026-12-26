// Tests for AureaMorningHelpers (2026-12-26):
// 12 helpers all preparing, missing sources never
// invented, local real values connect 2/6 on iOS.
import Foundation

expectEqual(AureaMorningHelpers.helpers.count, 12)
expectEqual(
    Set(AureaMorningHelpers.helpers.map(\.id)).count, 12)
expect(AureaMorningHelpers.helpers.allSatisfy(\.preparing))
expectEqual(AureaMorningHelpers.catalogLines().count, 12)

let empty = AureaMorningHelpers.MorningInput()
let emptyLines = AureaMorningHelpers.morningLines(empty)
expectEqual(emptyLines.count, 6)
expect(emptyLines.allSatisfy { $0.contains("準備中") })
expectEqual(AureaMorningHelpers.connectedCount(empty), 0)

let local = AureaMorningHelpers.localInput(
    noticesUnread: 3, approvalWaiting: 1)
let lines = AureaMorningHelpers.morningLines(local)
expect(lines[4].contains("3件"))
expect(lines[5].contains("1件"))
expect(lines[0].contains("準備中"))
expectEqual(AureaMorningHelpers.connectedCount(local), 2)
expect(AureaMorningHelpers.statusLine(local)
    .contains("2/6"))
