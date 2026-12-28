import Foundation

// Build 121: app wiring for the login-gated storage
// APIs that went live on the Portal on 2026-12-27
// (agentInbox / agentNotifications / schedule).
// Storage only: saving never starts execution, and
// the schedule runner is still not connected, so all
// three menu items stay 準備中 until a signed-in
// real-device E2E passes. Pure logic here (Core);
// the network calls live in AureaServerClient and
// the screen section in AureaPhoneBackendSection.
enum AureaPhoneBackend {
    enum Kind: String, CaseIterable {
        case inbox = "agent-inbox"
        case notifications = "agent-notifications"
        case schedule = "agent-schedule"
        case relay = "phone-pc-relay"

        var states: [String] {
            switch self {
            case .inbox:
                return ["waiting_user", "working",
                        "done", "stopped"]
            case .notifications:
                return ["unread", "read"]
            case .schedule:
                return ["planned", "paused", "done"]
            case .relay:
                return ["queued", "waiting_approval",
                        "approved", "rejected", "running",
                        "done", "stopped"]
            }
        }

        var sectionTitle: String {
            switch self {
            case .inbox: return "保存済みの入力待ち・承認"
            case .notifications: return "保存済みの通知"
            case .schedule: return "保存済みの予定・見張り計画"
            case .relay: return "PCへの作業・承認（遠隔）"
            }
        }

        var addLabel: String {
            switch self {
            case .inbox: return "入力待ちを保存する"
            case .notifications: return "通知を保存する"
            case .schedule: return "予定・見張り計画を保存する"
            case .relay: return "PCへの作業を保存する"
            }
        }
    }

    static let base = "https://aureaswap.com"
    static let consentLabel =
        "保存に同意します（ログイン中の自分の分だけ保存され、"
        + "秘密情報は伏せてから保存されます）"
    static let preparingNote =
        "保存先は用意できています。ログインして保存・一覧・削除が"
        + "実機で確認できるまで準備中です。"
        + "保存しても実行は始まりません。"
    static let signedOutLine =
        "ログインすると、自分の分だけ表示されます。"

    struct Item: Equatable, Identifiable {
        var createdAt: String
        var title: String
        var body: String
        var state: String
        var dueAt: String
        var id: String {
            createdAt + "|" + title + "|" + state
        }
    }

    static func stateLabel(_ state: String) -> String {
        switch state {
        case "waiting_user": return "あなたの入力待ち"
        case "working": return "作業中"
        case "done": return "終わり"
        case "stopped": return "停止中"
        case "unread": return "未読"
        case "read": return "既読"
        case "planned": return "予定"
        case "paused": return "一時停止"
        case "queued": return "順番待ち"
        case "waiting_approval": return "承認待ち"
        case "approved": return "許可済み"
        case "rejected": return "許可しない"
        case "running": return "実行中"
        default: return state
        }
    }

    /// Parse the /list response. Anything malformed is
    /// dropped, never invented.
    static func items(from json: [String: Any]) -> [Item] {
        guard let rows = json["items"] as? [[String: Any]]
        else { return [] }
        return rows.compactMap { row in
            guard let title = row["title"] as? String,
                  !title.isEmpty else { return nil }
            return Item(
                createdAt: row["created_at"] as? String ?? "",
                title: title,
                body: row["body"] as? String ?? "",
                state: row["state"] as? String ?? "",
                dueAt: row["due_at"] as? String ?? "")
        }
    }

    /// nil when the response is a success.
    static func errorLine(_ json: [String: Any]) -> String? {
        if json["ok"] as? Bool == true { return nil }
        switch json["error"] as? String ?? "" {
        case "not_signed_in": return signedOutLine
        case "consent_required":
            return "保存には同意のチェックが必要です。"
        case "invalid_input":
            return "タイトルを入れてください。"
        case "invalid_due_at":
            return "日時の形が正しくありません。"
        case "rate_limited":
            return "少し待ってからもう一度試してください。"
        case "not_found":
            return "その項目は見つかりませんでした。"
        case "network":
            return "接続できませんでした。通信を確認してください。"
        default:
            return "今は使えません。少し待ってから試してください。"
        }
    }

    /// Save body. Consent is explicit; title/body are
    /// redacted on-device too (the server redacts again
    /// before storage). nil when consent is off or the
    /// title is empty, so the UI cannot send by accident.
    static func saveBody(kind: Kind, title: String,
                         body: String, consent: Bool)
        -> [String: Any]? {
        let cleanTitle = String(
            AureaSecretRedactor.redact(
                title.trimmingCharacters(
                    in: .whitespacesAndNewlines))
                .prefix(300))
        guard consent, !cleanTitle.isEmpty else { return nil }
        let cleanBody = String(
            AureaSecretRedactor.redact(
                body.trimmingCharacters(
                    in: .whitespacesAndNewlines))
                .prefix(4000))
        return ["consent": true, "title": cleanTitle,
                "body": cleanBody,
                "state": kind.states[0]]
    }

    // The list response carries no receipt, so delete
    // is only possible for items saved from this
    // device: receipts are kept on-device, keyed by
    // kind + title. Receipts are not secrets to show;
    // they are never displayed or sent anywhere else.
    static func receiptKey(kind: Kind, title: String)
        -> String {
        kind.rawValue + "|" + title
    }

    static func encodeReceipts(
        _ receipts: [String: String]) -> Data {
        (try? JSONSerialization.data(
            withJSONObject: receipts)) ?? Data()
    }

    static func decodeReceipts(_ data: Data?)
        -> [String: String] {
        guard let data,
              let obj = try? JSONSerialization
                  .jsonObject(with: data),
              let dict = obj as? [String: String]
        else { return [:] }
        return dict
    }
}
