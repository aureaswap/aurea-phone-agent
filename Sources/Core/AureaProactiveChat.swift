// チャットが代わりに動く (2026-12-26 user order:
// 「aiのチャットはただのチャットでは無くて、aiが積極的に
// ユーザーの代わりに動いて欲しい」「なになにやってて
// いわれたら、ユーザーの端末を借りて操作するみたいに」).
//
// Pure logic only. A work request typed or spoken in chat
// is picked up here, turned into a plan card shown in the
// chat, and handed to the existing operation engine
// (AureaAgentEngine) -- no parallel engine. Ordinary
// conversation and questions stay chat.
//
// Safety is unchanged and lives in the existing gates:
// send / purchase / delete / contract / pay stop at the
// approval card, the emergency stop is always available,
// and a blocked device (screen share not started,
// emergency stop, other-app tap which iOS cannot do
// automatically) is never faked as running: the chat says
// the one last tap the user must do and keeps the goal
// pending so 「始めて」 (or the one-tap choice) starts it
// as soon as the device is connected.
import Foundation

enum AureaProactiveChat {
    private static let questionHints = [
        "どうやって", "やり方", "方法", "意味", "とは",
        "なぜ", "どうして", "どこ", "いつ", "違い",
        "できますか", "できるの", "いいですか",
        "でしょうか", "知りたい", "教えて",
    ]
    private static let pastReportHints = [
        "てきた", "てきました", "したよ", "しました",
        "だった", "してきた", "行ってきた",
    ]
    private static let requestMarkers = [
        "ください", "お願い", "てほしい", "てもらえる",
        "てくれる", "てくれ", "てちょうだい",
    ]
    // Everyday delegation that used to fall to chat and
    // end as an explanation (「○○やって」). The narrow
    // device verbs stay in AureaChatReply.
    private static let workPhrases = [
        "やって", "やっといて", "やっておいて",
        "返信して", "申し込んで", "申込んで", "申請して",
        "登録して", "投稿して", "追加して", "変更して",
        "直して", "まとめて", "確認して", "チェックして",
        "探して", "手続きして", "キャンセルして",
        "注文して", "振り込んで", "払って", "送っといて",
        "入れといて", "消しといて", "開いといて",
        "調べて", "代わりに", "任せる", "任せた",
        "お願いできる", "頼める", "頼みたい",
        "予約して", "検索して",
    ]
    private static let makeObjects = [
        "リスト", "メモ", "予定", "アラーム", "フォルダ",
        "リマインダー", "タイマー",
    ]
    private static let englishWork = [
        "please do", "can you do", "could you do",
        "book ", "reply to", "sign up", "register",
        "post ", "cancel ", "check my", "find my",
        "do it for me", "take care of",
    ]

    /// True when the chat line delegates work to the phone.
    static func isWorkRequest(_ text: String) -> Bool {
        let g = text.trimmingCharacters(
            in: .whitespacesAndNewlines)
        if g.isEmpty { return false }
        let lower = g.lowercased()
        let explicit = requestMarkers.contains {
            g.contains($0)
        }
        if !explicit {
            if questionHints.contains(where: {
                g.contains($0)
            }) { return false }
            if pastReportHints.contains(where: {
                g.contains($0)
            }) { return false }
        }
        // The one-tap resume choice is operation work, so
        // the emergency-stop choice filter hides it while
        // stopped and shows it again after release.
        if g == resumeChoice { return true }
        if g.contains("作って"),
           makeObjects.contains(where: { g.contains($0) }) {
            return true
        }
        if workPhrases.contains(where: { g.contains($0) }) {
            if ["やって", "やってください", "お願い",
                "お願いします"].contains(g) {
                return false
            }
            return true
        }
        return englishWork.contains { lower.contains($0) }
    }

    /// Short words that resume a pending (blocked) goal.
    static func isResumeCommand(_ text: String) -> Bool {
        var g = text.trimmingCharacters(
            in: .whitespacesAndNewlines)
        while let last = g.last,
              "。！!？?".contains(last) {
            g.removeLast()
        }
        return [
            "始めて", "はじめて", "やって",
            "やってください", "できた", "繋がった",
            "つながった", "オンにした", "許可した",
            "そのまま始めて", "もう一度やって",
            "もう一度やってみる", "再開して", "続けて",
            "go ahead", "start", "done",
        ].contains(g)
    }

    enum Block {
        case screenShareOff, emergencyStop, otherAppTap
    }

    /// Plan card shown in chat before the engine starts.
    static func planCard(_ goal: String) -> String {
        let plan = AureaComplexOps.makePlan(goal)
        var lines: [String] = []
        lines.append(
            "代わりにやります。端末の画面を見ながら"
                + "操作して、進捗と結果をここに報告します。")
        lines.append(
            "計画（\(plan.steps.count)手順）："
                + "画面確認→操作→再確認の順で進めます。")
        for (i, s) in plan.steps.enumerated() {
            let approval =
                AureaComplexOps.needsApproval(s.kind)
                ? "（承認が必要）" : ""
            lines.append(
                "\(i + 1). \(s.text)（"
                    + AureaComplexOps.kindLabel(s.kind)
                    + "）" + approval)
        }
        if plan.steps.contains(where: {
            AureaComplexOps.needsApproval($0.kind)
        }) {
            lines.append(
                "送信・購入・削除・契約・支払いに当たる"
                    + "手順は、実行前に承認カードで"
                    + "止まります。承認なしでは実行しません。")
        }
        lines.append(
            "緊急停止はいつでも押せます。途中で追加の"
                + "指示を送ると、次の手順から取り込みます。")
        return lines.joined(separator: "\n")
    }

    /// Honest blocked text: the one last user tap, then resume.
    static func blockedText(_ block: Block,
                            goal: String) -> String {
        let head: String
        switch block {
        case .screenShareOff:
            head = "まだ端末の画面が見えません。"
                + "最後の1点だけお願いします："
                + "ホームで「画面共有を始める」を"
                + "押してください。"
        case .emergencyStop:
            head = "緊急停止中なので操作は実行しません。"
                + "解除は画面の「緊急停止を解除する」"
                + "ボタンからです（会話はそのまま"
                + "できます）。"
        case .otherAppTap:
            head = "他のアプリの中のタップは、iPhoneの"
                + "仕様で自動ではできません。画面共有で"
                + "見ながら、次に押す場所をここで"
                + "案内します。"
        }
        return head + "\nできたら下の「そのまま始めて」か"
            + "「始めて」で、「"
            + String(goal.trimmingCharacters(
                in: .whitespacesAndNewlines).prefix(60))
            + "」をそのまま始めます。"
    }

    static let resumeChoice = "そのまま始めて"
    static let retryChoice = "もう一度やって"

    /// Next hand proposed with the result, in the same chat.
    static func resultNextStep(success: Bool) -> String {
        if success {
            return "次の一手：別の作業もこのまま"
                + "「○○やって」と頼めます。同じことを"
                + "繰り返したいときは「もう一度やって」"
                + "と送ってください。"
        }
        return "次の一手：「もう一度やって」で"
            + "再挑戦できます。画面の状態を変えてから"
            + "頼むと通りやすくなります。"
    }
}
