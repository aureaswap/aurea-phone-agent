// Tests for AureaUsefulTools (2026-12-26 night):
// local-only tools, 準備中 removed after the real
// sheet was wired on both platforms.
import Foundation

let hits = AureaUsefulTools.scamWarningSigns(
    "至急 アカウント停止 パスワードを入力 "
        + "http://192.168.0.1/login")
expectEqual(hits.count, 4)
expect(AureaUsefulTools.scamWarningSigns(
    "明日10時に会いましょう").isEmpty)
expect(AureaUsefulTools.scamWarningSigns(
    "https://xn--aureaswap-9p4b.example/")
    .contains("look-alike domain"))

let items = AureaUsefulTools.parseList(
    "済 牛乳 300\n卵 200\n負 -50\nメモだけ")
expectEqual(items.count, 4)
expectEqual(AureaUsefulTools.remainingTotal(items),
            200)
expectEqual(items[3].amount, 0)

expectEqual(
    AureaUsefulTools.scheduleText(
        [" 土曜 10:00 ", "", "日曜 14:00"]),
    "1. 土曜 10:00\n2. 日曜 14:00")

expectEqual(
    AureaUsefulTools.cleanedEmergencyCard(
        "  連絡先 090  "),
    "連絡先 090")
expectEqual(
    AureaUsefulTools.cleanedEmergencyCard(
        String(repeating: "あ", count: 2000)).count,
    1000)
expect(AureaPreparingHub.item("useful_tools") == nil)
expectEqual(
    AureaMenuLabels.item("usefulTools")?.preparing,
    false)
