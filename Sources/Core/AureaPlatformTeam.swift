// AUREA Dive build 106: プラットフォームチーム
// (preparing) -- the in-device receiver for
// "他社AIプラットフォームのエージェントチーム提供".
// The customer uses their OWN account/key (BYOK);
// AUREA builds and operates the team. No raw-API
// resale, no OAuth diversion, no duplicate accounts.
//
// Secret rule: a key the user types is stored ONLY
// in this device's Keychain vault
// (WhenUnlockedThisDeviceOnly). It is never sent to
// an AUREA server in plaintext, never logged, and
// never shown back (not even a suffix). Non-secret
// state (selected platform, approval flags) lives
// in UserDefaults. Team execution is preparing:
// nothing here calls a third-party API.
import Foundation

enum AureaPlatformTeam {
    static let title = "プラットフォームチーム"
    static let pill = "準備中"
    static let note =
        "ご自身の他社AIアカウント／キー（BYOK）で、"
        + "AUREAがエージェントチームを構築・"
        + "運用代行する形の受け皿です。設定・操作は"
        + "このスマホAIの中で行い、Webは説明のみです。"
    static let keyNote =
        "キーはこのiPhoneの安全な保管庫にだけ保管します。"
        + "AUREAのサーバーへ平文で送らず、表示も"
        + "しません。チーム実行は準備中のため、"
        + "まだ外部APIは呼びません。"
    static let prohibitedNote =
        "生APIの再販・他人のOAuth流用・複製アカウントは"
        + "しません。本人のアカウント／キーだけを"
        + "使います。"
    static let tierNote = "無料：BYOK・1チーム・基本機能・営業/調査/開発テンプレート・初回7日お試し。招待/毎日話す/学習貢献で2つ目プラットフォームと複数チーム解放（実記録判定）。高度な自動実行・定期実行・優先キューは有料。代理店顧客は無料範囲利用可。話すほど育ってクレジットが返る：学習貢献・毎日話す・招待で貯まった分は月ごと（UTC）に集計されクレジットとしてキャッシュバック（ポイント/AURも選択可、準備中）。無料でも基本は使え、有料プラン（Light $9/Standard $29/Pro $79/All-in $249）に入ると溜まったクレジットが使えるようになります。"
    static let teamPreparing =
        "チーム状態: 未構築（準備中）。構築・運用の"
        + "受付と実行は、準備が終わるまで開始しません。"

    struct Platform: Equatable, Identifiable {
        let id: String
        let label: String
    }

    static let platforms: [Platform] = [
        Platform(id: "openai",
                 label: "OpenAI（ChatGPT）"),
        Platform(id: "anthropic",
                 label: "Anthropic（Claude）"),
        Platform(id: "google",
                 label: "Google（Gemini）"),
        Platform(id: "xai", label: "xAI（Grok）"),
        Platform(id: "other",
                 label: "その他（OpenAI互換API）"),
    ]

    static func platform(_ id: String?) -> Platform {
        platforms.first { $0.id == id } ?? platforms[0]
    }

    /// Keychain vault entry name for a platform key.
    static func vaultSite(_ id: String) -> String {
        "platform-team:\(id)"
    }

    static func isPlatformSite(_ site: String) -> Bool {
        platforms.contains { vaultSite($0.id) == site }
    }

    static let selectedKey =
        "aurea.platformTeam.selected"
    static let approvalOffKey =
        "aurea.platformTeam.approvalOff"

    // MARK: - Approval gate (default ON)

    enum Approval: String, CaseIterable {
        case externalSend, billing, delete, sign

        var label: String {
            switch self {
            case .externalSend:
                return "外部へ送信する前"
            case .billing:
                return "課金が発生する前"
            case .delete:
                return "削除する前"
            case .sign:
                return "署名・契約する前"
            }
        }
    }

    static func approvalOff(_ raw: String?)
        -> Set<String>
    {
        Set((raw ?? "").split(separator: ",")
            .map { String($0) }
            .filter { id in
                Approval.allCases.contains {
                    $0.rawValue == id
                }
            })
    }

    static func encodeApprovalOff(
        _ off: Set<String>
    ) -> String {
        Approval.allCases.map(\.rawValue)
            .filter { off.contains($0) }
            .joined(separator: ",")
    }

    static func approvalOn(
        _ off: Set<String>, _ a: Approval
    ) -> Bool {
        !off.contains(a.rawValue)
    }

    static func approvalLine(
        _ off: Set<String>
    ) -> String {
        "承認ゲート: " + Approval.allCases.map {
            $0.label
                + (approvalOn(off, $0)
                    ? " 承認ON" : " 承認OFF")
        }.joined(separator: "／")
    }

    // MARK: - Key validation / state
    // (the key itself is never echoed)

    static func keyError(
        key: String, emergencyStopped: Bool
    ) -> String? {
        if emergencyStopped {
            return "緊急停止中は保管できません。"
                + "解除してからもう一度お試しください。"
        }
        if key.trimmingCharacters(
            in: .whitespacesAndNewlines).isEmpty {
            return "本人のキーを入力してください。"
        }
        if key.contains(where: { $0.isWhitespace }) {
            return "キーに空白が含まれています。"
                + "貼り付けを確認してください。"
        }
        if key.count < 8 {
            return "キーが短すぎます。"
        }
        if key.count > 500 {
            return "キーが長すぎます。"
        }
        return nil
    }

    static func keyStateLine(hasKey: Bool) -> String {
        hasKey
            ? "自分のキー: 保管済み（端末内のみ・表示しません）"
            : "自分のキー: 未保管"
    }

    static func statusLine(
        selectedId: String?, hasKey: Bool,
        emergencyStopped: Bool
    ) -> String {
        var s = "プラットフォーム: "
            + platform(selectedId).label
            + "\n" + keyStateLine(hasKey: hasKey)
            + "\n" + teamPreparing
        if emergencyStopped {
            s += "\n緊急停止中です。"
                + "チーム操作は止まっています。"
        }
        return s
    }

    /// Execution gate. Preparing until the
    /// server-side team build/operation is live;
    /// emergency stop always wins.
    static func canRunTeam(
        emergencyStopped: Bool
    ) -> Bool {
        false
    }

    static func runBlockedText(
        emergencyStopped: Bool
    ) -> String {
        emergencyStopped
            ? "緊急停止中のため実行しません。"
            : "チーム実行は準備中です。まだ開始しません。"
    }
}
