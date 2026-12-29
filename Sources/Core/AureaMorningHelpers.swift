// 朝のまとめ等12件 (2026-12-26, Android
// MorningHelpers parity). Every helper stays 準備中
// until its real data source is connected AND verified
// on a real device with a real account. The morning
// lines only render inputs the caller actually
// supplied; a missing source renders as 準備中, never
// as an invented plan, weather, mail count or to-do.
import Foundation

enum AureaMorningHelpers {
    struct Helper: Equatable {
        let id: String
        let label: String
        let dataSource: String
        var preparing: Bool = true
    }

    static let helpers: [Helper] = [
        Helper(id: "morning_summary", label: "朝のまとめ",
               dataSource: "calendar+weather+mail+todo"),
        Helper(id: "remembers", label: "覚えていてくれる",
               dataSource: "memory_import"),
        Helper(id: "family_shared", label: "家族と共有",
               dataSource: "friends"),
        Helper(id: "place_remind",
               label: "場所で思い出させる",
               dataSource: "location"),
        Helper(id: "photo_organize",
               label: "写真から整理",
               dataSource: "attach_read"),
        Helper(id: "voice_memo_todo",
               label: "音声メモをやることへ",
               dataSource: "voice_memo"),
        Helper(id: "meeting_notes", label: "会議メモ",
               dataSource: "voice_memo"),
        Helper(id: "trip_summary", label: "旅行のまとめ",
               dataSource: "calendar"),
        Helper(id: "subscription_watch",
               label: "定期購入の見守り",
               dataSource: "connectors"),
        Helper(id: "mail_drafts", label: "メール返信案",
               dataSource: "connectors"),
        Helper(id: "plan_clash",
               label: "予定の重なり直し",
               dataSource: "calendar"),
        Helper(id: "emergency_contact",
               label: "緊急の連絡",
               dataSource: "friends+location"),
    ]

    /// Real inputs only; nil = source not connected.
    /// noticesUnread / approvalWaiting are real
    /// on-device values wired in AureaAllInOneView;
    /// plans, weather and mail stay unconnected.
    struct MorningInput {
        var plans: [String]? = nil
        var weather: String? = nil
        var unreadMail: Int? = nil
        var todos: [String]? = nil
        var openTasks: Int? = nil
        var noticesUnread: Int? = nil
        var approvalWaiting: Int? = nil
    }

    /// plans is today's real calendar list, or nil
    /// while calendar access is not granted (準備中).
    static func localInput(noticesUnread: Int,
                           approvalWaiting: Int,
                           plans: [String]? = nil)
        -> MorningInput {
        MorningInput(
            plans: plans,
            noticesUnread: max(0, noticesUnread),
            approvalWaiting: max(0, approvalWaiting))
    }

    static func catalogLines() -> [String] {
        helpers.map {
            $0.label + "（準備中・接続先: "
                + $0.dataSource + "）"
        }
    }

    static func morningLines(_ input: MorningInput)
        -> [String] {
        func clean(_ items: [String]) -> [String] {
            var out: [String] = []
            for item in items {
                let parts: [Substring] =
                    item.split(whereSeparator: \.isWhitespace)
                let joined: String =
                    parts.joined(separator: " ")
                if joined.isEmpty { continue }
                if joined.count > 80 {
                    out.append(String(joined.prefix(80)) + "…")
                } else {
                    out.append(joined)
                }
                if out.count >= 10 { break }
            }
            return out
        }
        let plans = input.plans.map(clean)
        let todos = input.todos.map(clean)
        let weather = input.weather?
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
        let plansLine: String
        if let plans {
            plansLine = plans.isEmpty
                ? "今日の予定：0件"
                : "今日の予定：" + plans.joined(separator: "／")
        } else {
            plansLine = "今日の予定：準備中（未接続）"
        }
        let weatherLine: String
        if let weather, !weather.isEmpty {
            weatherLine = "天気：" + String(weather.prefix(80))
        } else {
            weatherLine = "天気：準備中（未接続）"
        }
        let mailLine: String
        if let unreadMail = input.unreadMail {
            mailLine = unreadMail < 0
                ? "未読メール：準備中（状態未確認）"
                : "未読メール：" + String(unreadMail) + "件"
        } else {
            mailLine = "未読メール：準備中（未接続）"
        }
        let todosLine: String
        if let todos, !todos.isEmpty {
            todosLine = "やること：" + todos.joined(separator: "／")
        } else if todos != nil {
            todosLine = "やること：0件"
        } else if let openTasks = input.openTasks {
            todosLine = "やること：未完了"
                + String(max(0, openTasks)) + "件"
                + "（端末内の予定・タスク）"
        } else {
            todosLine = "やること：準備中（未接続）"
        }
        let noticesLine: String
        if let noticesUnread = input.noticesUnread {
            noticesLine = noticesUnread < 0
                ? "お知らせ未読：準備中（状態未確認）"
                : "お知らせ未読：" + String(noticesUnread) + "件（端末内）"
        } else {
            noticesLine = "お知らせ未読：準備中（未接続）"
        }
        let approvalLine: String
        if let approvalWaiting = input.approvalWaiting {
            approvalLine = approvalWaiting < 0
                ? "承認待ち：準備中（状態未確認）"
                : "承認待ち：" + String(approvalWaiting) + "件"
        } else {
            approvalLine = "承認待ち：準備中（未接続）"
        }
        return [plansLine, weatherLine, mailLine,
                todosLine, noticesLine, approvalLine]
    }

    static func connectedCount(_ input: MorningInput)
        -> Int {
        [
            input.plans != nil,
            !(input.weather?
                .trimmingCharacters(
                    in: .whitespaces).isEmpty ?? true),
            input.unreadMail != nil
                && input.unreadMail! >= 0,
            input.todos != nil || input.openTasks != nil,
            input.noticesUnread != nil
                && input.noticesUnread! >= 0,
            input.approvalWaiting != nil
                && input.approvalWaiting! >= 0,
        ].filter { $0 }.count
    }

    static func statusLine(_ input: MorningInput)
        -> String {
        "朝のまとめ：準備中（実データ接続 "
            + "\(connectedCount(input))/6・実機確認待ち）"
    }
}
