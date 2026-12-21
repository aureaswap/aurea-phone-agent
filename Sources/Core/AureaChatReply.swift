// Conversation vs device-operation routing (2026-12-21 user report:
// chat sent while emergency-stopped got no reply, and attachments
// could not be sent). Emergency stop blocks device operations only;
// ordinary conversation always gets a reply. Pure logic, tested.
import Foundation

enum AureaChatIntent: Equatable {
    case conversation
    case operation
}

enum AureaChatReply {
    /// Words that ask the phone itself to do something. A question
    /// about a topic ("天気を教えて") stays conversation; only an
    /// explicit device action routes to the operation engine.
    private static let operationPhrases = [
        "開いて", "ひらいて", "タップして", "押して", "入力して",
        "打って", "送信して", "送って", "削除して", "消して",
        "購入して", "買って", "スクロールして", "ホームに戻",
        "戻って", "起動して", "閉じて", "検索して", "調べて開",
        "safariを開", "メモを開", "設定を開", "アプリを開",
        "画面を見せて", "バッテリーを見せて",
    ]

    static func intent(_ text: String) -> AureaChatIntent {
        let t = text.lowercased()
        if operationPhrases.contains(where: { t.contains($0) }) {
            return .operation
        }
        return .conversation
    }

    /// Instant on-device replies for the most common turns, so a
    /// reply never depends on the network or the operation engine.
    /// Returns nil when the server chat should answer instead.
    static func localReply(_ text: String, now: Date = Date(),
                           calendar: Calendar = .current) -> String? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = t.lowercased()
        if ["てすと", "テスト", "test", "あ", "あー"].contains(lower) {
            return "届いています。普通に話しかけてください。スマホの操作も頼めます。"
        }
        if t.contains("こんにちは") || t.contains("こんばんは")
            || t.contains("おはよう") || lower == "hello" || lower == "hi" {
            return "こんにちは。AUREAです。今日は何をしましょうか？"
        }
        if t.contains("ありがとう") {
            return "どういたしまして。またいつでも声をかけてください。"
        }
        if t.contains("何曜日") || t.contains("何日") || t.contains("今日は") && t.contains("日") {
            let f = DateFormatter()
            f.locale = Locale(identifier: "ja_JP")
            f.dateFormat = "yyyy年M月d日 EEEE"
            return "今日は\(f.string(from: now))です。"
        }
        if t.contains("何時") {
            let f = DateFormatter()
            f.locale = Locale(identifier: "ja_JP")
            f.dateFormat = "H時m分"
            return "今は\(f.string(from: now))です。"
        }
        if t.contains("緊急停止") && (t.contains("解除") || t.contains("やめて")) {
            return "緊急停止の解除は、画面の緑の「緊急停止を解除する」ボタンからできます。会話は停止中でも続けられます。"
        }
        return nil
    }

    /// Fallback when the server chat cannot be reached: still a
    /// real reply, never silence.
    static func offlineReply(_ text: String) -> String {
        "受け取りました。「\(String(text.prefix(60)))」ですね。今はサーバーへつながらないため詳しく答えられませんが、会話は続けられます。スマホの操作を頼むときは「Safariを開いて」のように言ってください。"
    }

    static func attachmentReply(name: String, isImage: Bool,
                                textPreview: String?) -> String {
        if let preview = textPreview, !preview.isEmpty {
            return "「\(name)」を受け取りました。内容の先頭です:\n\(String(preview.prefix(600)))"
        }
        if isImage {
            return "画像「\(name)」を受け取りました。見せてくれてありがとうございます。何について知りたいですか？"
        }
        return "ファイル「\(name)」を受け取りました。"
    }
}
