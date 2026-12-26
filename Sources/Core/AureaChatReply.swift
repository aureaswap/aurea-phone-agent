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
        // 代わりに動く (2026-12-26): everyday delegation
        // (「○○やって」「返信して」…) is work for the
        // phone, not chat that ends as an explanation.
        if AureaProactiveChat.isWorkRequest(text) {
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
        // Converse-first (2026-12-26): greetings/thanks/test
        // turns go to the model with history like everything
        // else; on-device replies keep only real-data answers
        // (date/time) and the emergency-stop guidance below.
        _ = lower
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

    // Build 36: on-device extractive summary that follows
    // the attached body itself (first real lines, secret-
    // redacted, capped), so the reply is about the file
    // even before / without a server answer.
    static func attachmentSummary(textPreview: String) -> String {
        let lines = AureaSecretRedactor.redact(textPreview)
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        let picked = lines.prefix(3).joined(separator: " / ")
        return String(picked.prefix(240))
    }

    static func attachmentReply(name: String, isImage: Bool,
                                textPreview: String?) -> String {
        if let preview = textPreview, !preview.isEmpty {
            return "「\(name)」を受け取りました。要点: \(attachmentSummary(textPreview: preview))\n内容の先頭です:\n\(String(preview.prefix(600)))"
        }
        if isImage {
            // Never pretend to have read the picture (Android v35
            // parity): content reading is still 準備中.
            return "画像「\(name)」を受け取りました。画像の中身の読み取りは準備中です。内容を文字で教えてもらえれば、そのまま会話できます。"
        }
        return "ファイル「\(name)」を受け取りました。テキスト形式（txt/md/csv/json/log）なら中身の先頭を読めます。"
    }

    /// Reply when a message arrives while an operation/chat is
    /// already running: never silence (2026-12-21 gap fix).
    static func busyReply(status: String) -> String {
        "今「\(status)」の途中です。終わったらもう一度送ってください。緊急停止ボタンはいつでも押せます。"
    }

    /// Composer button meaning (build 29): while running, an
    /// empty draft keeps the stop button, but typed text sends
    /// (and gets the busy reply) instead of silently stopping
    /// the run. Before this, busyReply was unreachable from UI.
    enum ComposerAction: Equatable { case send, stop, disabled }
    static func composerAction(running: Bool, draft: String)
        -> ComposerAction {
        let hasText = !draft.trimmingCharacters(
            in: .whitespacesAndNewlines).isEmpty
        if hasText { return .send }
        return running ? .stop : .disabled
    }

    /// File-picker cancellation is not a failure (build 29):
    /// SwiftUI reports it as CocoaError.userCancelled
    /// (NSCocoaErrorDomain 3072); URL loading uses
    /// NSURLErrorDomain -999. Photo picker cancel is silent,
    /// so the file picker must be silent too.
    static func isPickerCancellation(domain: String, code: Int)
        -> Bool {
        (domain == "NSCocoaErrorDomain" && code == 3072)
            || (domain == "NSURLErrorDomain" && code == -999)
    }

    // Build 36: cancelling / picking nothing is silent --
    // no error bubble, no history entry.
    enum PickerOutcome: Equatable {
        case silent, picked, failed
    }
    static func pickerOutcome(pickedCount: Int?,
                              errorDomain: String?,
                              errorCode: Int?) -> PickerOutcome {
        if let pickedCount {
            return pickedCount > 0 ? .picked : .silent
        }
        if let errorDomain, let errorCode,
           isPickerCancellation(domain: errorDomain,
                                code: errorCode) {
            return .silent
        }
        return .failed
    }

    /// Question sent to the server chat for a text attachment
    /// (build 29). Preview is already secret-redacted by the
    /// caller; the client redacts again and caps q at 500
    /// chars, so keep the whole question inside that.
    static func attachmentServerQuestion(name: String,
                                         textPreview: String)
        -> String {
        let summary = attachmentSummary(textPreview: textPreview)
        let head = "添付ファイル「\(String(name.prefix(60)))」です。本文に沿って要点を短く答えてください。要点候補: \(String(summary.prefix(120)))\n本文:\n"
        return head + String(textPreview.prefix(
            max(0, 500 - head.count)))
    }

    // Attachment limits (Android v35 parity).
    static let maxAttachmentCount = 4
    static let maxAttachmentBytes = 20 * 1024 * 1024

    static func attachmentTooLargeReply(name: String) -> String {
        "「\(name)」は大きすぎるため受け取れませんでした（1ファイル20MBまで）。小さいファイルで試してください。"
    }

    static func attachmentCountReply() -> String {
        "添付は一度に\(maxAttachmentCount)件までです。先頭の\(maxAttachmentCount)件だけ受け取りました。"
    }

    // Build 38: local notifications are exactly two kinds --
    // approval waiting and completion -- with fixed copy
    // that never carries a label, reason, or secret.
    enum NoticeKind: Equatable {
        case approvalWaiting, completed
    }
    static let noticeKinds: [NoticeKind] = [
        .approvalWaiting, .completed,
    ]
    static func noticeText(_ kind: NoticeKind)
        -> (title: String, body: String) {
        switch kind {
        case .approvalWaiting:
            return ("AUREA 承認待ちです",
                    "アプリを開いて確認してください。")
        case .completed:
            return ("AUREA 終わりました",
                    "アプリを開いて結果を確認してください。")
        }
    }
    static func approvalNotice(label: String)
        -> (title: String, body: String) {
        _ = label
        return noticeText(.approvalWaiting)
    }
    /// Nil for every non-completion ending: no notice.
    static func finishNotice(reason: String)
        -> (title: String, body: String)? {
        reason == "完了しました"
            ? noticeText(.completed) : nil
    }
}
