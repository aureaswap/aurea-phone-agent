// AUREA Dive build 103: AI service settings live
// inside the smartphone AI (user order 2026-12-24:
// settings are in the phone AI only; explanation
// pages stay, but no "set it up here" route to the
// web). This file is the pure logic for the unified
// in-app entrance: connectors, password vault and
// the LINE remote. The web is only a receiver API
// (status probe); no setting is done on a web page.
import Foundation

enum AureaServiceSettings {
    static let title = "AIサービス設定"
    static let menuLabel = "コネクター"
    static let lead =
        "連携・保管庫・LINEリモコンの設定は、"
        + "このスマホAIの中で行います。"
    static let connectorsTitle = "連携コネクタ"
    static let vaultTitle = "パスワード保管庫"
    static let lineTitle = "LINEリモコン"
    static let preparingHubTitle = "準備中の機能（25件）"
    static var preparingHubLine: String {
        "\(AureaPreparingHub.items.count)件すべて準備中・実機確認待ち"
    }

    /// Connector counts come from the catalog itself
    /// (resynced to production 2026-12-24:
    /// 25 available / 27 key / 50 preparing).
    static var connectorsLine: String {
        AureaConnectCatalog.countsLine
    }
    static let connectorsNotice =
        "接続・解除はこの画面の中で行います。"
        + "準備中の連携はまだ接続できません。"

    // MARK: - Password vault (on-device storage usable;
    // sync / autofill preparing, default OFF)

    static let vaultPreparingNotice =
        "端末内の保管はこの画面で使えます。"
        + "既定はすべてOFFで、保存は許可した時だけ、"
        + "保管はこのiPhoneの安全な保管庫のみです。"
        + "自動入力と端末間の同期は準備中です。"
    static let vaultAddLabel = "端末内に保管する"
    static let vaultMaxEntries = 100

    /// Pure validation for a manual vault entry. The secret
    /// itself is only checked for presence/length and is
    /// never echoed back in the reason.
    static func vaultEntryError(
        site: String, username: String, secret: String,
        currentCount: Int, emergencyStopped: Bool
    ) -> String? {
        if emergencyStopped {
            return "緊急停止中は保管できません。"
        }
        let s = site.trimmingCharacters(
            in: .whitespacesAndNewlines)
        if s.isEmpty || s.count > 200
            || s.contains(" ") {
            return "サイト名を入力してください（空白なし）。"
        }
        if username.count > 200 {
            return "IDが長すぎます。"
        }
        if secret.isEmpty || secret.count > 1000 {
            return "パスワードを入力してください。"
        }
        if currentCount >= vaultMaxEntries {
            return "保管は\(vaultMaxEntries)件までです。"
        }
        return nil
    }

    static func vaultCountLine(_ count: Int) -> String {
        "端末内に暗号化保管 \(count)件"
            + "・自動入力／同期は準備中"
    }
    static let vaultAutoSaveLabel = "自動保存を許可する"
    static let vaultAutoFillLabel = "自動入力を許可する"
    static let vaultSyncLabel = "端末間で同期する（準備中）"
    static let vaultEmergencyNotice =
        "緊急停止中は自動入力しません。"
        + "自動入力は保存したドメインと"
        + "完全一致した時だけです。"

    static let vaultAutoSaveKey =
        "aurea.vault.autoSave"
    static let vaultAutoFillKey =
        "aurea.vault.autoFill"

    /// Settings from stored flags. Sync stays OFF
    /// while preparing, whatever is stored.
    static func vaultSettings(
        autoSave: Bool, autoFill: Bool,
        emergencyStopped: Bool
    ) -> AureaVaultSettings {
        var s = AureaVaultSettings()
        s.autoSave = autoSave
        s.autoFill = autoFill
        s.syncEnabled = false
        s.emergencyStopped = emergencyStopped
        return s
    }

    static func vaultStatusLine(
        autoSave: Bool, autoFill: Bool
    ) -> String {
        if !autoSave && !autoFill {
            return "端末内保管は利用可能・自動系はすべてOFF"
        }
        var parts: [String] = []
        if autoSave { parts.append("自動保存ON") }
        if autoFill { parts.append("自動入力ON") }
        return parts.joined(separator: "／")
            + "（自動入力・同期は準備中）"
    }

    // MARK: - LINE remote (preparing)

    /// Receiver API only; the phone never sends the
    /// user to a web page to configure LINE.
    static let lineStatusURL =
        "https://aureaswap.com/api/line/status"
    static let linePreparingNotice =
        "LINEリモコンは準備中です。"
        + "公式アカウントの準備が終わるまで、"
        + "LINEからの操作は実行されません。"
        + "状態が変わる操作はスマホAIでの承認が必須で、"
        + "パスワードなどの秘密はLINEに送らないでください。"
    static let lineCheckLabel = "状態を確認する"

    // MARK: - LINEからメッセージ (2026-12-25:
    // official account @328hbcdw is live --
    // webhook verified, real message round trip
    // confirmed, status 200 configured/ready.
    // Execution from LINE stays preparing and
    // approval-required; the in-app toggle only
    // records this phone's on/off choice.)

    static let lineMenuTitle = "LINEからメッセージ"
    static let lineAccountId = "@328hbcdw"
    static let lineFriendURL =
        "https://line.me/R/ti/p/@328hbcdw"
    static let lineEnabledKey = "aurea.line.enabled"
    static let lineLead =
        "LINEの公式アカウント"
        + "「AUREA」（@328hbcdw）に"
        + "メッセージを送ると、"
        + "AUREA AIがその場で返事します。"
    static let lineHowTo =
        "1. 下のボタンで友だち追加する\n"
        + "2. LINEのトークで話しかける"
        + "（AIが返事します）\n"
        + "3. アプリとつなぐ時はLINEで"
        + "「連携」と送ってコードを入れる\n"
        + "4. 状態が変わる操作は、"
        + "このスマホAIでの承認が必須です"
    static let lineSafetyNotice =
        "パスワードなどの秘密は"
        + "LINEに送らないでください。"
        + "緊急停止中は実行されません。"
        + "LINEからの操作の実行は準備中で、"
        + "会話の返事は利用できます。"
    static let lineFriendLabel = "LINEで友だち追加する"
    static let lineCopyIdLabel = "IDをコピーする"
    static let lineEnableLabel = "LINE連携を有効にする"

    static func lineEnabledLine(_ enabled: Bool) -> String {
        enabled
            ? "このスマホでは有効です"
            : "このスマホでは無効です"
    }

    enum LineState: Equatable {
        case unknown
        case preparing
        case ready
        case unreachable

        var label: String {
            switch self {
            case .unknown: return "未確認"
            case .preparing: return "準備中"
            case .ready: return "AI返信は利用可能（実行は準備中）"
            case .unreachable: return "確認できませんでした"
            }
        }
    }

    /// Parse the receiver status JSON. Execution is
    /// preparing until the server says otherwise;
    /// a 503 preparing answer is shown as-is.
    static func lineState(
        httpStatus: Int, body: Data?
    ) -> LineState {
        guard let body,
              let obj = try? JSONSerialization
                .jsonObject(with: body)
                as? [String: Any]
        else {
            return httpStatus == 503
                ? .preparing : .unreachable
        }
        let status = obj["status"] as? String ?? ""
        let configured = obj["configured"] as? Bool
            ?? false
        if status == "preparing" && !configured {
            return .preparing
        }
        if configured { return .ready }
        return status == "preparing"
            ? .preparing : .unreachable
    }
}
