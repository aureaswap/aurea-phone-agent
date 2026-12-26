// クラウドWindows inside AUREA Dive, 準備中
// (2026-12-26). Named machines (自分のPC /
// クラウドWindows / クラウドLinux / 自分のMac)
// switchable from the phone, with power, screen,
// talk-to-operate, approval card, emergency stop,
// file hand-off and usage/credit surfaces.
//
// Honest state: no real machine is contracted and
// nothing is connected yet. Real machines are 0,
// every machine status is 準備中 (起動中 / 停止中
// are defined for later and never faked), shown
// screens and the approval card are labelled
// サンプル, and nothing starts, stops, sends or
// executes. Prices are the existing dedicated-PC
// server plans, unchanged; no new price is made.
// Mac is own-Mac remote only: cloud rental of a
// Mac is not allowed under the platform terms.
import Foundation

enum AureaCloudWindows {
    static let title = "クラウドWindows"
    static let preparing = "準備中"
    static let note =
        "スマホからクラウドのWindowsを使う入口です。"
        + "実配線は準備中で、実マシンはまだ0台・実接続はありません。"
        + "表示見本はサンプルで、起動・停止・操作・"
        + "ファイルの受け渡しはしません。"
    static let sampleLabel =
        "サンプル表示（実マシン・実画面ではありません）"
    static let screenSampleLabel =
        "画面表示（サンプル表示・実画面ではありません）"
    static let macNote =
        "Macは自分のMacの遠隔利用のみです。"
        + "クラウドでのMac貸し出しは規約上不可です。"
    static let usageLine =
        "使用時間とクレジット：実データはまだありません（準備中）。"
    static let approvalTitle = "承認が必要です（サンプル）"
    static let approvalSample =
        "サンプル：選択中のマシンでファイルを開く操作"
    static let approveLabel = "許可する"
    static let denyLabel = "許可しない"
    static let selectedMachineKey =
        "aurea_cloud_windows_selected_machine"
    static let defaultMachineId = "cloud_windows"

    /// Machine status. 起動中 / 停止中 are defined
    /// for the real connection; the actual status
    /// of every machine is 準備中 only for now.
    enum MachineStatus: String, CaseIterable {
        case preparing, running, stopped
        var label: String {
            switch self {
            case .preparing: return "準備中"
            case .running: return "起動中"
            case .stopped: return "停止中"
            }
        }
    }

    struct Machine: Equatable, Identifiable {
        let id: String
        let name: String
        let detail: String
        /// Whether this kind may be offered as a
        /// cloud rental at all (Mac: never).
        let cloudRentalAllowed: Bool
        /// Existing plan ids this machine maps to.
        let planIds: [String]
        let status: MachineStatus
    }

    static let machines: [Machine] = [
        Machine(
            id: "own_pc", name: "自分のPC",
            detail: "自分のPCをスマホから遠隔で使う",
            cloudRentalAllowed: false, planIds: [],
            status: .preparing),
        Machine(
            id: "cloud_windows", name: "クラウドWindows",
            detail: "スマホからクラウドのWindowsを使う",
            cloudRentalAllowed: true,
            planIds: ["windows_standard"],
            status: .preparing),
        Machine(
            id: "cloud_linux", name: "クラウドLinux",
            detail: "スマホからクラウドのLinuxを使う",
            cloudRentalAllowed: true,
            planIds: ["linux_minimum", "linux_standard"],
            status: .preparing),
        Machine(
            id: "own_mac", name: "自分のMac",
            detail: "自分のMacを遠隔で使うのみ。"
                + "クラウド貸し出しは規約上不可",
            cloudRentalAllowed: false, planIds: [],
            status: .preparing),
    ]

    static func machine(forId id: String?) -> Machine {
        machines.first { $0.id == id }
            ?? machines.first { $0.id == defaultMachineId }!
    }

    /// Existing dedicated-PC server plans, as-is.
    /// No new price is created here.
    struct Plan: Equatable, Identifiable {
        let id: String
        let name: String
        let setupUSD: Int
        let monthlyUSD: Int
        let monthlyCredits: Int
        /// Machine this plan corresponds to.
        let machineId: String
        var priceLine: String {
            "初期$\(setupUSD)／月$\(monthlyUSD)"
                + "／毎月\(monthlyCredits)クレジット"
        }
    }

    static let plans: [Plan] = [
        Plan(id: "linux_minimum", name: "Linux最小",
             setupUSD: 49, monthlyUSD: 29,
             monthlyCredits: 10,
             machineId: "cloud_linux"),
        Plan(id: "linux_standard", name: "Linux標準",
             setupUSD: 49, monthlyUSD: 49,
             monthlyCredits: 34,
             machineId: "cloud_linux"),
        Plan(id: "windows_standard", name: "Windows標準",
             setupUSD: 99, monthlyUSD: 99,
             monthlyCredits: 100,
             machineId: "cloud_windows"),
    ]

    static func plans(forMachine machine: Machine) -> [Plan] {
        plans.filter { machine.planIds.contains($0.id) }
    }

    /// 16言語ラベル（画面は既存画面と同じく日本語表示）。
    static let labels: [String: [String]] = [
        "en": ["Cloud Windows", "In preparation", "Start", "Stop", "Transfer files", "Emergency stop"],
        "ja": ["クラウドWindows", "準備中", "起動する", "停止する", "ファイルを受け渡す", "緊急停止"],
        "zh-cn": ["云端Windows", "准备中", "启动", "停止", "传输文件", "紧急停止"],
        "zh-tw": ["雲端Windows", "準備中", "啟動", "停止", "傳輸檔案", "緊急停止"],
        "ko": ["클라우드 Windows", "준비 중", "시작하기", "중지하기", "파일 주고받기", "긴급 정지"],
        "es": ["Windows en la nube", "En preparación", "Iniciar", "Detener", "Transferir archivos", "Parada de emergencia"],
        "fr": ["Windows cloud", "En préparation", "Démarrer", "Arrêter", "Transférer des fichiers", "Arrêt d'urgence"],
        "de": ["Cloud-Windows", "In Vorbereitung", "Starten", "Stoppen", "Dateien übertragen", "Notstopp"],
        "pt": ["Windows na nuvem", "Em preparação", "Iniciar", "Parar", "Transferir arquivos", "Parada de emergência"],
        "ru": ["Облачный Windows", "Готовится", "Запустить", "Остановить", "Передача файлов", "Аварийная остановка"],
        "ar": ["Windows السحابي", "قيد التحضير", "تشغيل", "إيقاف", "نقل الملفات", "إيقاف طارئ"],
        "hi": ["क्लाउड Windows", "तैयारी में", "शुरू करें", "रोकें", "फ़ाइल भेजें-लें", "आपातकालीन रोक"],
        "id": ["Windows cloud", "Sedang disiapkan", "Mulai", "Berhenti", "Transfer file", "Berhenti darurat"],
        "vi": ["Windows đám mây", "Đang chuẩn bị", "Khởi động", "Dừng", "Chuyển tệp", "Dừng khẩn cấp"],
        "th": ["Windows บนคลาวด์", "กำลังเตรียม", "เริ่ม", "หยุด", "โอนไฟล์", "หยุดฉุกเฉิน"],
        "tr": ["Bulut Windows", "Hazırlanıyor", "Başlat", "Durdur", "Dosya aktar", "Acil durdurma"],
    ]

    // どこでも同じ環境 (2026-12-26, 準備中):
    // スマホ / Windows / クラウドで設定・会話・
    // ファイル・承認状態をそろえる設計と入口。
    // 実同期・実引き継ぎの配線はまだ無く、同期済みの
    // 実データは無い（数字を作らない）。選択中マシンと
    // 引き継ぎ先の選択だけが端末内に実保存される。
    static let sameEnvTitle = "どこでも同じ環境"
    static let sameEnvNote =
        "スマホ・Windows・クラウドで、設定・会話・"
        + "ファイル・承認状態を同じにそろえる入口です。"
        + "実同期・実引き継ぎは準備中で、同期済みの"
        + "実データはまだありません。表示見本はサンプルです。"
    static let sameEnvSample =
        "サンプル表示（同期済み・引き継ぎ済みではありません）"
    static let sameEnvSecretNote =
        "パスワードなどの秘密情報は平文で同期しません。"
        + "保管庫の暗号文だけを扱う既存の形を前提にします（準備中）。"
    static let handoffReapproveNote =
        "承認状態は引き継いでも実行許可にはなりません。"
        + "引き継ぎ先で改めて1回ごとの承認が必要です。"
    static let handoffDestinationKey =
        "aurea_cloud_windows_handoff_destination"

    struct Surface: Equatable, Identifiable {
        let id: String
        let name: String
        let detail: String
    }

    /// 同じ環境にする3つの面。マシン名は既存4件と対応。
    static let surfaces: [Surface] = [
        Surface(id: "phone", name: "スマホ（AUREA Dive）",
                detail: "話しかける・承認する・緊急停止する面"),
        Surface(id: "windows",
                name: "Windows（自分のPC／クラウドWindows）",
                detail: "作業する面。名前付きマシンで切り替え"),
        Surface(id: "cloud",
                name: "クラウド（クラウドWindows／クラウドLinux）",
                detail: "どこからでも同じ続きを開く面（準備中）"),
    ]

    struct SyncDomain: Equatable, Identifiable {
        let id: String
        let name: String
        let what: String
        let conflictRule: String
    }

    /// 同期する4領域と、ぶつかった時の決め方（設計・準備中）。
    static let syncDomains: [SyncDomain] = [
        SyncDomain(id: "settings", name: "設定",
                   what: "言語・声・承認の既定・緊急停止の状態",
                   conflictRule:
                    "最後に変更した端末の設定を優先する予定です"),
        SyncDomain(id: "conversation", name: "会話",
                   what: "会話の続きと作業の文脈",
                   conflictRule:
                    "会話は追記のみで、消したり上書きしたりしません"),
        SyncDomain(id: "files", name: "ファイル",
                   what: "作業ファイルと受け渡した結果",
                   conflictRule:
                    "同名でぶつかったら上書きせず確認を出します"),
        SyncDomain(id: "approval", name: "承認状態",
                   what: "何を許可・不許可にしたかの記録",
                   conflictRule: handoffReapproveNote),
    ]

    /// セッション引き継ぎの手順（設計・準備中）。
    static let handoffSteps: [String] = [
        "1. 今のマシンと作業の続きを確認する（サンプル）",
        "2. 引き継ぎ先を名前付きマシンから選ぶ",
        "3. 「入力待ち・承認」で許可する／許可しないを選ぶ",
        "4. 引き継ぎ先で同じ続きを開く（準備中・実行しません）",
    ]

    /// 16言語ラベル（画面は既存画面と同じく日本語表示）。
    static let sameEnvLabels: [String: [String]] = [
        "en": ["Same environment everywhere", "Settings", "Conversation", "Files", "Approval state", "Session handoff"],
        "ja": ["どこでも同じ環境", "設定", "会話", "ファイル", "承認状態", "セッション引き継ぎ"],
        "zh-cn": ["处处相同的环境", "设置", "对话", "文件", "批准状态", "会话交接"],
        "zh-tw": ["處處相同的環境", "設定", "對話", "檔案", "核准狀態", "工作階段交接"],
        "ko": ["어디서나 같은 환경", "설정", "대화", "파일", "승인 상태", "세션 이어받기"],
        "es": ["El mismo entorno en todas partes", "Ajustes", "Conversación", "Archivos", "Estado de aprobación", "Traspaso de sesión"],
        "fr": ["Le même environnement partout", "Réglages", "Conversation", "Fichiers", "État d'approbation", "Reprise de session"],
        "de": ["Überall dieselbe Umgebung", "Einstellungen", "Gespräch", "Dateien", "Genehmigungsstatus", "Sitzungsübergabe"],
        "pt": ["O mesmo ambiente em todo lugar", "Configurações", "Conversa", "Arquivos", "Estado de aprovação", "Transferência de sessão"],
        "ru": ["Одна среда везде", "Настройки", "Разговор", "Файлы", "Статус подтверждения", "Передача сессии"],
        "ar": ["نفس البيئة في كل مكان", "الإعدادات", "المحادثة", "الملفات", "حالة الموافقة", "تسليم الجلسة"],
        "hi": ["हर जगह एक ही माहौल", "सेटिंग", "बातचीत", "फ़ाइलें", "अनुमोदन स्थिति", "सत्र सौंपना"],
        "id": ["Lingkungan yang sama di mana saja", "Pengaturan", "Percakapan", "Berkas", "Status persetujuan", "Serah terima sesi"],
        "vi": ["Cùng một môi trường ở mọi nơi", "Cài đặt", "Cuộc trò chuyện", "Tệp", "Trạng thái phê duyệt", "Bàn giao phiên"],
        "th": ["สภาพแวดล้อมเดียวกันทุกที่", "การตั้งค่า", "บทสนทนา", "ไฟล์", "สถานะการอนุมัติ", "ส่งต่อเซสชัน"],
        "tr": ["Her yerde aynı ortam", "Ayarlar", "Sohbet", "Dosyalar", "Onay durumu", "Oturum devri"],
    ]

    enum Action: Equatable {
        case power, operate, fileSend, fileReceive
        case sync, handoff
    }

    enum Gate: Equatable {
        case blockedEmergencyStop
        case blockedEmptyInput
        case blockedNoApproval
        case blockedSameMachine
        case readyPreparing
    }

    /// 同期の入口: 緊急停止と未承認では同期しない。
    static func syncGate(
        approved: Bool, emergencyStopped: Bool
    ) -> Gate {
        if emergencyStopped { return .blockedEmergencyStop }
        if !approved { return .blockedNoApproval }
        return .readyPreparing
    }

    /// セッション引き継ぎ: 同じマシン同士・未承認・
    /// 緊急停止では引き継がない。
    static func handoffGate(
        fromMachineId: String, toMachineId: String,
        approved: Bool, emergencyStopped: Bool
    ) -> Gate {
        if emergencyStopped { return .blockedEmergencyStop }
        if fromMachineId == toMachineId {
            return .blockedSameMachine
        }
        if !approved { return .blockedNoApproval }
        return .readyPreparing
    }

    static func syncNotice(_ gate: Gate) -> String {
        if gate == .readyPreparing {
            return "確認できました。実同期の配線が終わるまで"
                + "同期はしません（準備中）。"
                + "同期済みの実データはまだありません。"
        }
        return gateNotice(gate, action: .sync)
    }

    static func handoffNotice(
        _ gate: Gate, from: Machine, to: Machine
    ) -> String {
        switch gate {
        case .readyPreparing:
            return from.name + "から" + to.name
                + "へのセッション引き継ぎを確認しました。"
                + "実配線が終わるまで引き継ぎはしません（準備中）。"
                + handoffReapproveNote
        case .blockedSameMachine:
            return "引き継ぎ先が今のマシンと同じです。"
                + "別のマシンを選んでください。"
        default:
            return gateNotice(gate, action: .handoff)
        }
    }

    /// Every action goes through this gate:
    /// emergency stop blocks power, operation and
    /// files alike, and nothing runs without the
    /// per-action approval. Even then the result
    /// is only readyPreparing: nothing executes
    /// until a real machine is contracted.
    static func gate(
        action: Action, hasInput: Bool = true,
        approved: Bool, emergencyStopped: Bool
    ) -> Gate {
        if emergencyStopped {
            return .blockedEmergencyStop
        }
        if action == .operate && !hasInput {
            return .blockedEmptyInput
        }
        if !approved { return .blockedNoApproval }
        return .readyPreparing
    }

    static func gateNotice(
        _ gate: Gate, action: Action
    ) -> String {
        switch gate {
        case .blockedEmergencyStop:
            return "緊急停止中です。"
                + "起動・操作・ファイル受け渡しはしません。"
        case .blockedEmptyInput:
            return "操作の内容を入力してください。"
        case .blockedNoApproval:
            return "承認が必要です。"
                + "承認なしでは操作できません（準備中）。"
        case .blockedSameMachine:
            return "引き継ぎ先が今のマシンと同じです。"
                + "別のマシンを選んでください。"
        case .readyPreparing:
            switch action {
            case .power:
                return "実サーバー未契約のため"
                    + "起動・停止はしません（準備中）。"
            case .operate:
                return "確認できました。実接続が終わるまで"
                    + "送信・操作はしません（準備中）。"
            case .fileSend, .fileReceive:
                return "実接続が終わるまで"
                    + "ファイルの受け渡しはしません（準備中）。"
            case .sync:
                return "実同期の配線が終わるまで"
                    + "同期はしません（準備中）。"
            case .handoff:
                return "実配線が終わるまで"
                    + "引き継ぎはしません（準備中）。"
            }
        }
    }

    static func emergencyLine(
        emergencyStopped: Bool
    ) -> String {
        emergencyStopped
            ? "緊急停止中です。起動・操作・"
                + "ファイル受け渡しは全て止まっています。"
            : "緊急停止はかかっていません。"
                + "緊急停止中は起動・操作・"
                + "ファイル受け渡しが全て止まります。"
    }
}
