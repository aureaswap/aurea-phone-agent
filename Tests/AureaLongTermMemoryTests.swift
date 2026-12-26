// Tests for AureaLongTermMemory (2026-12-26): extract explicit
// facts, newest wins conflicts, recall only relevant memories,
// secrets are never memorised.
import Foundation

let cap1 = AureaLongTermMemory.capture(
    notes: [], message: "私は納豆が好きです。名前はタロウです。")
expect(cap1.saved.count >= 2)
let cap2 = AureaLongTermMemory.capture(
    notes: cap1.notes,
    message: "来週月曜に会議の予定があります。妻はハナコさんです。")
let rec = AureaLongTermMemory.recallFor(
    notes: cap2.notes, query: "納豆の料理を教えて")
expect(rec.contains { $0.contains("納豆") })
expect(!rec.contains { $0.contains("ハナコ") })
expect(AureaLongTermMemory.recallFor(
    notes: cap2.notes, query: "会議はいつ？")
    .contains { $0.contains("会議") })

let cap3 = AureaLongTermMemory.capture(
    notes: cap2.notes, message: "私は納豆は苦手です")
expectEqual(cap3.notes.filter { $0.contains("納豆") }.count, 1)
expect(cap3.notes.contains { $0.contains("苦手") })
expect(AureaLongTermMemory.extract("パスワードはabc123を覚えて").isEmpty)
let cap4 = AureaLongTermMemory.capture(
    notes: [], message: "京都に住んでいます")
let cap5 = AureaLongTermMemory.capture(
    notes: cap4.notes, message: "大阪に住んでいます")
expectEqual(cap5.notes.filter { $0.hasSuffix("に住んでいる") }.count, 1)
expect(cap5.notes.first?.hasPrefix("大阪") == true)
