// Multiple accounts per connector (user order
// 2026-12-25): the same service can hold a second
// or third account, each with a name the user picks
// (仕事用 / 個人用 ...), one of them selected as
// the account to use. Only the service id and the
// user-chosen name are recorded on this device.
// Passwords and API keys are never stored here in
// plain text: keys are used only for the in-app
// connection check, and the vault sync holds
// ciphertext only. Real per-account wiring is
// preparing; the approval line names the account
// so accounts are never mixed up.
import Foundation

struct AureaConnectAccount: Identifiable, Equatable,
    Codable {
    var id: String
    var serviceID: String
    var name: String
}

enum AureaConnectAccounts {
    static let storageKey =
        "aurea.connect.accounts.v1"
    static let selectedKey =
        "aurea.connect.accounts.selected.v1"
    static let maxPerService = 5
    static let maxNameLength = 40

    static let title = "複数のアカウント"
    static let preparingPill = "準備中"
    static let lead =
        "同じサービスで2つ目・3つ目のアカウントを"
        + "追加して、名前を付けて切り替える形を"
        + "準備中です。ここではアカウント名だけを"
        + "このiPhoneに記録します。"
    static let nameFieldLabel =
        "アカウント名（例：仕事用）"
    static let workLabel = "仕事用"
    static let personalLabel = "個人用"
    static let addLabel = "アカウントを追加"
    static let useLabel = "これを使う"
    static let usingLabel = "使用中"
    static let removeLabel = "消す"
    static let emptyLabel =
        "まだありません。名前を入れて追加できます。"
    static let secretNotice =
        "パスワード・APIキーの平文保存はしません。"
        + "キーは接続確認だけに使い、保管庫は"
        + "暗号文だけを預かります。"
    static let approvalNote =
        "送信・削除・支払いの承認画面には、使う"
        + "アカウント名を出して取り違えを防ぎます。"

    /// Trimmed, length-capped account name, or nil
    /// when empty. Names only; never a secret.
    static func cleanName(_ raw: String) -> String? {
        let name = raw.trimmingCharacters(
            in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return nil }
        return String(name.prefix(maxNameLength))
    }

    static func accounts(
        _ all: [AureaConnectAccount],
        for serviceID: String
    ) -> [AureaConnectAccount] {
        all.filter { $0.serviceID == serviceID }
    }

    /// Adds an account unless the name is empty,
    /// already used for this service, or the
    /// per-service cap is reached.
    static func adding(
        _ all: [AureaConnectAccount],
        serviceID: String, name rawName: String,
        newID: String
    ) -> [AureaConnectAccount] {
        guard let name = cleanName(rawName)
        else { return all }
        let mine = accounts(all, for: serviceID)
        guard mine.count < maxPerService,
              !mine.contains(where: {
                  $0.name == name
              })
        else { return all }
        return all + [AureaConnectAccount(
            id: newID, serviceID: serviceID,
            name: name)]
    }

    static func removing(
        _ all: [AureaConnectAccount], id: String
    ) -> [AureaConnectAccount] {
        all.filter { $0.id != id }
    }

    /// The account chosen for a service: the stored
    /// selection when it still exists, otherwise
    /// the first account of that service.
    static func selected(
        _ all: [AureaConnectAccount],
        serviceID: String,
        selectedIDs: [String: String]
    ) -> AureaConnectAccount? {
        let mine = accounts(all, for: serviceID)
        if let id = selectedIDs[serviceID],
           let hit = mine.first(where: {
               $0.id == id
           }) {
            return hit
        }
        return mine.first
    }

    /// Approval-screen line naming the account, so
    /// send / delete / pay approvals cannot be
    /// mistaken for another account.
    static func approvalLine(
        serviceName: String,
        account: AureaConnectAccount?,
        action: String
    ) -> String {
        guard let account else {
            return "\(serviceName)で\(action)しますか？"
        }
        return "\(serviceName)（\(account.name)）"
            + "で\(action)しますか？"
    }

    static func encode(
        _ all: [AureaConnectAccount]
    ) -> String {
        guard let data = try? JSONEncoder()
            .encode(all),
              let text = String(
                data: data, encoding: .utf8)
        else { return "[]" }
        return text
    }

    static func decode(
        _ raw: String
    ) -> [AureaConnectAccount] {
        guard let data = raw.data(using: .utf8),
              let all = try? JSONDecoder().decode(
                [AureaConnectAccount].self,
                from: data)
        else { return [] }
        return all.filter {
            cleanName($0.name) != nil
                && !$0.serviceID.isEmpty
        }
    }

    static func encodeSelected(
        _ selectedIDs: [String: String]
    ) -> String {
        guard let data = try? JSONEncoder()
            .encode(selectedIDs),
              let text = String(
                data: data, encoding: .utf8)
        else { return "{}" }
        return text
    }

    static func decodeSelected(
        _ raw: String
    ) -> [String: String] {
        guard let data = raw.data(using: .utf8),
              let map = try? JSONDecoder().decode(
                [String: String].self, from: data)
        else { return [:] }
        return map
    }
}
