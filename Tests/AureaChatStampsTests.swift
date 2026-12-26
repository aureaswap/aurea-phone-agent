// Tests for AureaChatStamps (2026-12-26): 16 stamps,
// 16 languages x (16 words + 5 UI labels), recent
// history codec, and the stamp index round-trip through
// AureaChatHistory encode/decode (old lines unchanged).
import Foundation

expectEqual(AureaChatStamps.count, 16)
expectEqual(AureaChatStamps.chars.count, 16)
expectEqual(AureaChatStamps.languages.count, 16)
expectEqual(AureaChatStamps.table.count, 16)
for lang in AureaChatStamps.languages {
    let row = AureaChatStamps.words(lang: lang)
    expectEqual(row.count, 21)
    expect(row.allSatisfy { !$0.isEmpty })
}
expectEqual(AureaChatStamps.word(0, lang: "ja"), "おはよう")
expectEqual(AureaChatStamps.word(15, lang: "ja"), "またね")
expectEqual(AureaChatStamps.word(3, lang: "en"), "Thank you")
expectEqual(AureaChatStamps.stampsLabel(lang: "ja"), "スタンプ")
expectEqual(AureaChatStamps.historyLabel(lang: "ja"), "履歴")
expectEqual(AureaChatStamps.storeLabel(lang: "ja"), "ストア")
expectEqual(AureaChatStamps.preparingLabel(lang: "ja"), "準備中")
expectEqual(AureaChatStamps.noHistoryLabel(lang: "ja"),
            "まだ履歴がありません")
// Unknown language falls back to Japanese, like the
// other in-app 16-language tables.
expectEqual(AureaChatStamps.word(0, lang: "xx"), "おはよう")
expectEqual(AureaChatStamps.word(0, lang: nil), "おはよう")
expectEqual(AureaChatStamps.word(16, lang: "ja"), "")
expectEqual(AureaChatStamps.word(-1, lang: "ja"), "")
expect(AureaChatStamps.isValid(0))
expect(AureaChatStamps.isValid(15))
expect(!AureaChatStamps.isValid(16))
expect(!AureaChatStamps.isValid(nil))
expectEqual(AureaChatStamps.imageName(0), "StampDragon")
expectEqual(AureaChatStamps.imageName(13), "StampGolem")

// Recent: most-recent-first, de-duplicated, capped,
// invalid entries dropped.
expectEqual(AureaChatStamps.pushRecent([], 3), [3])
expectEqual(AureaChatStamps.pushRecent([3, 1], 3), [3, 1])
expectEqual(AureaChatStamps.pushRecent([3, 1], 5), [5, 3, 1])
expectEqual(AureaChatStamps.pushRecent([3, 1], 99), [3, 1])
expectEqual(AureaChatStamps.decodeRecent("5,3,3,99,x,1"),
            [5, 3, 1])
expectEqual(AureaChatStamps.decodeRecent(nil), [])
expectEqual(AureaChatStamps.encodeRecent([5, 3, 1]), "5,3,1")
let full = (0..<16).map { $0 }
expectEqual(AureaChatStamps.pushRecent(full, 15).count, 16)
expectEqual(AureaChatStamps.pushRecent(full, 15).first, 15)

// History round-trip: a stamp entry keeps its index,
// word and timestamp; plain and old-format lines keep
// stampIndex nil.
let stampEntry = AureaChatHistory.Entry(
    fromUser: true, text: "ありがとう",
    sentAt: 1_767_000_000, stampIndex: 3)
let plainEntry = AureaChatHistory.Entry(
    fromUser: false, text: "どういたしまして",
    sentAt: 1_767_000_060)
let decoded = AureaChatHistory.decode(
    AureaChatHistory.encode([stampEntry, plainEntry]))
expectEqual(decoded.count, 2)
expectEqual(decoded[0].stampIndex, 3)
expectEqual(decoded[0].text, "ありがとう")
expectEqual(decoded[0].sentAt, 1_767_000_000)
expectEqual(decoded[1].stampIndex, nil)
let old = AureaChatHistory.decode("u\tおはよう\na\tおはようございます")
expectEqual(old.count, 2)
expectEqual(old[0].stampIndex, nil)
expectEqual(old[0].sentAt, nil)
// An assistant entry never carries a stamp, and an
// out-of-range index is dropped by sanitize.
let bad = AureaChatHistory.sanitize([
    AureaChatHistory.Entry(fromUser: false, text: "x",
                           stampIndex: 3),
    AureaChatHistory.Entry(fromUser: true, text: "y",
                           stampIndex: 99),
])
expectEqual(bad[0].stampIndex, nil)
expectEqual(bad[1].stampIndex, nil)

finish("AureaChatStampsTests")
