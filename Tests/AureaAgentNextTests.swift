// Tests for AureaAgentNext (build 85). Same expect
// style as Tests/AureaChatUxTests.swift; run via
// Scripts/test.sh.
import Foundation

// Language selection: 16 languages
expectEqual(AureaAgentNext.languages.count, 16)
expectEqual(AureaAgentNext.normalizeLang("xx"), "ja")
expectEqual(AureaAgentNext.normalizeLang("en"), "en")
expectEqual(AureaAgentNext.langLabel(nil), "日本語")
expect(AureaAgentNext.languageNote.contains("準備中"))

// Timeline: consent + emergency stop + scrub
expect(AureaAgentNext.recordTimeline(
    entries: [], consent: false, emergencyStopped: false,
    actor: .human, category: "作る", title: "指示",
    status: .done, atMs: 1) == nil)
expect(AureaAgentNext.recordTimeline(
    entries: [], consent: true, emergencyStopped: true,
    actor: .human, category: "作る", title: "指示",
    status: .done, atMs: 1) == nil)
let tl = AureaAgentNext.recordTimeline(
    entries: [], consent: true, emergencyStopped: false,
    actor: .ai, category: "不明",
    title: "パスワード abc123 を確認",
    status: .waiting, atMs: 2) ?? []
expectEqual(tl.count, 1)
expectEqual(tl.first?.category, "その他")
expect(!(tl.first?.title.contains("abc123") ?? true))
expectEqual(
    AureaAgentNext.decodeTimeline(
        AureaAgentNext.encodeTimeline(tl)), tl)
expect(AureaAgentNext.timelineSummary(tl)
    .contains("承認待ち1件"))
expect(AureaAgentNext.timelineLines([], nowMs: 0)
    .contains("まだ記録"))

// Calendar history
let grid = AureaAgentNext.monthGrid(year: 2026, month: 12)
expectEqual(grid.count, 42)
expectEqual(grid.filter { $0 > 0 }.count, 31)
expectEqual(grid[0], 0)
expectEqual(grid[1], 1)
expect(AureaAgentNext.calendarMonthText(
    year: 2026, month: 12,
    counts: ["2026-12-24": 2]).contains("24*2"))

// Op learning loop: enums only + candidate gate
expect(AureaAgentNext.recordEpisode(
    episodes: [], consent: false, emergencyStopped: false,
    category: "作る", outcome: "成功",
    approvals: 1, recoveries: 0, atMs: 1) == nil)
var eps: [AureaAgentNext.Episode] = []
for i in 0..<3 {
    eps = AureaAgentNext.recordEpisode(
        episodes: eps, consent: true,
        emergencyStopped: false, category: "作る",
        outcome: "成功", approvals: 99, recoveries: -1,
        atMs: Int64(i)) ?? []
}
expectEqual(eps.first?.approvals, 20)
expectEqual(eps.first?.recoveries, 0)
expectEqual(
    AureaAgentNext.decodeEpisodes(
        AureaAgentNext.encodeEpisodes(eps)), eps)
expect(AureaAgentNext.opEvaluation(eps)
    .contains("成功パターン候補"))
expect(AureaAgentNext.opNote.contains("記録されません"))

// Phone / SMS: draft + approval, never sends
expectEqual(
    AureaAgentNext.maskNumber("090-1234-5678"), "****5678")
expect(AureaAgentNext.makeSmsDraft(
    number: "09012345678", body: "返信",
    emergencyStopped: true) == nil)
expect(AureaAgentNext.makeSmsDraft(
    number: "09012345678", body: "password is x",
    emergencyStopped: false) == nil)
let sms = AureaAgentNext.makeSmsDraft(
    number: "09012345678", body: "ありがとうございます",
    emergencyStopped: false)
expectEqual(sms?.state, .waiting)
let approved = sms.map {
    AureaAgentNext.decideSmsDraft($0, approve: true) }
expectEqual(approved?.state, .approvedReady)
expect(approved?.state.label.contains("準備中") ?? false)
expect(AureaAgentNext.phoneNote.contains("有料"))

// Life concierge: 6 categories, draft only
expectEqual(AureaAgentNext.lifeCategories.count, 6)
expect(AureaAgentNext.lifeDraft(
    categoryId: "reservation", detail: "") == nil)
expect(AureaAgentNext.lifeDraft(
    categoryId: "reservation",
    detail: "カード 1234 5678 9012 3456") == nil)
let life = AureaAgentNext.lifeDraft(
    categoryId: "reservation", detail: "明日19時 2名")
expectEqual(life?.executed, false)
expect(life?.text.contains("準備中") ?? false)

// Meeting: consent required, private question excluded
expect(AureaAgentNext.meetingDraft(
    consent: false, emergencyStopped: false,
    notes: "資料を送ります", privateQuestion: "") == nil)
expect(AureaAgentNext.meetingDraft(
    consent: true, emergencyStopped: true,
    notes: "資料を送ります", privateQuestion: "") == nil)
let meeting = AureaAgentNext.meetingDraft(
    consent: true, emergencyStopped: false,
    notes: "来週までに資料を送ります\n方針を決定しました",
    privateQuestion: "内緒の質問")
expectEqual(meeting?.executed, false)
expect(meeting?.text.contains("資料を送ります") ?? false)
expect(!(meeting?.text.contains("内緒の質問") ?? true))

// Agent-dedicated 15 + permission gate
expectEqual(AureaAgentNext.dedicated.count, 15)
expect(AureaAgentNext.dedicatedSummary()
    .contains("利用可能1件"))
expect(AureaAgentNext.dedicatedSummary()
    .contains("一部利用可能7件"))
expect(AureaAgentNext.dedicatedSummary()
    .contains("準備中7件"))
expect(!AureaAgentNext.canExecute(
    emergencyStopped: true, category: "送信",
    approved: true))
expect(!AureaAgentNext.canExecute(
    emergencyStopped: false, category: "送信",
    approved: false))
expect(AureaAgentNext.canExecute(
    emergencyStopped: false, category: "送信",
    approved: true))
expect(!AureaAgentNext.canExecute(
    emergencyStopped: false, category: "不明",
    approved: true))
