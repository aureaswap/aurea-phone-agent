// 通知一覧 inside AUREA Dive, 準備中
// (2026-12-26). One list for both directions:
// agent -> user (完了 / 確認待ち / 失敗 / 提案 /
// 返信) and user -> agent (指示 / 承認 / 却下 /
// 返信), with unread / read state, filters and
// an 入力待ち marker for items waiting on the user.
//
// Honest state (2026-12-27): account notifications
// are wired for real (AureaRealAccountFeed, same RPC
// as the web bell). The agent<->user rows here are
// still sample only, labelled サンプル; replying /
// approving / rejecting them never sends or executes
// anything real. Sending is fully blocked during
// emergency stop.
import Foundation

enum AureaAgentNotifications {
    static let title = "通知一覧"
    static let preparing = "準備中"
    static let note =
        "あなた宛の実通知は、Webと同じ受け皿から"
        + "読み込んで表示します（ログイン時・実数）。"
        + "エージェントとあなたの両方向通知は準備中で、"
        + "下の一覧はサンプルです。サンプルからは"
        + "送信・承認・実行はしません。"
    static let sampleLabel =
        "サンプル表示（実在の通知ではありません）"
    static let realCountLine =
        "エージェント両方向の実在通知はまだ0件です（準備中）。"
    static let approvalTitle = "承認が必要です（サンプル）"
    static let approveLabel = "承認する"
    static let denyLabel = "却下する"
    static let replyLabel = "返信する"
    static let markAllReadLabel = "すべて既読にする"
    static let emptyLine =
        "この絞り込みに合う通知はありません。"

    /// Direction of a notification.
    enum Direction: String, CaseIterable {
        case agent
        case user

        var label: String {
            switch self {
            case .agent: return "エージェントから"
            case .user: return "あなたから"
            }
        }
    }

    /// Kind of a notification. Agent -> user kinds
    /// and user -> agent kinds differ; 返信 goes
    /// both ways.
    enum Kind: String, CaseIterable {
        case completed
        case confirmationWaiting
        case failed
        case proposal
        case instruction
        case approved
        case rejected
        case reply

        var label: String {
            switch self {
            case .completed: return "完了"
            case .confirmationWaiting: return "確認待ち"
            case .failed: return "失敗"
            case .proposal: return "提案"
            case .instruction: return "指示"
            case .approved: return "承認"
            case .rejected: return "却下"
            case .reply: return "返信"
            }
        }

        var allowedDirections: [Direction] {
            switch self {
            case .completed, .confirmationWaiting,
                 .failed, .proposal:
                return [.agent]
            case .instruction, .approved, .rejected:
                return [.user]
            case .reply:
                return [.agent, .user]
            }
        }

        func allows(_ direction: Direction) -> Bool {
            allowedDirections.contains(direction)
        }
    }

    struct Item: Equatable, Identifiable {
        let id: String
        let direction: Direction
        let kind: Kind
        let title: String
        let body: String
        /// Epoch seconds the notification was made.
        let createdAt: Double
        var isRead: Bool
        let sample: Bool

        /// Waiting for the user's input / decision.
        var needsInput: Bool {
            direction == .agent
                && kind == .confirmationWaiting
        }

        /// Shows the approval card in the detail:
        /// a confirmation request or a proposal
        /// from the agent.
        var needsDecision: Bool {
            direction == .agent
                && (kind == .confirmationWaiting
                    || kind == .proposal)
        }
    }

    /// Real notifications. None exist yet (準備中).
    static let realItems: [Item] = []

    /// Sample items covering both directions and
    /// every kind, always labelled サンプル.
    /// No real counts are claimed from these.
    static let sampleItems: [Item] = [
        Item(id: "sample_agent_confirmation",
             direction: .agent,
             kind: .confirmationWaiting,
             title: "確認のお願い（サンプル）",
             body: "この内容で進めてよいですか。"
                 + "あなたの入力を待っています（サンプル）",
             createdAt: 1_700_000_800,
             isRead: false, sample: true),
        Item(id: "sample_agent_completed",
             direction: .agent, kind: .completed,
             title: "作業が終わりました（サンプル）",
             body: "頼まれた作業が終わりました（サンプル）",
             createdAt: 1_700_000_700,
             isRead: false, sample: true),
        Item(id: "sample_agent_failed",
             direction: .agent, kind: .failed,
             title: "うまくいきませんでした（サンプル）",
             body: "途中で止まりました。"
                 + "内容を確認してください（サンプル）",
             createdAt: 1_700_000_600,
             isRead: false, sample: true),
        Item(id: "sample_agent_proposal",
             direction: .agent, kind: .proposal,
             title: "提案があります（サンプル）",
             body: "こう進めるのはどうですか（サンプル）",
             createdAt: 1_700_000_500,
             isRead: true, sample: true),
        Item(id: "sample_agent_reply",
             direction: .agent, kind: .reply,
             title: "返信です（サンプル）",
             body: "質問への返信です（サンプル）",
             createdAt: 1_700_000_400,
             isRead: true, sample: true),
        Item(id: "sample_user_instruction",
             direction: .user, kind: .instruction,
             title: "あなたの指示（サンプル）",
             body: "この作業をお願いします（サンプル）",
             createdAt: 1_700_000_300,
             isRead: true, sample: true),
        Item(id: "sample_user_approved",
             direction: .user, kind: .approved,
             title: "あなたが承認しました（サンプル）",
             body: "確認内容を承認しました（サンプル）",
             createdAt: 1_700_000_200,
             isRead: true, sample: true),
        Item(id: "sample_user_rejected",
             direction: .user, kind: .rejected,
             title: "あなたが却下しました（サンプル）",
             body: "確認内容を却下しました（サンプル）",
             createdAt: 1_700_000_100,
             isRead: true, sample: true),
        Item(id: "sample_user_reply",
             direction: .user, kind: .reply,
             title: "あなたの返信（サンプル）",
             body: "エージェントへの返信です（サンプル）",
             createdAt: 1_700_000_000,
             isRead: true, sample: true),
    ]

    /// List order: 入力待ち first, then newest
    /// first. Ties break by id so it is stable.
    static func sorted(_ items: [Item]) -> [Item] {
        items.sorted { a, b in
            if a.needsInput != b.needsInput {
                return a.needsInput
            }
            if a.createdAt != b.createdAt {
                return a.createdAt > b.createdAt
            }
            return a.id < b.id
        }
    }

    enum Filter: String, CaseIterable {
        case all
        case unread
        case needsInput
        case fromAgent
        case fromUser

        var label: String {
            switch self {
            case .all: return "すべて"
            case .unread: return "未読"
            case .needsInput: return "入力待ち"
            case .fromAgent: return "エージェントから"
            case .fromUser: return "あなたから"
            }
        }

        func matches(_ item: Item) -> Bool {
            switch self {
            case .all: return true
            case .unread: return !item.isRead
            case .needsInput: return item.needsInput
            case .fromAgent: return item.direction == .agent
            case .fromUser: return item.direction == .user
            }
        }
    }

    static func filtered(
        _ items: [Item], filter: Filter
    ) -> [Item] {
        sorted(items.filter { filter.matches($0) })
    }

    static func unreadCount(_ items: [Item]) -> Int {
        items.filter { !$0.isRead }.count
    }

    static func needsInputCount(_ items: [Item]) -> Int {
        items.filter { $0.needsInput }.count
    }

    static func markRead(
        _ items: [Item], id: String
    ) -> [Item] {
        items.map { item in
            guard item.id == id else { return item }
            var next = item
            next.isRead = true
            return next
        }
    }

    static func markAllRead(_ items: [Item]) -> [Item] {
        items.map { item in
            var next = item
            next.isRead = true
            return next
        }
    }

    // MARK: - Send gate (user -> agent)

    enum SendGate: Equatable {
        case blockedEmergencyStop
        case blockedInvalidKind
        case blockedEmptyInput
        case readyPreparing
    }

    /// Sending an instruction / reply / approval /
    /// rejection to the agent. Emergency stop
    /// blocks every send; agent-only kinds can
    /// never be sent by the user; instruction and
    /// reply need text. Even then the result is
    /// only readyPreparing: nothing is sent until
    /// the real wiring exists.
    static func sendGate(
        kind: Kind, hasInput: Bool = true,
        emergencyStopped: Bool
    ) -> SendGate {
        if emergencyStopped {
            return .blockedEmergencyStop
        }
        if !kind.allows(.user) {
            return .blockedInvalidKind
        }
        if (kind == .instruction || kind == .reply)
            && !hasInput {
            return .blockedEmptyInput
        }
        return .readyPreparing
    }

    static func sendNotice(
        _ gate: SendGate, kind: Kind
    ) -> String {
        switch gate {
        case .blockedEmergencyStop:
            return "緊急停止中です。"
                + "指示・返信・承認・却下は送信できません。"
        case .blockedInvalidKind:
            return "この種類はあなたからは送れません。"
        case .blockedEmptyInput:
            return "内容を入力してください。"
        case .readyPreparing:
            return "確認できました（サンプル）。"
                + "実配線が終わるまで"
                + kind.label + "の実送信・実実行は"
                + "しません（準備中）。"
        }
    }

    static func emergencyLine(
        emergencyStopped: Bool
    ) -> String {
        emergencyStopped
            ? "緊急停止中です。指示・返信・承認・却下の"
                + "送信は全て止まっています。"
            : "緊急停止はかかっていません。"
                + "緊急停止中は指示・返信・承認・却下を"
                + "送信できません。"
    }

    /// 16言語ラベル（画面は既存画面と同じく日本語表示）。
    static let labels: [String: [String]] = [
        "en": ["Notifications", "In preparation", "Unread", "Waiting for your input", "From agent", "From you", "Mark all read", "Emergency stop"],
        "ja": ["通知一覧", "準備中", "未読", "入力待ち", "エージェントから", "あなたから", "すべて既読にする", "緊急停止"],
        "zh-cn": ["通知列表", "准备中", "未读", "等待输入", "来自智能体", "来自你", "全部标为已读", "紧急停止"],
        "zh-tw": ["通知列表", "準備中", "未讀", "等待輸入", "來自智慧體", "來自你", "全部標為已讀", "緊急停止"],
        "ko": ["알림 목록", "준비 중", "읽지 않음", "입력 대기", "에이전트에서", "나에게서", "모두 읽음으로 표시", "긴급 정지"],
        "es": ["Notificaciones", "En preparación", "Sin leer", "Esperando tu respuesta", "Del agente", "De ti", "Marcar todo como leído", "Parada de emergencia"],
        "fr": ["Notifications", "En préparation", "Non lu", "En attente de votre réponse", "De l'agent", "De vous", "Tout marquer comme lu", "Arrêt d'urgence"],
        "de": ["Benachrichtigungen", "In Vorbereitung", "Ungelesen", "Wartet auf Ihre Eingabe", "Vom Agenten", "Von Ihnen", "Alle als gelesen markieren", "Notstopp"],
        "pt": ["Notificações", "Em preparação", "Não lido", "Aguardando sua resposta", "Do agente", "De você", "Marcar tudo como lido", "Parada de emergência"],
        "ru": ["Уведомления", "Готовится", "Непрочитано", "Ожидает вашего ответа", "От агента", "От вас", "Отметить все как прочитанные", "Аварийная остановка"],
        "ar": ["الإشعارات", "قيد التحضير", "غير مقروء", "بانتظار ردك", "من الوكيل", "منك", "وضع علامة مقروء على الكل", "إيقاف طارئ"],
        "hi": ["सूचनाएँ", "तैयारी में", "अपठित", "आपके जवाब की प्रतीक्षा", "एजेंट से", "आपसे", "सभी को पढ़ा हुआ चिह्नित करें", "आपातकालीन रोक"],
        "id": ["Notifikasi", "Sedang disiapkan", "Belum dibaca", "Menunggu masukan Anda", "Dari agen", "Dari Anda", "Tandai semua dibaca", "Berhenti darurat"],
        "vi": ["Thông báo", "Đang chuẩn bị", "Chưa đọc", "Đang chờ bạn trả lời", "Từ tác nhân", "Từ bạn", "Đánh dấu tất cả đã đọc", "Dừng khẩn cấp"],
        "th": ["การแจ้งเตือน", "กำลังเตรียม", "ยังไม่อ่าน", "รอการตอบกลับของคุณ", "จากเอเจนต์", "จากคุณ", "ทำเครื่องหมายว่าอ่านทั้งหมด", "หยุดฉุกเฉิน"],
        "tr": ["Bildirimler", "Hazırlanıyor", "Okunmadı", "Yanıtınızı bekliyor", "Ajandan", "Sizden", "Tümünü okundu işaretle", "Acil durdurma"],
    ]
}
