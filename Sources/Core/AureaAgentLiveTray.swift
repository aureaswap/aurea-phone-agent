// Real on-device tray for 入力待ち・承認 / 通知一覧
// (2026-12-27). The agent-session list on those
// screens is still sample only, but two real sources
// already exist and must be shown as real, separate
// from the samples:
//   1. account notifications (AureaRealAccountFeed,
//      production notification_list RPC, signed-in)
//   2. this iPhone's notice tray (AureaNoticeInbox:
//      approvalWaiting / completed recorded by the
//      engine when a real approval is requested or a
//      real run finishes; fixed copy, on-device only)
// This file only derives honest summary lines from
// those real sources. It never invents a count: an
// empty tray is a real 0, a signed-out feed shows no
// number (AureaRealAccountFeed.feedLine owns that).
// Marking the local tray read is a local read-state
// change only; it sends nothing and approves
// nothing, so emergency stop does not block it.
// Approval decisions stay in the engine approval
// sheet; this tray only points there.
import Foundation

enum AureaAgentLiveTray {
    /// Real approval-waiting notices still unread on
    /// this iPhone (the engine records one per real
    /// approval request; consecutive duplicates
    /// collapse in AureaNoticeInbox.recording).
    static func waitingApprovalCount(
        _ notices: [AureaNoticeInbox.Entry]
    ) -> Int {
        notices.filter {
            $0.kind == "approvalWaiting" && !$0.read
        }.count
    }

    static func unreadCount(
        _ notices: [AureaNoticeInbox.Entry]
    ) -> Int {
        AureaNoticeInbox.unreadCount(notices)
    }

    /// One honest line for the real tray. Counts are
    /// real on-device counts, including a real 0.
    static func trayLine(
        _ notices: [AureaNoticeInbox.Entry]
    ) -> String {
        let waiting = waitingApprovalCount(notices)
        let unread = unreadCount(notices)
        if notices.isEmpty {
            return "このiPhoneの実トレイは0件です"
                + "（承認待ち・完了の実通知が"
                + "ここに残ります）。"
        }
        return "このiPhoneの実トレイ \(notices.count)件"
            + "・未読 \(unread)件"
            + "・承認待ち（未読） \(waiting)件（実数）"
    }

    static let trayTitle = "このiPhoneの実トレイ"
    static let trayNote =
        "実際に承認待ちになったときと、作業が"
        + "終わったときに、このiPhoneの中だけに"
        + "残ります。外部へ送信しません。"
        + "承認・却下そのものは、承認カードで"
        + "行います（ここでは決めません）。"
    static let markTrayReadLabel = "実トレイをすべて既読にする"

    /// Work-log summary for chat reporting: real
    /// on-device entries only (memory / pin changes,
    /// latest memory change undoable). Empty is a
    /// real 0, never a sample.
    static func workLogLine(
        _ entries: [AureaWorkLog.Entry]
    ) -> String {
        guard let last = entries.last else {
            return AureaWorkLog.emptyMessage
                + "（実数0件）"
        }
        return "作業履歴 \(entries.count)件（実数）"
            + "・直近: " + AureaWorkLog.label(last)
            + (AureaWorkLog.canUndo(last)
               ? "（取り消せます）" : "")
    }

    /// Browser AI entry: the production AI page,
    /// opened in Safari. Verified live 2026-12-27
    /// (HTTP 200). The share-sheet route
    /// (AureaSharedInbox) stays the way to ask about
    /// a page already open in Safari; iOS cannot
    /// overlay AI on other apps.
    static let browserAiURL = "https://aureaswap.com/ai"
    static let browserAiOpenLabel =
        "ブラウザでAUREA AIを開く"

    /// Quick-talk start: the one existing mic path
    /// (TalkController.talk / aurea://talk). The
    /// guide sheet alone never starts a turn; a
    /// start button must call that path, and
    /// AureaQuickTalk.canStart gates it during
    /// emergency stop.
    static let quickTalkStartLabel = "今すぐ話す"
    static func quickTalkStartLine(
        emergencyStopped: Bool
    ) -> String {
        emergencyStopped
            ? AureaQuickTalk.emergencyBlockedMessage
            : "マイクでそのまま話せます。"
    }
}
