// AUREA Dive build 76: finish the preparing items from
// the build 66 menu (2026-12-24). Pure logic only.
// - Voice memo: real on-device recording + on-device
//   transcription; the audio file is deleted right after
//   transcription and only the text stays, in this sheet,
//   until the user puts it in the composer or sends it.
// - Connect cards: the server cards are live; the sheet
//   opens the production entrance and keeps available /
//   preparing cards distinct (preparing stays disabled).
// - Shared space: wired to the live agent-network
//   backend in build 97 (see AureaAgentNetwork).
// - Phone-PC link: same-LAN pairing is real; status and
//   unpairing are shown honestly, execution to a real PC
//   is still unverified so preparing stays.
// - Affiliate: the own code is fetched for real after
//   sign-in, so its preparing label comes off.
import Foundation

enum AureaVoiceMemoReal {
    static let menuLabel = "音声メモを録る（端末内のみ）"
    static let maxSeconds = 120.0
    static let storageNotice =
        "録音と文字起こしはこのiPhoneの中だけで行います。"
        + "音声ファイルは文字起こしのあとすぐ消します。"
        + "残るのは文字だけです。外部へ送信しません。"
    static let permissionNotice =
        "マイクと音声認識の許可が必要です。"
        + "設定で許可してからもう一度どうぞ。"
    static let onDeviceUnavailableNotice =
        "このiPhoneでは端末内の文字起こしが使えないため、"
        + "録音しませんでした（外部へ音声を送りません）。"
    static let emptyTranscriptNotice =
        "うまく聞き取れませんでした。もう一度どうぞ。"

    /// Only on-device recognition may run. If the device
    /// cannot do it, recording must not start at all, so
    /// audio never leaves the phone for transcription.
    static func canStart(micGranted: Bool,
                         speechGranted: Bool,
                         onDeviceSupported: Bool) -> Bool {
        micGranted && speechGranted && onDeviceSupported
    }

    static func startBlockNotice(micGranted: Bool,
                                 speechGranted: Bool,
                                 onDeviceSupported: Bool)
        -> String {
        if !micGranted || !speechGranted {
            return permissionNotice
        }
        if !onDeviceSupported {
            return onDeviceUnavailableNotice
        }
        return ""
    }

    /// Transcript kept for the composer: trimmed, capped,
    /// blank becomes nil (nothing is inserted or sent).
    static func cleanedTranscript(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(
            in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return String(trimmed.prefix(1000))
    }

    /// List display is secret-redacted like history.
    static func displayLine(transcript: String,
                            seconds: Double) -> String {
        let shown = AureaSecretRedactor.redact(transcript)
        return "\(AureaChatUx.voiceMemoDurationLabel(seconds: seconds))・\(shown)"
    }

    static func shouldAutoStop(seconds: Double) -> Bool {
        seconds >= maxSeconds
    }

    // Build 100: transcripts survive relaunch, stored
    // on this iPhone only (secret-redacted, capped).
    // Audio is still deleted right after transcription.
    static let storageKey = "aurea.voiceMemoTranscripts"
    static let maxStored = 20
    static let storedNotice =
        "文字起こしはこのiPhoneの中だけに保存されます"
        + "（最大20件）。音声は保存しません。"

    struct StoredMemo: Equatable {
        var text: String
        var seconds: Double
    }

    static func encodeStored(
        _ memos: [StoredMemo]
    ) -> String {
        memos.suffix(maxStored).map {
            String(Int($0.seconds.rounded())) + "\t"
                + AureaSecretRedactor.redact($0.text)
                    .replacingOccurrences(
                        of: "\n", with: " ")
                    .replacingOccurrences(
                        of: "\t", with: " ")
        }.joined(separator: "\n")
    }

    static func decodeStored(
        _ raw: String?
    ) -> [StoredMemo] {
        guard let raw, !raw.isEmpty else { return [] }
        return raw.split(separator: "\n").compactMap {
            line in
            let parts = line.split(
                separator: "\t", maxSplits: 1)
            guard parts.count == 2,
                  let secs = Double(parts[0]),
                  !parts[1].isEmpty else { return nil }
            return StoredMemo(
                text: String(parts[1]), seconds: secs)
        }.suffix(maxStored).map { $0 }
    }
}

enum AureaConnectEntrance {
    static let menuLabel = "連携カード"
    /// Production entrance (100 connect cards live there;
    /// each card shows its own available / preparing
    /// state and preparing cards cannot be pressed).
    static let entranceURL =
        "https://aureaswap.com/ai-agent-workspace"
    static let entranceLabel = "連携カードの一覧を開く"
    static let stateNotice =
        "利用できる連携はそのまま進めます。"
        + "準備中の連携は押せません。"
        + "状態はサーバーの実際の状態で表示します。"
}

enum AureaSharedSpaceFinish {
    static let menuLabel = "共同共有"
    static let secretExclusionNotice =
        "パスワード・カード番号・支払い情報・秘密鍵は"
        + "共有範囲に入りません。書かれていたら記録しません。"
    static let consentLabel =
        "内容と共有範囲を確認して同意する"
    static let revokeLabel = "取り消す"
    static let maxProposals = 20

    static func scopeExplanation(
        _ scope: AureaSharedScope) -> String {
        switch scope {
        case .freeTimeOnly:
            return "空いている時間帯だけを伝えます。"
                + "予定の名前や内容は伝えません。"
        case .titlesOnly:
            return "予定の名前だけを伝えます。"
                + "場所やメモは伝えません。"
        case .details:
            return "予定の名前・場所・メモまで伝えます。"
                + "秘密情報はどの範囲でも伝えません。"
        }
    }

    struct Proposal: Equatable {
        let text: String
        let scope: AureaSharedScope
    }

    /// Record a consented, secret-free proposal on this
    /// phone only. Returns nil when it must not record.
    static func recording(_ proposals: [Proposal],
                          text: String,
                          scope: AureaSharedScope,
                          consented: Bool) -> [Proposal]? {
        let trimmed = text.trimmingCharacters(
            in: .whitespacesAndNewlines)
        guard consented, !trimmed.isEmpty,
              !AureaSharedSpace.containsSecret(trimmed)
        else { return nil }
        var next = proposals + [Proposal(
            text: String(trimmed.prefix(300)), scope: scope)]
        if next.count > maxProposals {
            next.removeFirst(next.count - maxProposals)
        }
        return next
    }

    /// Revoking removes exactly that proposal; consent
    /// for it ends with the removal.
    static func revoking(_ proposals: [Proposal],
                         at index: Int) -> [Proposal] {
        guard proposals.indices.contains(index)
        else { return proposals }
        var next = proposals
        next.remove(at: index)
        return next
    }
}

enum AureaPhonePcFinish {
    static let menuLabel = "スマホPC連動（準備中）"
    static let unpairLabel = "ペアリングを解除する"
    static let unpairedNotice =
        "ペアリングを解除しました。"
        + "PC側の新しい6桁コードでつなぎ直せます。"

    static func connectionLabel(paired: Bool) -> String {
        paired
            ? "接続状態: ペアリング済み（同じWi-Fi）"
            : "接続状態: まだペアリングしていません"
    }

    static func stopLabel(emergencyStopped: Bool) -> String {
        emergencyStopped
            ? "緊急停止中: PCの実行は止まります"
            : "緊急停止: 止まっていません（いつでも止められます）"
    }

    static func approvalLabel(approvedCount: Int,
                              totalCount: Int) -> String {
        "承認カテゴリ: \(approvedCount)/\(totalCount) 件を承認中"
    }
}

enum AureaAffiliateFinish {
    static let menuLabel = "アフィリエイトコードのプレゼント"
    static let signInGuide =
        "サインインすると、あなた本人の招待コードを"
        + "表示・コピー・共有できます。"
}
