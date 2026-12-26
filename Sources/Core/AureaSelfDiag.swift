// 自己診断＋その場修復＋実行中追加指示
// (2026-12-26, 準備中, Android SelfDiag parity).
// Pure logic: caller probes real state; unknown
// stays unknown. Fixes split auto vs user-tap.
// Mid-run instructions queue to the next boundary.
import Foundation

enum AureaSelfDiag {
    static let title = "自己診断（準備中）"

    enum State: Equatable {
        case ok, needsFix, unknown, stopped
    }

    struct Check: Equatable {
        var id: String
        var label: String
        var state: State
        var detail: String
        var fixId: String? = nil
        var fixLabel: String? = nil
        var userTap: Bool = false
    }

    struct Probe {
        var online: Bool? = nil
        var notifications: Bool? = nil
        var microphone: Bool? = nil
        var camera: Bool? = nil
        var location: Bool? = nil
        var calendar: Bool? = nil
        var screenSharing: Bool? = nil
        var signedIn: Bool? = nil
        var emergencyStop: Bool = false
    }

    private static func perm(
        _ id: String, _ label: String,
        _ granted: Bool?, _ fixId: String,
        _ fixLabel: String) -> Check {
        switch granted {
        case .some(true):
            return Check(id: id, label: label,
                         state: .ok, detail: "許可済み")
        case .some(false):
            return Check(id: id, label: label,
                         state: .needsFix, detail: "未許可",
                         fixId: fixId, fixLabel: fixLabel,
                         userTap: true)
        case .none:
            return Check(id: id, label: label,
                         state: .unknown, detail: "未確認")
        }
    }

    static func diagnose(_ p: Probe) -> [Check] {
        var out: [Check] = []
        out.append(p.emergencyStop
            ? Check(id: "stop", label: "緊急停止",
                    state: .stopped,
                    detail: "緊急停止中（操作は止まっています）",
                    fixId: "releaseStop",
                    fixLabel: "緊急停止を解除する",
                    userTap: true)
            : Check(id: "stop", label: "緊急停止",
                    state: .ok, detail: "解除中"))
        switch p.online {
        case .some(true):
            out.append(Check(id: "net", label: "接続",
                             state: .ok,
                             detail: "オンライン"))
        case .some(false):
            out.append(Check(
                id: "net", label: "接続",
                state: .needsFix,
                detail: "オフライン（端末内の作業だけできます）",
                fixId: "openNetwork",
                fixLabel: "接続設定を開く", userTap: true))
        case .none:
            out.append(Check(id: "net", label: "接続",
                             state: .unknown,
                             detail: "未確認"))
        }
        out.append(perm("notify", "通知", p.notifications,
                        "openSettings", "通知の許可を開く"))
        out.append(perm("mic", "マイク", p.microphone,
                        "openSettings", "マイクの許可を開く"))
        out.append(perm("camera", "カメラ", p.camera,
                        "openSettings", "カメラの許可を開く"))
        out.append(perm("location", "位置情報", p.location,
                        "openSettings",
                        "位置情報の許可を開く"))
        out.append(perm("calendar", "カレンダー",
                        p.calendar, "openSettings",
                        "カレンダーの許可を開く"))
        switch p.screenSharing {
        case .some(true):
            out.append(Check(id: "share", label: "画面共有",
                             state: .ok, detail: "共有中",
                             fixId: "stopShare",
                             fixLabel: "画面共有を止める"))
        case .some(false):
            out.append(Check(id: "share", label: "画面共有",
                             state: .ok, detail: "停止中"))
        case .none:
            out.append(Check(id: "share", label: "画面共有",
                             state: .unknown,
                             detail: "未確認"))
        }
        switch p.signedIn {
        case .some(true):
            out.append(Check(id: "account",
                             label: "ログイン", state: .ok,
                             detail: "ログイン済み"))
        case .some(false):
            out.append(Check(
                id: "account", label: "ログイン",
                state: .needsFix,
                detail: "未ログイン（実データの一部が出ません）",
                fixId: "openSignIn",
                fixLabel: "ログインの欄を開く",
                userTap: true))
        case .none:
            out.append(Check(id: "account",
                             label: "ログイン",
                             state: .unknown,
                             detail: "未確認"))
        }
        return out
    }

    static func summaryLine(_ checks: [Check]) -> String {
        let ok = checks.filter { $0.state == .ok }.count
        let fix = checks.filter {
            $0.state == .needsFix || $0.state == .stopped
        }.count
        let unknown = checks.filter {
            $0.state == .unknown
        }.count
        return "自己診断：正常 \(ok)／要対応 \(fix)"
            + "／未確認 \(unknown)（全\(checks.count)件・準備中）"
    }

    static func reportLines(_ checks: [Check]) -> [String] {
        [summaryLine(checks)] + checks.map { c in
            let mark: String
            switch c.state {
            case .ok: mark = "○"
            case .needsFix: mark = "△"
            case .unknown: mark = "？"
            case .stopped: mark = "■"
            }
            var fix = ""
            if let label = c.fixLabel, c.state != .ok {
                fix = " → " + label + (c.userTap
                    ? "（あなたのタップが必要）"
                    : "（その場で直せます）")
            }
            return "\(mark) \(c.label)：\(c.detail)\(fix)"
        }
    }

    struct Running: Equatable {
        var current: String?
        var remaining: [String]
        var queued: [String] = []
        var emergencyStop: Bool = false
    }

    static let maxQueued = 5

    static func queueInstruction(
        _ run: Running, _ text: String) -> Running? {
        let t = text.split(whereSeparator: {
            $0.isWhitespace
        }).joined(separator: " ")
        if t.isEmpty || run.emergencyStop { return nil }
        if t == run.current || run.queued.contains(t)
            || run.remaining.contains(t) { return nil }
        if run.queued.count >= maxQueued { return nil }
        var next = run
        next.queued.append(String(t.prefix(200)))
        return next
    }

    static func advance(_ run: Running) -> Running {
        if run.emergencyStop { return run }
        let next = run.queued + run.remaining
        return Running(
            current: next.first,
            remaining: Array(next.dropFirst()),
            queued: [], emergencyStop: false)
    }

    static func queuedLine(_ run: Running) -> String {
        if run.queued.isEmpty { return "追加指示：なし" }
        return "追加指示：\(run.queued.count)"
            + "件を次の手順から反映します（"
            + run.queued.joined(separator: "／") + "）"
    }
}
