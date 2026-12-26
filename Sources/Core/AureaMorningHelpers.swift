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
            items.map {
                $0.split(whereSeparator: \.isWhitespace)
                    .joined(separator: " ")
            }.filter { !$0.isEmpty }
                .map {
                    $0.count > 80
                        ? String($0.prefix(80)) + "…"
                        : $0
                }
                .prefix(10).map { $0 }
        }
        let plans = input.plans.map(clean)
        let todos = input.todos.map(clean)
        let weather = input.weather?
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
        return [
            plans == nil
                ? "今日の予定：準備中（未接続）"
                : plans!.isEmpty
                    ? "今日の予定：0件"
                    : "今日の予定："
                        + plans!.joined(separator: "／"),
            (weather?.isEmpty ?? true)
                ? "天気：準備中（未接続）"
                : "天気：" + String(weather!.prefix(80)),
            input.unreadMail == nil
                ? "未読メール：準備中（未接続）"
                : input.unreadMail! < 0
                    ? "未読メール：準備中（状態未確認）"
                    : "未読メール：\(input.unreadMail!)件",
            todos != nil && !todos!.isEmpty
                ? "やること："
                    + todos!.joined(separator: "／")
                : todos != nil
                    ? "やること：0件"
                    : input.openTasks != nil
                        ? "やること：未完了"
                            + "\(max(0, input.openTasks!))件"
                            + "（端末内の予定・タスク）"
                        : "やること：準備中（未接続）",
            input.noticesUnread == nil
                ? "お知らせ未読：準備中（未接続）"
                : input.noticesUnread! < 0
                    ? "お知らせ未読：準備中（状態未確認）"
                    : "お知らせ未読："
                        + "\(input.noticesUnread!)件（端末内）",
            input.approvalWaiting == nil
                ? "承認待ち：準備中（未接続）"
                : input.approvalWaiting! < 0
                    ? "承認待ち：準備中（状態未確認）"
                    : "承認待ち：\(input.approvalWaiting!)件",
        ]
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
