// Tests for AureaChatWorkbar (2026-12-26): 6 task chips,
// 16 languages x 19 rows, fill rule, status text.
import Foundation

expectEqual(AureaChatWorkbar.taskCount, 6)
expectEqual(AureaChatWorkbar.languages.count, 16)
expectEqual(AureaChatWorkbar.table.count, 16)
for lang in AureaChatWorkbar.languages {
    let row = AureaChatWorkbar.words(lang: lang)
    expectEqual(row.count, 19)
    expect(row.allSatisfy { !$0.isEmpty })
}
expectEqual(AureaChatWorkbar.label(0, lang: "ja"), "調べる")
expectEqual(AureaChatWorkbar.label(5, lang: "en"), "Plan")
expectEqual(AureaChatWorkbar.label(6, lang: "ja"), "")
expectEqual(AureaChatWorkbar.starter(-1, lang: "ja"), "")
expect(AureaChatWorkbar.filledDraft(
    current: "", task: 0, lang: "ja").hasPrefix("次を調べて"))
expectEqual(AureaChatWorkbar.filledDraft(
    current: "本文", task: 1, lang: "ja"),
    AureaChatWorkbar.starter(1, lang: "ja") + "\n本文")
expectEqual(AureaChatWorkbar.filledDraft(
    current: "本文", task: 99, lang: "ja"), "本文")
let status = AureaChatWorkbar.statusText(
    draft: "abc", attached: 2, quoting: true, lang: "ja")
expect(status.hasPrefix("3 文字"))
expect(status.contains("添付 2"))
expect(status.contains("引用中"))
