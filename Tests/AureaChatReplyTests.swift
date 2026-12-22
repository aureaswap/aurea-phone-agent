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
            "AUREA 承認待ちです")
expectEqual(AureaChatReply.finishNotice(
    reason: "完了しました")?.title, "AUREA 終わりました")
expect(AureaChatReply.finishNotice(reason: "停止しました") == nil)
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
// Build 36 attachment summary follows the body; cancel silent
let body = "会議は金曜10時から\n\n予算は3万円\n担当は田中\n四行目"
expect(AureaChatReply.attachmentSummary(textPreview: body)
    .contains("会議は金曜10時から"))
expect(AureaChatReply.attachmentSummary(textPreview: body)
    .contains("予算は3万円"))
expect(!AureaChatReply.attachmentSummary(textPreview: body)
    .contains("四行目"))
expect(!AureaChatReply.attachmentSummary(
    textPreview: "api_key=abcd1234secret\n本文")
    .contains("abcd1234secret"))
expect(AureaChatReply.attachmentReply(
    name: "memo.txt", isImage: false, textPreview: body)
    .contains("要点: 会議は金曜10時から"))
expect(AureaChatReply.attachmentServerQuestion(
    name: "memo.txt", textPreview: body).contains("本文に沿って"))
expectEqual(AureaChatReply.pickerOutcome(
    pickedCount: 0, errorDomain: nil, errorCode: nil), .silent)
expectEqual(AureaChatReply.pickerOutcome(
    pickedCount: nil, errorDomain: "NSCocoaErrorDomain",
    errorCode: 3072), .silent)
expectEqual(AureaChatReply.pickerOutcome(
    pickedCount: 2, errorDomain: nil, errorCode: nil), .picked)
expectEqual(AureaChatReply.pickerOutcome(
    pickedCount: nil, errorDomain: "NSCocoaErrorDomain",
    errorCode: 260), .failed)

// Build 38 notices: two kinds only, fixed secret-free copy
expectEqual(AureaChatReply.noticeKinds.count, 2)
let approval = AureaChatReply.approvalNotice(
    label: "api_key=abcd1234secret を送信")
expect(!approval.title.contains("abcd1234secret"))
expect(!approval.body.contains("abcd1234secret"))
expect(!approval.body.contains("送信"))
expect(AureaChatReply.finishNotice(
    reason: "緊急停止しました") == nil)
expect(AureaChatReply.finishNotice(reason: "接続失敗") == nil)
expectEqual(AureaChatReply.noticeText(.completed).body,
            "アプリを開いて結果を確認してください。")

finish("AureaChatReplyTests")
