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
finish("AureaChatReplyTests")
