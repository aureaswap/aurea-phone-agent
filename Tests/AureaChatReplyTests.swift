import Foundation

// Conversation vs operation routing (2026-12-21): emergency stop
// blocks device operations only; ordinary chat always replies.
for text in ["てすと", "あ", "こんにちは", "今日は何曜日ですか",
             "ファイルを見せられないね？機能追加して", "天気を教えて"] {
    expectEqual(AureaChatReply.intent(text), .conversation, text)
}
for text in ["Safariを開いて", "メモを開いてテストと入力して",
             "設定を開いてバッテリーを見せて"] {
    expectEqual(AureaChatReply.intent(text), .operation, text)
}
expect(AureaChatReply.localReply("てすと") != nil)
expect(AureaChatReply.localReply("あ") != nil)
expect(AureaChatReply.localReply("こんにちは") != nil)
expect(AureaChatReply.localReply("今日は何曜日ですか")?
    .contains("今日は") == true)
expect(AureaChatReply.attachmentReply(
    name: "a.png", isImage: true, textPreview: nil).contains("a.png"))
expect(AureaChatReply.attachmentReply(
    name: "a.txt", isImage: false, textPreview: "hello")
    .contains("hello"))
expect(AureaChatReply.attachmentReply(
    name: "a.png", isImage: true, textPreview: nil).contains("準備中"))
expect(AureaChatReply.busyReply(status: "実行中").contains("実行中"))
expectEqual(AureaChatReply.maxAttachmentCount, 4)
expectEqual(AureaChatReply.maxAttachmentBytes, 20 * 1024 * 1024)
expect(AureaChatReply.attachmentTooLargeReply(name: "big.zip")
    .contains("20MB"))
expect(AureaChatReply.attachmentCountReply().contains("4件"))
expectEqual(AureaChatReply.approvalNotice(label: "送信").title,
            "AUREA 承認が必要です")
expectEqual(AureaChatReply.finishNotice(reason: "完了しました").title,
            "AUREA 完了")
expectEqual(AureaChatReply.finishNotice(reason: "停止しました").title,
            "AUREA 終了")
// Build 29: busy reply reachable from composer, picker cancel
// silent, text attachment gets a server question.
expectEqual(AureaChatReply.composerAction(running: true, draft: "やあ"),
            .send)
expectEqual(AureaChatReply.composerAction(running: true, draft: "  "),
            .stop)
expectEqual(AureaChatReply.composerAction(running: false, draft: ""),
            .disabled)
expectEqual(AureaChatReply.composerAction(running: false, draft: "やあ"),
            .send)
expect(AureaChatReply.isPickerCancellation(
    domain: "NSCocoaErrorDomain", code: 3072))
expect(AureaChatReply.isPickerCancellation(
    domain: "NSURLErrorDomain", code: -999))
expect(!AureaChatReply.isPickerCancellation(
    domain: "NSCocoaErrorDomain", code: 260))
let q = AureaChatReply.attachmentServerQuestion(
    name: "memo.txt",
    textPreview: String(repeating: "あ", count: 2000))
expect(q.contains("memo.txt"))
expect(q.count <= 500)
finish("AureaChatReplyTests")
