// AUREA Dive build 97: shared space wired to the live
// agent-network backend (POST /api/agent-network,
// enabled:true measured 2026-12-24; two-account E2E
// 18/18 on the web side). Invite code -> the other
// person approves -> connected. Proposals need the
// sender's explicit approval flag plus the recipient's
// decision; the server filters the payload by the
// sender's sharing scope and refuses secrets. Pure
// logic only; the network call lives in
// AureaServerClient.agentNetwork.
import Foundation

enum AureaAgentNetwork {
    static let menuLabel = "みんなで共有"
    static let liveNotice =
        "相手のAUREAとの実接続が使えます。"
        + "招待コードを作って相手に渡し、相手が承認すると接続されます。"
        + "提案は、あなたが同意して送った時だけ相手へ届き、"
        + "相手の承認で決まります。"
    static let signInNotice =
        "共同共有にはログインが必要です。"
        + "プロフィールからサインインしてからもう一度どうぞ。"
    static let purpose = "予定の調整"

    /// Server scope names for the on-device scope choice.
    static func serverScope(
        _ scope: AureaSharedScope
    ) -> String {
        switch scope {
        case .freeTimeOnly: return "freebusy"
        case .titlesOnly: return "titles"
        case .details: return "details"
        }
    }

    static func scopeLabel(_ serverScope: String) -> String {
        switch serverScope {
        case "titles": return "予定の題名まで"
        case "details": return "詳細まで"
        default: return "空き時間だけ"
        }
    }

    /// A proposal may be sent only when signed in, a
    /// connection is active, the user consented, the
    /// text is non-empty and secret-free, and the
    /// emergency stop is not engaged.
    static func canSend(
        signedIn: Bool, connectionId: String?,
        text: String, consented: Bool,
        emergencyStopped: Bool
    ) -> Bool {
        signedIn
            && !(connectionId ?? "").isEmpty
            && consented
            && !text.trimmingCharacters(
                in: .whitespacesAndNewlines).isEmpty
            && !AureaSharedSpace.containsSecret(text)
            && !emergencyStopped
    }

    static func inviteCreateBody(
        scope: AureaSharedScope
    ) -> [String: Any] {
        ["action": "invite_create",
         "scope": serverScope(scope)]
    }

    static func inviteRedeemBody(
        code: String
    ) -> [String: Any]? {
        let trimmed = code.trimmingCharacters(
            in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= 32
        else { return nil }
        return ["action": "invite_redeem",
                "code": trimmed]
    }

    /// sender_approved is the consent the user just gave
    /// in the sheet; the server refuses without it and
    /// filters title/notes by the connection scope.
    static func proposalBody(
        connectionId: String, text: String
    ) -> [String: Any] {
        let trimmed = String(text.trimmingCharacters(
            in: .whitespacesAndNewlines).prefix(120))
        return ["action": "proposal_send",
                "connection_id": connectionId,
                "purpose": purpose,
                "title": trimmed,
                "notes": trimmed,
                "sender_approved": true]
    }

    static func errorText(_ error: String) -> String {
        switch error {
        case "not_signed_in":
            return signInNotice
        case "agent_network_preparing":
            return "実接続はまだ準備中です。相手へは届きません。"
        case "paused":
            return "緊急停止中です。解除するまで送れません。"
        case "recipient_paused":
            return "相手が緊急停止中のため送れません。"
        case "secret_not_allowed":
            return "パスワード・支払い情報などは渡せません。"
                + "その部分を消してください。"
        case "invite_invalid":
            return "招待コードが無効か、期限切れです。"
        case "invite_self":
            return "自分の招待コードは使えません。"
        case "already_connected":
            return "すでに接続済みです。"
        case "approval_required":
            return "渡す内容の確認・同意が必要です。"
        case "network":
            return "通信できませんでした。もう一度どうぞ。"
        default:
            return "できませんでした。もう一度どうぞ。"
        }
    }

    struct Connection: Equatable, Identifiable {
        let id: String
        let otherLabel: String
        let myScope: String
    }

    struct Proposal: Equatable, Identifiable {
        let id: String
        let purpose: String
        let shown: String
        let received: Bool
    }

    struct Mine: Equatable {
        let paused: Bool
        let connections: [Connection]
        let received: [Proposal]
        let sentPending: [Proposal]
    }

    /// Parse the `mine` reply. Only active connections
    /// and pending proposals are shown; anything
    /// malformed is dropped, never invented.
    static func parseMine(
        _ reply: [String: Any]
    ) -> Mine? {
        guard reply["ok"] as? Bool == true else {
            return nil
        }
        let connections = (
            reply["connections"] as? [[String: Any]] ?? []
        ).compactMap { row -> Connection? in
            guard row["status"] as? String == "active",
                  let id = row["id"] as? String,
                  !id.isEmpty else { return nil }
            return Connection(
                id: id,
                otherLabel: row["other_label"]
                    as? String ?? "相手",
                myScope: row["my_scope"]
                    as? String ?? "freebusy")
        }
        var received: [Proposal] = []
        var sent: [Proposal] = []
        for row in reply["proposals"]
            as? [[String: Any]] ?? [] {
            guard row["status"] as? String == "pending",
                  let id = row["id"] as? String,
                  !id.isEmpty else { continue }
            let payload = row["payload"]
                as? [String: Any] ?? [:]
            let shown = (payload["title"] as? String)
                ?? (payload["notes"] as? String)
                ?? "空き時間の候補"
            let proposal = Proposal(
                id: id,
                purpose: row["purpose"] as? String
                    ?? purpose,
                shown: AureaSecretRedactor.redact(shown),
                received: row["direction"]
                    as? String == "received")
            if proposal.received {
                received.append(proposal)
            } else {
                sent.append(proposal)
            }
        }
        return Mine(
            paused: reply["paused"] as? Bool ?? false,
            connections: connections,
            received: received,
            sentPending: sent)
    }
}
