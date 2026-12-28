// Tests for AureaDeviceDataAi (2026-12-28, preparing):
// on-device file / table / screen-number reading, same
// spec as the other platforms. Pure logic, no network.
import Foundation

typealias D = AureaDeviceDataAi

// Permissions default OFF, per category.
let s0 = D.State()
expect(!s0.allowed(.file))
expect(!s0.allowed(.table))
expect(!s0.allowed(.screen))
let status = D.statusLines(s0).joined(separator: "\n")
expect(status.contains("準備中"))
expect(status.contains("ファイル: OFF"))
expect(status.contains("表: OFF"))
expect(status.contains("画面: OFF"))
expect(D.statusLines(s0, emergencyStopped: true)
    .joined(separator: "\n").contains("ブロック中"))

// Category detection from content.
expectEqual(D.classify("名前,値\na,1\nb,2"), .table)
expectEqual(D.classify("a\t1\nb\t2"), .table)
expectEqual(D.classify("100\n200\n300"), .screen)
expectEqual(D.classify("残高: 100\n残高: 250"), .screen)
expectEqual(D.classify("画面の数値です\n100\n200"), .screen)
expectEqual(D.classify("今日は良い天気でした。散歩しました。"),
            .file)

// Table analysis: stats, missing, duplicates, big change.
let csv = "名前,値\na,100\nb,200\nc,\na,100\nd,400"
let a = D.analyze(csv, category: .table)
expectEqual(a.rowCount, 6)
expectEqual(a.columnCount, 2)
expectEqual(a.missingCells, 1)
expectEqual(a.duplicateRows, 1)
expectEqual(a.columns.count, 1)
expectEqual(a.columns[0].count, 4)
expectEqual(a.columns[0].sum, 800)
expectEqual(a.columns[0].average, 200)
expectEqual(a.columns[0].min, 100)
expectEqual(a.columns[0].max, 400)
expectEqual(a.columns[0].first, 100)
expectEqual(a.columns[0].last, 400)
expectEqual(a.columns[0].change, 300)
expectEqual(a.columns[0].changePct, 300)
let aLines = D.analysisLines(a).joined(separator: "\n")
expect(aLines.contains("欠けセル: 1"))
expect(aLines.contains("重複行: 1"))
expect(aLines.contains("大きく変化"))
expect(a.nextSteps.contains {
    $0.text.contains("削除") && $0.needsApproval })

// TSV + screen numbers.
let tsv = D.analyze("x\t10\ny\t20", category: .table)
expectEqual(tsv.columns[0].sum, 30)
let screen = D.analyze("残高: 100\n残高: 90",
                       category: .screen)
expectEqual(screen.columns[0].change, -10)
expect(screen.findings.joined().contains("減少傾向"))

// Prose extractive summary: top 3 sentences.
let prose = "猫が好きです。猫はかわいいです。"
    + "犬も好きです。猫と暮らしたいです。鳥もいます。"
let summary = D.summarize(prose)
expectEqual(summary.count, 3)
let fileA = D.analyze(prose, category: .file)
expectEqual(fileA.summarySentences.count, 3)

// Redaction: email / phone / card / long token / api key.
let secretText = "連絡先 a@example.com 電話 090-1234-5678 "
    + "カード 4111 1111 1111 1111 "
    + "token abcdef0123456789ABCDEF0123 "
    + "api_key=zzz999888777"
let red = D.redact(secretText)
expect(red.hasSecret)
expect(!red.text.contains("a@example.com"))
expect(!red.text.contains("090-1234-5678"))
expect(!red.text.contains("4111"))
expect(!red.text.contains("abcdef0123456789"))
expect(!red.text.contains("zzz999888777"))
expect(red.kinds.contains("メール"))
expect(red.kinds.contains("電話番号"))
expect(red.kinds.contains("カード番号"))

// Outbound payload: capped, no raw text when secret found.
let payload = D.outboundPayload(secretText, category: .file)
expect(payload.count <= 2000)
expect(!payload.contains("a@example.com"))
expect(!payload.contains("4111"))
let longText = String(repeating: "あいうえお。", count: 2000)
expect(D.outboundPayload(longText, category: .file)
    .count <= 2000)
let cleanPayload = D.outboundPayload("a,1\nb,2",
                                     category: .table)
expect(cleanPayload.contains("a,1"))

// Approval classification: classified, never executed.
expectEqual(D.detectApprovalAction("これを送信して"), "送信")
expectEqual(D.detectApprovalAction("支払ってください"),
            "支払い")
expectEqual(D.detectApprovalAction("重複を削除して"), "削除")
expectEqual(D.detectApprovalAction("署名して"), "署名")
expect(D.detectApprovalAction("こんにちは") == nil)
let delA = D.analyze("a,1\na,1\n削除して", category: .table)
expectEqual(delA.approvalAction, "削除")
expect(D.analysisLines(delA).joined(separator: "\n")
    .contains("承認が必要です"))

// Trade words: tendency only, explicit non-advice.
let trade = D.analyze("100\n150\nエントリーすべき？",
                      category: .screen)
expect(trade.tradeWords)
expect(D.analysisLines(trade).joined(separator: "\n")
    .contains("投資助言はしません"))

// Chat command flow.
let s = D.State()
expect(D.handleCommand(s, text: "端末データ状態")
    .reply.contains("ファイル: OFF"))
// Permission OFF: body is not read, guidance only.
let denied = D.handleCommand(
    s, text: "端末データ読んで：名前,値\na,100\nb,200")
expect(denied.handled)
expect(denied.reply.contains("許可がOFF"))
expect(denied.reply.contains("端末データ許可：表 オン"))
expect(!denied.reply.contains("合計"))
expect(D.handleCommand(s, text: "端末データ許可：表 オン")
    .reply.contains("ON"))
expect(s.allowed(.table))
expect(!s.allowed(.file))
let read = D.handleCommand(
    s, text: "端末データ読んで：名前,値\na,100\nb,200")
expect(read.reply.contains("合計300"))
expect(read.reply.contains("次の一手"))
// Emergency stop blocks new reads even with permission ON.
let blocked = D.handleCommand(
    s, text: "端末データ読んで：名前,値\na,100\nb,200",
    emergencyStopped: true)
expect(blocked.reply.contains("ブロック"))
expect(!blocked.reply.contains("合計"))
// Permission OFF again, bad forms, ordinary chat untouched.
expect(D.handleCommand(s, text: "端末データ許可：表 オフ")
    .reply.contains("OFF"))
expect(!s.allowed(.table))
expect(D.handleCommand(s, text: "端末データ許可：表")
    .reply.contains("端末データ許可：ファイル オン"))
expect(D.handleCommand(s, text: "端末データ読んで：")
    .reply.contains("本文を付けて"))
expect(!D.handleCommand(s, text: "今日はいい天気ですね")
    .handled)

// Encode round trip keeps permissions.
s.setAllowed(.screen, true)
let restored = D.decode(D.encode(s))
expect(restored.allowed(.screen))
expect(!restored.allowed(.file))
expect(!D.decode(nil).allowed(.screen))
expect(!D.decode("壊れたJSON").allowed(.table))

print("AureaDeviceDataAiTests: PASS")
