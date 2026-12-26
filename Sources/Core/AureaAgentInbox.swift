// エージェント入力待ち一覧 inside AUREA Dive, 準備中
// (2026-12-26). Alma-style design, implemented in-house:
// multiple agent sessions in one inbox, which ones are
// waiting for a human (input / approval), QR pairing
// entry, and encrypted-relay state display.
//
// Honest state: server / relay wiring is NOT connected
// yet. Real sessions are 0; shown sessions are labelled
// サンプル, approving never executes anything real, the
// camera QR scan is 準備中 (code text is only validated
// on-device), and the relay fingerprint is a labelled
// sample, not a real key. Approval is one-time only,
// expires, is fully denied during emergency stop, and
// disconnecting the relay revokes every old approval.
import Foundation

enum AureaAgentInbox {
    static let title = "エージェント入力待ち"
    static let preparing = "準備中"
    static let note =
        "PCやクラウドで動く複数のエージェントのうち、"
        + "あなたの入力・承認を待っているものを一覧で見て、"
        + "スマホから返答・承認できる入口です。"
        + "実配線は準備中で、実在のセッションはまだ0件です。"
        + "表示中はサンプルで、承認しても実実行はしません。"
    static let sampleLabel =
        "サンプル表示（実在のエージェント・作業ではありません）"
    static let cameraNote =
        "QRコードの実カメラ読み取りは準備中です。"
        + "今はコード文字列の形式・期限・再利用だけを"
        + "この端末内で検証します。実ペアリングはしません。"
    static let sampleFingerprintLabel =
        "サンプル表示（実在の鍵ではありません）"
    static let sampleFingerprint =
        "0000 0000 0000 0000 0000 0000 0000 0000"

    /// 16言語ラベル（画面は既存画面と同じく日本語表示）。
    static let labels: [String: [String]] = [
        "en": ["Agent inbox", "In preparation", "Approve", "Deny", "Pair with QR", "Encrypted relay"],
        "ja": ["エージェント入力待ち", "準備中", "承認する", "拒否する", "QRでペアリング", "暗号化リレー"],
        "zh-cn": ["智能体待处理", "准备中", "批准", "拒绝", "扫码配对", "加密中继"],
        "zh-tw": ["智慧體待處理", "準備中", "核准", "拒絕", "掃碼配對", "加密中繼"],
        "ko": ["에이전트 입력 대기", "준비 중", "승인하기", "거부하기", "QR 페어링", "암호화 릴레이"],
        "es": ["Bandeja de agentes", "En preparación", "Aprobar", "Denegar", "Emparejar con QR", "Relé cifrado"],
        "fr": ["Boîte des agents", "En préparation", "Approuver", "Refuser", "Appairer par QR", "Relais chiffré"],
        "de": ["Agenten-Eingang", "In Vorbereitung", "Genehmigen", "Ablehnen", "Per QR koppeln", "Verschlüsseltes Relay"],
        "pt": ["Caixa de agentes", "Em preparação", "Aprovar", "Negar", "Parear com QR", "Relé criptografado"],
        "ru": ["Входящие агентов", "Готовится", "Одобрить", "Отклонить", "Сопряжение по QR", "Шифрованный релей"],
        "ar": ["صندوق الوكلاء", "قيد التحضير", "موافقة", "رفض", "إقران برمز QR", "مرحّل مشفّر"],
        "hi": ["एजेंट इनबॉक्स", "तैयारी में", "स्वीकृत करें", "अस्वीकार करें", "QR से पेयर करें", "एन्क्रिप्टेड रिले"],
        "id": ["Kotak masuk agen", "Sedang disiapkan", "Setujui", "Tolak", "Pasangkan dengan QR", "Relai terenkripsi"],
        "vi": ["Hộp thư tác nhân", "Đang chuẩn bị", "Phê duyệt", "Từ chối", "Ghép nối bằng QR", "Rơ-le mã hóa"],
        "th": ["กล่องเอเจนต์", "กำลังเตรียม", "อนุมัติ", "ปฏิเสธ", "จับคู่ด้วย QR", "รีเลย์เข้ารหัส"],
        "tr": ["Ajan gelen kutusu", "Hazırlanıyor", "Onayla", "Reddet", "QR ile eşleştir", "Şifreli röle"],
    ]

    // MARK: - Sessions

    enum Status: String, CaseIterable {
        case running
        case waitingInput
        case waitingApproval
        case done
        case failed

        var label: String {
            switch self {
            case .running: return "実行中"
            case .waitingInput: return "入力待ち"
            case .waitingApproval: return "承認待ち"
            case .done: return "完了"
            case .failed: return "失敗"
            }
        }

        /// Waiting for a human to reply or approve.
        var needsHuman: Bool {
            self == .waitingInput || self == .waitingApproval
        }

        /// Inbox order: approval first, then input, then
        /// running, failed, done.
        var sortRank: Int {
            switch self {
            case .waitingApproval: return 0
            case .waitingInput: return 1
            case .running: return 2
            case .failed: return 3
            case .done: return 4
            }
        }
    }

    struct Session: Equatable, Identifiable {
        let id: String
        let agentName: String
        let taskTitle: String
        let status: Status
        /// The question / approval content shown to the human.
        let prompt: String
        /// Epoch seconds of the last update.
        let updatedAt: Double
        let sample: Bool
    }

    /// Status colour (running=green, approval=yellow,
    /// input=purple, done=blue-grey, failed=red).
    static func statusColorHex(_ status: Status) -> String {
        switch status {
        case .running: return "#22C55E"
        case .waitingApproval: return "#FFD34D"
        case .waitingInput: return "#A855F7"
        case .done: return "#7D8DB3"
        case .failed: return "#EF4444"
        }
    }

    /// Agent roster row (official cast, sample states).
    struct AgentRow: Equatable, Identifiable {
        var id: String { name }
        let name: String
        let role: String
        let initial: String
        let colorHex: String
        let status: Status
    }

    static let agentRoster: [AgentRow] = [
        AgentRow(name: "ヴェルト", role: "制作・AI全般",
                 initial: "ヴ", colorHex: "#22C55E",
                 status: .running),
        AgentRow(name: "オーガスト", role: "企画・Market/Works",
                 initial: "オ", colorHex: "#F59E0B",
                 status: .running),
        AgentRow(name: "ピヨ", role: "宣伝・News",
                 initial: "ピ", colorHex: "#FACC15",
                 status: .done),
        AgentRow(name: "ナイト教授", role: "調査・分析",
                 initial: "ナ", colorHex: "#3B82F6",
                 status: .waitingInput),
        AgentRow(name: "ギン", role: "戦略・決済",
                 initial: "ギ", colorHex: "#A3A3A3",
                 status: .done),
        AgentRow(name: "ボルト", role: "トレード",
                 initial: "ボ", colorHex: "#06B6D4",
                 status: .done),
        AgentRow(name: "ノワール", role: "AI予想・対決",
                 initial: "ノ", colorHex: "#8B5CF6",
                 status: .done),
        AgentRow(name: "ゴーレム", role: "確認・セキュリティ",
                 initial: "ゴ", colorHex: "#F97316",
                 status: .waitingApproval),
        AgentRow(name: "ごま", role: "ゲーム・ポイント",
                 initial: "ご", colorHex: "#EC4899",
                 status: .done),
    ]

    /// Roster with waiting agents first.
    static func rosterSorted() -> [AgentRow] {
        agentRoster.sorted {
            $0.status.sortRank < $1.status.sortRank
        }
    }

    /// Sample sessions, always labelled. No real counts.
    static let sampleSessions: [Session] = [
        Session(id: "sample_approval",
                agentName: "サンプルエージェントA",
                taskTitle: "ファイル整理の実行確認（サンプル）",
                status: .waitingApproval,
                prompt: "対象フォルダの整理を実行してよいですか（サンプル）",
                updatedAt: 1_700_000_100, sample: true),
        Session(id: "sample_input",
                agentName: "サンプルエージェントB",
                taskTitle: "文章の下書き（サンプル）",
                status: .waitingInput,
                prompt: "どの案で進めますか。返答を待っています（サンプル）",
                updatedAt: 1_700_000_200, sample: true),
        Session(id: "sample_running",
                agentName: "サンプルエージェントC",
                taskTitle: "資料の要約（サンプル）",
                status: .running,
                prompt: "実行中です。入力は不要です（サンプル）",
                updatedAt: 1_700_000_300, sample: true),
    ]

    /// Whole inbox order. Within a status, sessions
    /// waiting for a human come longest-waiting first;
    /// the rest come most-recent first. Ties break by id
    /// so the order is stable.
    static func sorted(_ sessions: [Session]) -> [Session] {
        sessions.sorted { a, b in
            if a.status.sortRank != b.status.sortRank {
                return a.status.sortRank < b.status.sortRank
            }
            if a.updatedAt != b.updatedAt {
                return a.status.needsHuman
                    ? a.updatedAt < b.updatedAt
                    : a.updatedAt > b.updatedAt
            }
            return a.id < b.id
        }
    }

    /// Only the sessions waiting for a human, in inbox order.
    static func needsHuman(_ sessions: [Session]) -> [Session] {
        sorted(sessions).filter { $0.status.needsHuman }
    }

    // MARK: - Encrypted relay state

    enum RelayState: String, CaseIterable {
        case notConnected
        case connecting
        case connected
        case disconnected

        var label: String {
            switch self {
            case .notConnected: return "未接続"
            case .connecting: return "接続中"
            case .connected: return "接続済み"
            case .disconnected: return "切断"
            }
        }

        /// Authority exists only while connected. Not
        /// connected, connecting and disconnected all
        /// cut off approval authority.
        var canAct: Bool { self == .connected }
    }

    // MARK: - Approval gate

    struct ApprovalRequest: Equatable, Identifiable {
        let id: String
        let sessionId: String
        let actionSummary: String
        let issuedAt: Double
        let expiresAt: Double
        /// One-time only: set once decided (approve or deny).
        var used: Bool
        /// Revoked, e.g. by a relay disconnect.
        var revoked: Bool
    }

    static func sampleApproval(now: Double) -> ApprovalRequest {
        ApprovalRequest(
            id: "sample_approval_req",
            sessionId: "sample_approval",
            actionSummary: "対象フォルダの整理を実行する（サンプル）",
            issuedAt: now, expiresAt: now + 600,
            used: false, revoked: false)
    }

    enum ApprovalGate: Equatable {
        case blockedEmergencyStop
        case blockedRelayDisconnected
        case blockedRevoked
        case blockedAlreadyUsed
        case blockedExpired
        case blockedNotWaiting
        case readyPreparing
    }

    static func approvalGate(
        request: ApprovalRequest, sessionStatus: Status,
        emergencyStopped: Bool, relay: RelayState, now: Double
    ) -> ApprovalGate {
        if emergencyStopped { return .blockedEmergencyStop }
        if !relay.canAct { return .blockedRelayDisconnected }
        if request.revoked { return .blockedRevoked }
        if request.used { return .blockedAlreadyUsed }
        if now >= request.expiresAt { return .blockedExpired }
        if sessionStatus != .waitingApproval {
            return .blockedNotWaiting
        }
        return .readyPreparing
    }

    /// Decide once. A ready decision (approve or deny)
    /// consumes the request so it can never be reused;
    /// a blocked decision leaves it untouched. Even a
    /// ready approval executes nothing real (準備中).
    static func decide(
        request: ApprovalRequest, approve: Bool,
        sessionStatus: Status, emergencyStopped: Bool,
        relay: RelayState, now: Double
    ) -> (gate: ApprovalGate, request: ApprovalRequest) {
        let gate = approvalGate(
            request: request, sessionStatus: sessionStatus,
            emergencyStopped: emergencyStopped,
            relay: relay, now: now)
        guard gate == .readyPreparing else {
            return (gate, request)
        }
        var next = request
        next.used = true
        return (gate, next)
    }

    static func approvalNotice(
        _ gate: ApprovalGate, approve: Bool
    ) -> String {
        switch gate {
        case .blockedEmergencyStop:
            return "緊急停止中です。承認・拒否は受け付けません。"
        case .blockedRelayDisconnected:
            return "暗号化リレーが接続されていないため、"
                + "権限は遮断されています。承認はできません。"
        case .blockedRevoked:
            return "この承認は失効しています（切断などで無効化）。"
        case .blockedAlreadyUsed:
            return "この承認は使用済みです。承認は1回限りです。"
        case .blockedExpired:
            return "この承認は期限切れです。"
        case .blockedNotWaiting:
            return "承認待ちのセッションではありません。"
        case .readyPreparing:
            return (approve ? "承認を記録しました。" : "拒否を記録しました。")
                + "実配線が終わるまで実実行はしません（準備中）。"
        }
    }

    /// Disconnecting the relay revokes every outstanding
    /// approval, so an old approval can never be used
    /// after reconnecting.
    static func revokeAllOnDisconnect(
        _ requests: [ApprovalRequest]
    ) -> [ApprovalRequest] {
        requests.map { request in
            var next = request
            next.revoked = true
            return next
        }
    }

    // MARK: - QR pairing

    struct PairingPayload: Equatable {
        let deviceId: String
        let expiresAt: Double
        let nonce: String
    }

    enum PairingGate: Equatable {
        case blockedEmergencyStop
        case invalidFormat
        case expired
        case alreadyUsed
        case readyPreparing
    }

    /// Canonical format shared with Android (2026-12-26):
    /// aurea://pair?v=1&id=<device>&exp=<epochSeconds>&nonce=<nonce>
    /// id is 8-64 chars, nonce is 16-64 chars, both
    /// [A-Za-z0-9_-]; exp is integer epoch SECONDS (not ms).
    /// Unknown or duplicated keys are invalid. The old
    /// Android-only aurea-pair:v1:... form is rejected.
    static func parsePairing(_ raw: String) -> PairingPayload? {
        let prefix = "aurea://pair?"
        guard raw.hasPrefix(prefix) else { return nil }
        let query = String(raw.dropFirst(prefix.count))
        if query.isEmpty { return nil }
        var fields: [String: String] = [:]
        for pair in query.components(separatedBy: "&") {
            let parts = pair.components(separatedBy: "=")
            guard parts.count == 2,
                  ["v", "id", "exp", "nonce"].contains(parts[0]),
                  fields[parts[0]] == nil,
                  !parts[1].isEmpty
            else { return nil }
            fields[parts[0]] = parts[1]
        }
        guard fields["v"] == "1",
              let deviceId = fields["id"],
              let nonce = fields["nonce"],
              let expText = fields["exp"],
              expText.allSatisfy({ $0.isNumber && $0.isASCII }),
              let expiresAt = Double(expText),
              expiresAt > 0,
              isPairingToken(deviceId, min: 8),
              isPairingToken(nonce, min: 16)
        else { return nil }
        return PairingPayload(deviceId: deviceId,
                              expiresAt: expiresAt,
                              nonce: nonce)
    }

    private static func isPairingToken(
        _ value: String, min: Int
    ) -> Bool {
        guard (min...64).contains(value.count) else { return false }
        return value.allSatisfy { ch in
            ch.isLetter && ch.isASCII
                || ch.isNumber && ch.isASCII
                || ch == "-" || ch == "_"
        }
    }

    static func pairingGate(
        raw: String, usedNonces: Set<String>,
        emergencyStopped: Bool, now: Double
    ) -> PairingGate {
        if emergencyStopped { return .blockedEmergencyStop }
        guard let payload = parsePairing(raw) else {
            return .invalidFormat
        }
        if usedNonces.contains(payload.nonce) {
            return .alreadyUsed
        }
        if now >= payload.expiresAt { return .expired }
        return .readyPreparing
    }

    /// A ready code consumes its nonce, so the same QR
    /// code can never pair twice. Nothing really pairs
    /// yet (準備中).
    static func consumePairing(
        raw: String, usedNonces: Set<String>,
        emergencyStopped: Bool, now: Double
    ) -> (gate: PairingGate, usedNonces: Set<String>) {
        let gate = pairingGate(
            raw: raw, usedNonces: usedNonces,
            emergencyStopped: emergencyStopped, now: now)
        guard gate == .readyPreparing,
              let payload = parsePairing(raw)
        else { return (gate, usedNonces) }
        var next = usedNonces
        next.insert(payload.nonce)
        return (gate, next)
    }

    static func pairingNotice(_ gate: PairingGate) -> String {
        switch gate {
        case .blockedEmergencyStop:
            return "緊急停止中です。ペアリングはしません。"
        case .invalidFormat:
            return "コードの形式が正しくありません。"
        case .expired:
            return "このコードは期限切れです。"
                + "新しいQRコードを表示し直してください。"
        case .alreadyUsed:
            return "このコードは使用済みです。再利用はできません。"
        case .readyPreparing:
            return "形式・期限を確認できました。"
                + "実配線が終わるまで実ペアリングはしません（準備中）。"
        }
    }

    /// Labelled sample code for trying the validation.
    static func samplePairingCode(now: Double) -> String {
        "aurea://pair?v=1&id=sample-device"
            + "&exp=\(Int(now + 300))&nonce=sample-nonce-0001"
    }

    static let safety: [(String, String)] = [
        ("承認は1回限り・期限付き",
         "承認・拒否のどちらでも使い切り、期限切れは拒否する"),
        ("緊急停止中は全拒否",
         "緊急停止中は承認・ペアリングを受け付けない"),
        ("切断で権限遮断・旧承認失効",
         "リレーが切れたら承認できず、古い承認はすべて失効する"),
        ("QRコードは再利用不可",
         "一度使ったペアリングコードは二度と使えない"),
        ("暗号化リレー",
         "スマホとPCは暗号化リレーで結び、公網IPは不要にする（準備中）"),
    ]
}
