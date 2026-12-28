// Real account feed for 通知一覧 / 入力待ち・承認 /
// 司令塔 / デバイス状態 (2026-12-27). Mirror of the
// Android RealAccountFeed: account notifications come
// from the SAME production RPC the web bell uses
// (notification_list / notification_mark_read /
// notification_mark_all_read, RLS-scoped), and device
// linkage state from the public production status
// endpoints. Signed-out / failed / not-loaded are
// explicit states, never a real zero. The session
// credential stays in the Keychain, is attached as a
// header here only, and is never logged or shown.
// Mark-read writes are refused during emergency stop.
import Foundation

enum AureaRealAccountFeed {
    struct RealNotification: Equatable, Identifiable {
        let id: String
        let kind: String
        let title: String
        let body: String
        let link: String
        let read: Bool
        let createdAt: String
    }

    enum FeedState: Equatable {
        case notLoaded
        case loading
        case notSignedIn
        case failed(Int)
        case loaded(unread: Int, items: [RealNotification])
    }

    static func parseNotificationList(
        _ json: [String: Any]
    ) -> FeedState? {
        let status = (json["http_status"] as? NSNumber)?
            .intValue ?? 0
        if (json["message"] as? String) == "not_signed_in"
            || status == 401 {
            return .notSignedIn
        }
        guard (200...299).contains(status),
              let rows = json["items"] as? [[String: Any]]
        else { return nil }
        var items: [RealNotification] = []
        for row in rows {
            guard let id = row["id"] as? String,
                  !id.isEmpty else { continue }
            items.append(RealNotification(
                id: id,
                kind: String(
                    (row["kind"] as? String ?? "").prefix(40)),
                title: String(
                    (row["title"] as? String ?? "").prefix(200)),
                body: String(
                    (row["body"] as? String ?? "").prefix(500)),
                link: String(
                    (row["link"] as? String ?? "").prefix(500)),
                read: row["read"] as? Bool ?? false,
                createdAt: String(
                    (row["created_at"] as? String ?? "")
                        .prefix(40))))
        }
        let unread = (json["unread"] as? NSNumber)?.intValue
            ?? items.filter { !$0.read }.count
        return .loaded(unread: max(0, unread), items: items)
    }

    static func feedLine(_ state: FeedState) -> String {
        switch state {
        case .notLoaded:
            return "実通知はまだ読み込んでいません。"
        case .loading:
            return "実通知を読み込んでいます…"
        case .notSignedIn:
            return "ログインすると、あなた宛の実通知が"
                + "ここに出ます（未ログインのため"
                + "件数は表示しません）。"
        case .failed(let status):
            return "実通知を読み込めませんでした"
                + "（通信状態 \(status)）。"
                + "件数は表示しません。"
        case .loaded(let unread, let items):
            return "実通知 \(items.count)件・"
                + "未読 \(unread)件（実数）"
        }
    }

    static func canWrite(
        signedIn: Bool, emergencyStopped: Bool
    ) -> Bool {
        signedIn && !emergencyStopped
    }

    struct DeviceLinkState: Equatable {
        var screenShareReceiverConnected: Bool? = nil
        var screenSharePreparing = true
        var crossDevicePlanLive: Bool? = nil
        var httpStatus = 0
    }

    static func parseScreenShareStatus(
        _ json: [String: Any]
    ) -> DeviceLinkState {
        let status = (json["http_status"] as? NSNumber)?
            .intValue ?? 0
        guard (200...299).contains(status) else {
            return DeviceLinkState(httpStatus: status)
        }
        return DeviceLinkState(
            screenShareReceiverConnected:
                (json["server_reply"] as? String)
                    == "receiver_connected"
                && (json["receiver_configured"] as? Bool
                    ?? false),
            screenSharePreparing:
                json["preparing"] as? Bool ?? true,
            httpStatus: status)
    }

    static func parseTaskPlanStatus(
        _ json: [String: Any], base: DeviceLinkState
    ) -> DeviceLinkState {
        let status = (json["http_status"] as? NSNumber)?
            .intValue ?? 0
        guard (200...299).contains(status) else { return base }
        var next = base
        next.crossDevicePlanLive =
            (json["live"] as? Bool ?? false)
            && (json["status"] as? String) == "live"
        return next
    }

    static func deviceLine(
        _ state: DeviceLinkState?
    ) -> String {
        guard let state else {
            return "端末連動の状態はまだ確認していません。"
        }
        let share: String
        switch state.screenShareReceiverConnected {
        case .some(true):
            share = "画面共有の受け皿：接続済み"
                + (state.screenSharePreparing
                    ? "（実機確認待ち・準備中）" : "")
        case .some(false):
            share = "画面共有の受け皿：未接続（準備中）"
        case .none:
            share = "画面共有の受け皿：確認できませんでした"
                + "（通信状態 \(state.httpStatus)）"
        }
        let cross: String
        switch state.crossDevicePlanLive {
        case .some(true):
            cross = "端末をまたぐ計画：稼働中"
                + "（端末での実行は準備中）"
        case .some(false):
            cross = "端末をまたぐ計画：準備中"
        case .none:
            cross = "端末をまたぐ計画：未確認"
        }
        return share + "／" + cross
    }
}

struct AureaRealAccountFeedClient {
    var signedIn: Bool { AureaKeychain.signedIn }

    func loadNotifications() async
        -> AureaRealAccountFeed.FeedState {
        guard signedIn else { return .notSignedIn }
        let json = await rpc(
            "notification_list", ["p_limit": 30])
        return AureaRealAccountFeed
            .parseNotificationList(json)
            ?? .failed(
                (json["http_status"] as? NSNumber)?
                    .intValue ?? 0)
    }

    func markRead(
        id: String, emergencyStopped: Bool
    ) async -> Bool {
        guard AureaRealAccountFeed.canWrite(
                signedIn: signedIn,
                emergencyStopped: emergencyStopped),
              !id.isEmpty else { return false }
        let json = await rpc(
            "notification_mark_read", ["p_id": id])
        let status = (json["http_status"] as? NSNumber)?
            .intValue ?? 0
        return (200...299).contains(status)
    }

    func markAllRead(emergencyStopped: Bool) async -> Bool {
        guard AureaRealAccountFeed.canWrite(
                signedIn: signedIn,
                emergencyStopped: emergencyStopped)
        else { return false }
        let json = await rpc(
            "notification_mark_all_read", [:])
        let status = (json["http_status"] as? NSNumber)?
            .intValue ?? 0
        return (200...299).contains(status)
    }

    /// Public status endpoints; no credential attached.
    func loadDeviceLink() async
        -> AureaRealAccountFeed.DeviceLinkState {
        let share = await getPublic(
            "https://aureaswap.com/api/screen-share/status")
        let base = AureaRealAccountFeed
            .parseScreenShareStatus(share)
        let plan = await getPublic(
            "https://aureaswap.com/api/ai/v1/agent/task-plan")
        return AureaRealAccountFeed
            .parseTaskPlanStatus(plan, base: base)
    }

    private func rpc(
        _ name: String, _ body: [String: Any]
    ) async -> [String: Any] {
        await request(
            "\(AureaAccountClient.supabaseURL)"
                + "/rest/v1/rpc/\(name)",
            method: "POST", body: body,
            bearer: AureaKeychain.jwt, supabase: true)
    }

    private func getPublic(
        _ absolute: String
    ) async -> [String: Any] {
        await request(
            absolute, method: "GET", body: nil,
            bearer: nil, supabase: false)
    }

    private func request(
        _ absolute: String, method: String,
        body: [String: Any]?, bearer: String?,
        supabase: Bool
    ) async -> [String: Any] {
        guard let url = URL(string: absolute) else {
            return ["http_status": 0]
        }
        var req = URLRequest(url: url, timeoutInterval: 30)
        req.httpMethod = method
        if supabase {
            req.setValue(
                AureaAccountClient.anonKey,
                forHTTPHeaderField: "apikey")
            req.setValue(
                "Bearer \(bearer ?? AureaAccountClient.anonKey)",
                forHTTPHeaderField: "Authorization")
        }
        if let body {
            req.setValue(
                "application/json",
                forHTTPHeaderField: "Content-Type")
            req.httpBody = try? JSONSerialization.data(
                withJSONObject: body)
        }
        do {
            let (data, response) = try await URLSession
                .shared.data(for: req)
            let code = (response as? HTTPURLResponse)?
                .statusCode ?? 0
            var json = (try? JSONSerialization.jsonObject(
                with: data)) as? [String: Any] ?? [:]
            if json["http_status"] == nil {
                json["http_status"] = code
            }
            return json
        } catch {
            return ["http_status": 0]
        }
    }
}
