// Offline / confidential mode for Dive (2026-12-27,
// preparing). Pure decision logic, tested: connectivity
// is detected by the app layer (NWPathMonitor) and fed
// in here; this file never touches the network.
//
// Rules that must never bend:
// - Confidential mode never falls back to the cloud,
//   even when online. No on-device model = honest
//   「モデル未導入・準備中」, never a silent upload.
// - Offline, network-required work (search / send /
//   payment / download ...) is held in the pending
//   queue and is only proposed for approval after the
//   connection returns. Nothing auto-executes.
// - Emergency stop and the approval gate stay in force
//   in every mode; conversation is never silenced.
// - A model package is accepted only after manifest
//   validation (hash, size cap, device RAM, free
//   storage), explicit user approval, and -- for
//   confidential use -- verified no-telemetry. The
//   public copy says only 「AUREA AIモデル」.
import Foundation

enum AureaOfflineMode {
    enum Connectivity: String, Equatable {
        case online, offline, unknown
    }

    /// What a request needs, decided from its words.
    enum TaskKind: String, Equatable {
        /// Conversation / summary / writing / code
        /// draft / local file organising: finishable
        /// on this device once a model is installed.
        case onDevice
        /// Search / latest info / send / payment /
        /// download / sign-in / call: impossible
        /// without a connection.
        case needsNetwork
        /// State-changing (delete / purchase / send):
        /// needs the approval gate wherever it runs.
        case needsApproval
    }

    enum Route: Equatable {
        /// Normal online path (existing server chat).
        case cloud
        /// Answer on this device only.
        case onDeviceOnly
        /// No model (or no runtime) yet: honest
        /// preparing reply, held locally, no upload.
        case modelMissing
        /// Held in the pending queue; after reconnect
        /// it is proposed for approval, never auto-run.
        case holdForApproval
        /// Emergency stop blocks the operation;
        /// conversation still answers.
        case emergencyBlocked
    }

    struct Decision: Equatable {
        let route: Route
        let kind: TaskKind
        /// True only for the normal online path.
        var mayUseNetwork: Bool { route == .cloud }
    }

    // MARK: - Classification

    private static let approvalPhrases = [
        "削除して", "消して", "購入して", "買って",
        "支払って", "決済して", "送金して", "振り込んで",
        "送信して", "送って", "投稿して", "予約して",
        "delete ", "purchase", "pay for", "send ",
    ]
    private static let networkPhrases = [
        "検索して", "調べて", "最新", "ニュース", "天気",
        "株価", "為替", "価格を", "ダウンロード",
        "インストールして", "ログインして", "電話して",
        "かけて", "メールして", "アップロード",
        "search", "download", "latest news",
    ]
    private static let onDevicePhrases = [
        "要約して", "まとめて", "文章を書いて", "下書き",
        "コードを書いて", "プログラムを書いて", "直して",
        "ファイル整理", "整理して", "翻訳して",
        "summarize", "draft", "write code",
    ]

    static func classify(_ text: String) -> TaskKind {
        let t = text.lowercased()
        // State-changing first: it needs approval even
        // when it could technically run on-device.
        if approvalPhrases.contains(where: { t.contains($0) }) {
            return .needsApproval
        }
        if networkPhrases.contains(where: { t.contains($0) }) {
            return .needsNetwork
        }
        if onDevicePhrases.contains(where: { t.contains($0) }) {
            return .onDevice
        }
        // Plain conversation / writing help is the
        // on-device class; anything unrecognised is
        // still conversation, never silently a send.
        return .onDevice
    }

    // MARK: - Routing

    /// `modelReady` means a verified package is
    /// installed AND an on-device runtime can run it.
    /// Until both are true the honest route is
    /// `modelMissing`, never a fabricated answer.
    static func decide(
        text: String,
        connectivity: Connectivity,
        confidential: Bool,
        modelReady: Bool,
        emergencyStopped: Bool,
        isOperation: Bool
    ) -> Decision {
        let kind = classify(text)
        if emergencyStopped && isOperation {
            return Decision(route: .emergencyBlocked,
                            kind: kind)
        }
        let offline = connectivity == .offline
        if !offline && !confidential {
            return Decision(route: .cloud, kind: kind)
        }
        // Offline or confidential: nothing leaves here.
        switch kind {
        case .needsNetwork, .needsApproval:
            return Decision(route: .holdForApproval,
                            kind: kind)
        case .onDevice:
            return Decision(
                route: modelReady ? .onDeviceOnly
                                  : .modelMissing,
                kind: kind)
        }
    }

    // MARK: - Honest copy (準備中 maintained)

    static let preparingLabel = "準備中"
    static let modelMissingText =
        "AUREA AIモデルはこの端末に未導入です（準備中）。"
        + "外部へは送信していません。"
    static let canDoText =
        "オフラインでできること: 会話・要約・文章の下書き・"
        + "計算・翻訳（辞書範囲）・端末内知識検索・"
        + "操作の手順計画は端末内頭脳で完結します（準備中）。"
        + "コードの下書き等はAUREA AIモデル導入後（準備中）。"
    static let cannotDoText =
        "オフラインでできないこと: 検索・最新情報・送信・"
        + "決済・ダウンロード。これらは保留に入れ、"
        + "接続が戻ったら承認してから実行します"
        + "（自動では実行しません）。"

    static func bannerText(
        connectivity: Connectivity,
        confidential: Bool,
        modelReady: Bool,
        pendingCount: Int
    ) -> String? {
        if connectivity == .offline {
            var s = "オフライン中・外部送信なし（準備中）"
            if !modelReady {
                s += "／端末内頭脳で回答可／モデル未導入・準備中"
            }
            if pendingCount > 0 {
                s += "／保留\(pendingCount)件"
            }
            return s
        }
        if confidential {
            var s = "機密モード・外部送信なし（準備中）"
            if !modelReady {
                s += "／端末内頭脳で回答可／モデル未導入・準備中"
            }
            if pendingCount > 0 {
                s += "／保留\(pendingCount)件"
            }
            return s
        }
        if pendingCount > 0 {
            // Reconnected: propose, never auto-run.
            return "接続が戻りました。保留\(pendingCount)件を"
                + "承認して再送できます（自動では送りません）"
        }
        return nil
    }

    static func heldReply(
        text: String, decision: Decision,
        connectivity: Connectivity,
        confidential: Bool
    ) -> String {
        let topic = String(text.prefix(60))
        switch decision.route {
        case .modelMissing:
            return "受け取りました。「\(topic)」ですね。"
                + modelMissingText
                + "内容はこの端末の保留に入れました。"
                + canDoText + cannotDoText
        case .holdForApproval:
            let why = connectivity == .offline
                ? "オフライン中" : "機密モード中"
            return "受け取りました。「\(topic)」ですね。"
                + "\(why)のため実行せず、保留に入れました。"
                + "外部へは送信していません。"
                + cannotDoText
        case .emergencyBlocked:
            return "緊急停止中なので、その操作は実行しません。"
                + "会話はそのままできます。"
        case .onDeviceOnly, .cloud:
            return "受け取りました。「\(topic)」ですね。"
        }
    }

    // MARK: - Model package acceptance

    /// Manifest of a quantized AUREA AIモデル package.
    /// Display copy never carries a model name; the
    /// package id is an opaque internal identifier.
    struct ModelManifest: Equatable {
        let packageId: String
        let version: String
        let fileName: String
        let format: String
        let sizeBytes: Int64
        let minRamBytes: Int64
        let sha256: String
        let sourceURL: String
        /// Verified that the runtime sends no telemetry.
        /// Unverified = blocked for confidential use.
        let telemetryVerified: Bool
        /// Remote-code loading is never accepted.
        let remoteCode: Bool
    }

    enum PackageVerdict: Equatable {
        case accepted
        case rejected(String)
    }

    static let maxPackageBytes: Int64 = 4_000_000_000
    static let acceptedFormat = "aurea-quantized-v1"
    private static let executableSuffixes = [
        ".exe", ".sh", ".dylib", ".so", ".dex",
        ".apk", ".ipa", ".dll", ".bat", ".ps1",
    ]

    static func validatePackage(
        _ m: ModelManifest,
        actualSha256: String?,
        deviceRamBytes: Int64,
        freeStorageBytes: Int64,
        forConfidentialUse: Bool
    ) -> PackageVerdict {
        if m.remoteCode {
            return .rejected("remote_code_rejected")
        }
        if m.format != acceptedFormat {
            return .rejected("format_not_accepted")
        }
        let lowerName = m.fileName.lowercased()
        if lowerName.contains("/")
            || lowerName.contains("..")
            || executableSuffixes.contains(
                where: { lowerName.hasSuffix($0) }) {
            return .rejected("file_name_rejected")
        }
        if m.packageId.isEmpty || m.version.isEmpty {
            return .rejected("identity_missing")
        }
        if m.sizeBytes <= 0
            || m.sizeBytes > maxPackageBytes {
            return .rejected("size_out_of_range")
        }
        // The package must fit comfortably in RAM
        // alongside the app and its context.
        if deviceRamBytes <= 0
            || m.minRamBytes > deviceRamBytes
            || m.sizeBytes * 2 > deviceRamBytes {
            return .rejected("ram_insufficient")
        }
        if freeStorageBytes < m.sizeBytes * 2 {
            return .rejected("storage_insufficient")
        }
        let hex = CharacterSet(
            charactersIn: "0123456789abcdef")
        if m.sha256.count != 64
            || m.sha256.lowercased().unicodeScalars
                .contains(where: { !hex.contains($0) }) {
            return .rejected("hash_format_invalid")
        }
        if let actualSha256,
           actualSha256.lowercased()
               != m.sha256.lowercased() {
            return .rejected("hash_mismatch")
        }
        if !m.sourceURL.hasPrefix("https://") {
            return .rejected("source_not_https")
        }
        if forConfidentialUse && !m.telemetryVerified {
            return .rejected("telemetry_unverified")
        }
        return .accepted
    }

    /// Download is online-only and approval-gated;
    /// install additionally needs a verified hash.
    static func mayDownload(
        connectivity: Connectivity,
        confidential: Bool,
        approved: Bool,
        emergencyStopped: Bool
    ) -> Bool {
        // Even in confidential mode the package itself
        // may be fetched when the user explicitly
        // approves it online; conversation content is
        // never part of the download.
        _ = confidential
        return connectivity == .online && approved
            && !emergencyStopped
    }

    static func mayInstall(
        verdict: PackageVerdict,
        approved: Bool,
        hashVerified: Bool,
        emergencyStopped: Bool
    ) -> Bool {
        verdict == .accepted && approved
            && hashVerified && !emergencyStopped
    }

    /// Resending held work after reconnect is an
    /// approval action: online, not confidential,
    /// explicitly approved, emergency stop clear.
    static func mayResendHeld(
        connectivity: Connectivity,
        confidential: Bool,
        approved: Bool,
        emergencyStopped: Bool
    ) -> Bool {
        connectivity == .online && !confidential
            && approved && !emergencyStopped
    }
}
