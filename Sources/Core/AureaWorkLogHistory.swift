// 作業ログ履歴 (2026-12-27 user proposal:
// 「AI dive Windowsで作業してるログ履歴を表示させる
// のはどう？」). One history screen over the real
// on-device records only:
//   - AureaWorkLog entries (memory / pin changes on
//     this iPhone) -> 完了
//   - AureaNoticeInbox (承認待ち / 完了 notices)
//   - AureaAgentFleet task queue (承認待ち / 実行中 /
//     待機中（準備中・未接続）/ 停止 / 完了 / 失敗),
//     each with its real device (iPhone / Android /
//     Windows PC / browser / cloud ...).
// No sample rows are ever invented. Windows (and any
// other machine) has no real connection yet, so its
// real log is shown as 準備中・未接続 until a verified
// connection exists; queued work for it is labelled
// 待機中（準備中・未接続）, never 実行中.
// Times are UTC only. Titles are secret-redacted
// before display (and fleet titles are redacted
// before storage). State stays on this device.
import Foundation

enum AureaWorkHistory {
    static let title = "作業ログ履歴"
    static let preparing = "準備中"
    static let note =
        "この端末に残っている実記録だけを表示します。"
        + "時刻はUTCです。Windowsなどの実端末は"
        + "未接続のため、その実ログは準備中・未接続です。"
        + "秘密情報は表示しません。"
    static let emptyMessage =
        "この状態の作業ログはまだありません。"
    static let localDevice = "iPhone"

    enum Status: String, CaseIterable, Equatable {
        case running, completed, failed
        case awaitingApproval = "awaiting_approval"
        case queuedPreparing = "queued_preparing"
        case stopped
        var label: String {
            switch self {
            case .running: return "実行中"
            case .completed: return "完了"
            case .failed: return "失敗"
            case .awaitingApproval: return "承認待ち"
            case .queuedPreparing:
                return "待機中（準備中・未接続）"
            case .stopped: return "停止"
            }
        }
    }

    /// Status filter chips, in display order.
    enum Filter: String, CaseIterable, Equatable {
        case all, running, completed, failed
        case awaitingApproval = "awaiting_approval"
        var label: String {
            switch self {
            case .all: return "全部"
            case .running: return "実行中"
            case .completed: return "完了"
            case .failed: return "失敗"
            case .awaitingApproval: return "承認待ち"
            }
        }
        func matches(_ status: Status) -> Bool {
            switch self {
            case .all: return true
            case .running: return status == .running
            case .completed: return status == .completed
            case .failed: return status == .failed
            case .awaitingApproval:
                return status == .awaitingApproval
            }
        }
    }

    struct Entry: Equatable, Identifiable {
        let id: String
        let status: Status
        let title: String
        /// Real device the work belongs to, e.g.
        /// iPhone / Android / Windows PC / Chrome.
        let device: String
        /// Agent name for fleet work, "" otherwise.
        let agent: String
        /// Epoch seconds; 0 = not recorded (old rows).
        let at: Double
    }

    private static func clean(_ text: String) -> String {
        String(AureaSecretRedactor.redact(text)
            .trimmingCharacters(
                in: .whitespacesAndNewlines)
            .prefix(160))
    }

    /// Merge the real records, newest first. Rows
    /// without a recorded time sort last.
    static func build(
        workLog: [AureaWorkLog.Entry],
        notices: [AureaNoticeInbox.Entry],
        fleet: AureaAgentFleet.Fleet
    ) -> [Entry] {
        var rows: [Entry] = []
        for (index, entry) in workLog.enumerated() {
            rows.append(Entry(
                id: "local-\(index)-\(entry.at)",
                status: .completed,
                title: clean(AureaWorkLog.label(entry)),
                device: localDevice, agent: "",
                at: entry.at))
        }
        for (index, notice) in notices.enumerated() {
            rows.append(Entry(
                id: "notice-\(index)-\(notice.at)",
                status: notice.kind == "approvalWaiting"
                    ? .awaitingApproval : .completed,
                title: clean(AureaNoticeInbox.label(notice)),
                device: localDevice, agent: "",
                at: notice.at))
        }
        for task in fleet.tasks {
            let machine = fleet.machine(task.machineId)
            let device: String
            if let machine {
                device = machine.label == machine.kind.label
                    ? machine.label
                    : machine.label
                        + "（" + machine.kind.label + "）"
            } else {
                device = "端末不明（準備中）"
            }
            let status: Status
            switch task.status {
            case .awaitingApproval:
                status = .awaitingApproval
            case .queuedPreparing:
                status = .queuedPreparing
            case .running: status = .running
            case .stopped: status = .stopped
            case .completed: status = .completed
            case .failed: status = .failed
            }
            rows.append(Entry(
                id: "fleet-" + task.id,
                status: status,
                title: clean(task.title),
                device: device,
                agent: fleet.agent(task.agentId)?.name ?? "",
                at: task.updatedAt ?? task.createdAt ?? 0))
        }
        return rows.sorted {
            if $0.at != $1.at { return $0.at > $1.at }
            return $0.id > $1.id
        }
    }

    static func filtered(
        _ entries: [Entry], _ filter: Filter
    ) -> [Entry] {
        entries.filter { filter.matches($0.status) }
    }

    /// (filter, real count) for every chip.
    static func counts(
        _ entries: [Entry]
    ) -> [(filter: Filter, count: Int)] {
        Filter.allCases.map { filter in
            (filter, filtered(entries, filter).count)
        }
    }

    /// UTC only; never a local-time rendering.
    static func utcText(_ at: Double) -> String {
        guard at > 0 else { return "時刻不明（UTC）" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.string(
            from: Date(timeIntervalSince1970: at)) + " UTC"
    }

    /// Honest Windows line: while no Windows machine
    /// has a verified connection, its real log cannot
    /// be shown and must say so. Nil once one is
    /// really online (its tasks then appear as rows).
    static func windowsNotice(
        _ fleet: AureaAgentFleet.Fleet
    ) -> String? {
        let windows = fleet.machines.filter {
            $0.kind == .windowsPc
        }
        if windows.isEmpty {
            return "Windowsの実ログ：準備中・未接続"
                + "（Windows端末はまだ登録されていません）。"
        }
        if windows.contains(where: { $0.online }) {
            return nil
        }
        return "Windowsの実ログ：準備中・未接続"
            + "（登録\(windows.count)台、実接続後に"
            + "ここへ表示します）。"
    }

    /// One display line per row (also used by tests):
    /// 状態 / 内容 / 端末 / 時刻（UTC）.
    static func line(_ entry: Entry) -> String {
        var text = "【" + entry.status.label + "】"
            + entry.title
            + "（端末：" + entry.device
        if !entry.agent.isEmpty {
            text += " / " + entry.agent
        }
        return text + "） " + utcText(entry.at)
    }
}
