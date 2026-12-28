// 各エージェントが複数PC・ブラウザを持つ形
// inside AUREA Dive, 準備中 (2026-12-27).
// Same shape as the Web core
// (aurea-agent-fleet-2026-12-27/agent-fleet-core.mjs):
// every agent owns several machines (Windows /
// Linux PC, browser, iPhone, Android, cloud),
// switchable, routed by capability, with a task
// queue and status display.
//
// Honest state: no real machine is connected yet.
// Registration never marks a machine online; only
// a real verified connection may (markVerifiedOnline
// with verified == true), and nothing in this app
// calls it yet, so every machine stays 準備中・
// 未接続. State-changing work waits for approval,
// emergency stop blocks new work and stops running
// work, secret-shaped fields are refused, and an
// agent can never use another agent's machine.
// State is stored on this device only.
import Foundation

enum AureaAgentFleet {
    static let title = "エージェントごとのPC・ブラウザ"
    static let virtualTitle = "仮想スマホ・仮想Windows・仮想サーバー・ブラウザ"
    static let virtualNote = "実機がなくてもエージェントごとに仮想端末を持たせる形です。素材生成→版違い→予約→反応分析の循環を公式アカウントだけで回し、投稿は承認待ち。複製アカウント量産・規約違反の自動投稿は提供しません。実ホスト割当は準備中・未割当です。"
    static let marketWorksTitle = "Market / Works（出品・受注）"
    static let marketWorksNote = "Diveの中でMarket（エージェント・AI・ソースコード販売）とWorks（仕事・受注）を連動。値段は出品者が決め、無料出品も可。表記は日本円・他通貨も選択可。収益はクレジット、紹介還元につながります（料率未確定、収益保証なし）。公開・受注・精算は準備中です。"
    static let creatorTitle = "Diveクリエイター"
    static let creatorNote = "Diveの中で出品できる場所です。運営はカテゴリーを作るだけで、エージェント・素材・テンプレートはあなたが作って公開する形です。Diveの中はクレジット、aureaswap.comではAURで自動分割。エージェント利用料は先にもらう形で、外部の売上を追わず利用料の先取りに寄せます。エージェント貸し借り部屋と、収益の一部を紹介者に還元する形も入ります（料率は仮・未確定）。公開・審査・精算は準備中です。"
    static let openChatRevenueTitle = "オープンチャットの収益"
    static let openChatRevenueNote = "オープンチャットを作って参加者が増えるほど、部屋全体で学習されたトークンが蓄積され、その分が部屋へ還元される形です。配分は管理人が決めます。参加者全員に配っても、管理人が受け取っても、割合を管理人が決めてもかまいません。Diveの中はクレジット、aureaswap.comではAUR。全部の導線をマネタイズにつなげますが、無料で試せて小さい金額から続けられる形です。実付与は準備中で、収益の保証はありません。"
    static let learnTitle = "Dive／Windowsで学習させる"
    static let learnNote = "Diveの中でもWindowsの中でも、あなたがAUREAに教えられます。間違えた問題だけ集めて再学習する、よく聞かれる質問を先に学ぶ、重複を先に消す、答えを再利用する、の4つで効率よく学びます。いい内容であれば👍、よくない内容であれば👎を積極的に押してください。押すと学習され、超少量のクレジット（1回0.001・1日20回まで）が付きます（付与は準備中）。👎の回答は間違えた問題へ集まります。間違えた回答の一覧はAIテストとして出題され、正解で家が建築されていきます。家とコミュニティのレベルはLv.1〜99でEXPとゲージ付きです。サーバー側の学習と端末間の同期は準備中です。"
    static let preparing = "準備中"
    static let note =
        "エージェントごとにPC・ブラウザ・スマホを"
        + "複数割り当てて切り替える入口です。"
        + "実端末はまだ未接続で、全ての端末の状態は"
        + "準備中・未接続です。登録だけでは"
        + "オンライン表示にはなりません。"
    static let storageKey = "aurea_agent_fleet_state_v1"
    static let secretNote =
        "パスワード・トークン・APIキーなどの"
        + "秘密情報はここに入力・保存しません。"
    static let approvalNote =
        "送信・購入・削除などの状態変更は"
        + "承認待ちになります。承認なしでは実行しません。"
    // Screen peek (2026-12-27, 準備中): from a
    // machine / task row, look at that machine's
    // screen. No real frame source is connected yet,
    // so peek NEVER shows a sample or fake screen.
    static let peekLabel = "画面を覗く"
    static let peekNoFrame =
        "実画面は表示されていません"
        + "（サンプル画面も出しません）。"
    static let peekSafety: [String] = [
        "パスワード入力欄など秘密情報が映る画面は"
            + "遮断・マスクします。秘密情報はここに"
            + "入力・保存しません。",
        "覗く画面から操作はできません。送信・購入・"
            + "削除などの状態変更は承認待ちのままで、"
            + "承認なしでは実行しません。",
        "緊急停止を押すと、覗く表示もその場で"
            + "遮断されます。",
    ]

    /// Peek verdict for one machine (optionally via
    /// one of its tasks). canView stays false until a
    /// real verified frame source exists.
    struct ScreenPeek: Equatable {
        var ok: Bool
        var reason: String?
        var state: String
        var canView: Bool
        var agentName: String
        var machineLabel: String
        var kind: Kind?
        var online: Bool
        var taskTitle: String?
        var taskStatus: TaskStatus?
        var guide: String
        var stateLabel: String {
            switch state {
            case "blocked_emergency_stop":
                return "緊急停止中のため遮断されています"
            case "preparing_not_connected":
                return "準備中・未接続です"
            case "awaiting_approval":
                return "承認待ちです。承認されるまで"
                    + "画面表示も含めて進みません"
            case "frame_source_preparing":
                return "接続済みでも、画面を受け取る"
                    + "経路は準備中です"
            default:
                return "準備中です"
            }
        }
    }

    /// 16言語ラベル（画面は既存画面と同じく日本語表示）。
    static let labels: [String: [String]] = [
        "en": ["PCs & browsers per agent", "In preparation", "Switch", "Add PC / browser", "Delegate work", "Emergency stop"],
        "ja": ["エージェントごとのPC・ブラウザ", "準備中", "切り替える", "PC・ブラウザを追加", "作業を任せる", "緊急停止"],
        "zh-cn": ["每个智能体的电脑与浏览器", "准备中", "切换", "添加电脑/浏览器", "委托任务", "紧急停止"],
        "zh-tw": ["每個代理的電腦與瀏覽器", "準備中", "切換", "新增電腦/瀏覽器", "委派工作", "緊急停止"],
        "ko": ["에이전트별 PC·브라우저", "준비 중", "전환", "PC·브라우저 추가", "작업 맡기기", "긴급 정지"],
        "es": ["PC y navegadores por agente", "En preparación", "Cambiar", "Añadir PC / navegador", "Delegar trabajo", "Parada de emergencia"],
        "fr": ["PC et navigateurs par agent", "En préparation", "Basculer", "Ajouter un PC / navigateur", "Déléguer un travail", "Arrêt d'urgence"],
        "de": ["PCs & Browser pro Agent", "In Vorbereitung", "Wechseln", "PC / Browser hinzufügen", "Arbeit übergeben", "Notstopp"],
        "pt": ["PCs e navegadores por agente", "Em preparação", "Alternar", "Adicionar PC / navegador", "Delegar trabalho", "Parada de emergência"],
        "ru": ["ПК и браузеры каждого агента", "Готовится", "Переключить", "Добавить ПК / браузер", "Поручить работу", "Аварийная остановка"],
        "ar": ["أجهزة ومتصفحات كل وكيل", "قيد التحضير", "تبديل", "إضافة جهاز / متصفح", "تفويض العمل", "إيقاف طارئ"],
        "hi": ["हर एजेंट के PC व ब्राउज़र", "तैयारी में", "बदलें", "PC / ब्राउज़र जोड़ें", "काम सौंपें", "आपातकालीन रोक"],
        "id": ["PC & browser per agen", "Sedang disiapkan", "Beralih", "Tambah PC / browser", "Serahkan pekerjaan", "Berhenti darurat"],
        "vi": ["PC & trình duyệt theo tác nhân", "Đang chuẩn bị", "Chuyển đổi", "Thêm PC / trình duyệt", "Giao việc", "Dừng khẩn cấp"],
        "th": ["PC และเบราว์เซอร์ของแต่ละเอเจนต์", "กำลังเตรียม", "สลับ", "เพิ่ม PC / เบราว์เซอร์", "มอบหมายงาน", "หยุดฉุกเฉิน"],
        "tr": ["Ajan başına PC ve tarayıcılar", "Hazırlanıyor", "Değiştir", "PC / tarayıcı ekle", "İş devret", "Acil durdurma"],
    ]

    enum Kind: String, CaseIterable, Codable {
        case windowsPc = "windows-pc"
        case linuxPc = "linux-pc"
        case browser
        case iphone
        case android
        case cloud
        case virtualPhone = "virtual-phone"
        case virtualWindows = "virtual-windows"
        case virtualServer = "virtual-server"
        var label: String {
            switch self {
            case .windowsPc: return "Windows PC"
            case .linuxPc: return "Linux PC"
            case .browser: return "ブラウザ"
            case .iphone: return "iPhone"
            case .android: return "Android"
            case .cloud: return "クラウドPC"
            case .virtualPhone: return "仮想スマホ"
            case .virtualWindows: return "仮想Windows"
            case .virtualServer: return "仮想サーバー"
            }
        }
        var icon: String {
            switch self {
            case .windowsPc, .linuxPc: return "desktopcomputer"
            case .browser: return "safari"
            case .iphone, .android: return "iphone"
            case .cloud, .virtualServer: return "cloud"
            case .virtualPhone: return "iphone"
            case .virtualWindows: return "desktopcomputer"
            }
        }
        var defaultCapabilities: [String] {
            switch self {
            case .windowsPc, .linuxPc: return ["pc", "browser"]
            case .browser: return ["browser"]
            case .iphone, .android: return ["phone"]
            case .cloud: return ["pc", "browser", "cloud"]
            case .virtualPhone: return ["phone", "browser"]
            case .virtualWindows: return ["pc", "browser", "windows-app"]
            case .virtualServer: return ["pc", "browser", "cloud", "always-on"]
            }
        }
        /// Last connection step for this device kind:
        /// a本人操作 on that device. Until it is done
        /// (and verified), the machine stays 準備中・未接続.
        var connectionGuide: String {
            switch self {
            case .windowsPc:
                return "接続の最後の1点：そのWindows PC側で"
                    + "AUREA Windows AI（拡張）を読み込み直し、"
                    + "接続を許可する本人操作です。"
                    + "それまでは準備中・未接続です。"
            case .linuxPc:
                return "接続の最後の1点：そのLinux PC側で"
                    + "接続を許可する本人操作です。"
                    + "それまでは準備中・未接続です。"
            case .browser:
                return "接続の最後の1点：そのブラウザ側で"
                    + "AUREA拡張を読み込み直し、接続を"
                    + "許可する本人操作です。"
                    + "それまでは準備中・未接続です。"
            case .iphone:
                return "接続の最後の1点：そのiPhone側で"
                    + "画面共有を開始する本人操作です"
                    + "（開始までは実測済み、画面を受け取って"
                    + "表示する一続きは未検証・準備中）。"
            case .android:
                return "接続の最後の1点：そのAndroid側で"
                    + "ユーザー補助を許可する本人操作です。"
                    + "それまでは準備中・未接続です。"
            case .cloud:
                return "接続の最後の1点：クラウドPCを起動して"
                    + "接続を許可する本人操作です。"
                    + "それまでは準備中・未接続です。"
            case .virtualPhone, .virtualWindows, .virtualServer:
                return "実ホストの割当・契約は準備中です。"
                    + "割り当てられるまでは準備中・未割当で、"
                    + "稼働中とは表示しません。公式アカウント"
                    + "のみで、投稿は承認待ちに入ります。"
            }
        }
    }

    enum MachineStatus: String, Codable {
        case preparing, online
        var label: String {
            self == .online ? "オンライン" : "準備中・未接続"
        }
    }

    enum TaskStatus: String, Codable {
        case awaitingApproval = "awaiting_approval"
        case queuedPreparing = "queued_preparing"
        case running, stopped, completed, failed
        var label: String {
            switch self {
            case .awaitingApproval: return "承認待ち"
            case .queuedPreparing: return "待機中（準備中・未接続）"
            case .running: return "実行中"
            case .stopped: return "停止"
            case .completed: return "完了"
            case .failed: return "失敗"
            }
        }
    }

    struct Machine: Equatable, Identifiable, Codable {
        var id: String
        var agentId: String
        var kind: Kind
        var label: String
        var capabilities: [String]
        var online: Bool
        var status: MachineStatus
    }

    struct Agent: Equatable, Identifiable, Codable {
        var id: String
        var name: String
        var machineIds: [String]
        var activeMachineId: String?
    }

    struct FleetTask: Equatable, Identifiable, Codable {
        var id: String
        var agentId: String
        var machineId: String
        var title: String
        var stateChanging: Bool
        var status: TaskStatus
        /// Epoch seconds. Optional so state saved
        /// before timestamps existed still decodes
        /// (shown as 時刻不明 in the work history).
        var createdAt: Double? = nil
        var updatedAt: Double? = nil
    }

    /// Result of a fleet operation: ok, or a reason
    /// code matching the Web core.
    struct Outcome: Equatable {
        var ok: Bool
        var reason: String?
        static let success = Outcome(ok: true, reason: nil)
        static func fail(_ reason: String) -> Outcome {
            Outcome(ok: false, reason: reason)
        }
        var notice: String {
            if ok { return "受け付けました（準備中・未接続）。" }
            switch reason {
            case "emergency_stop":
                return "緊急停止中です。新規の作業は受け付けません。"
            case "secret_field_rejected":
                return "秘密情報の項目は受け付けません。"
                    + "パスワード等は入力しないでください。"
            case "not_owned_by_agent":
                return "その端末はこのエージェントのものではありません。"
            case "no_machine_assigned":
                return "割り当てられた端末がありません（準備中）。"
            case "label_required":
                return "端末の名前を入力してください。"
            case "title_required":
                return "作業の内容を入力してください。"
            case "verification_required":
                return "実機で接続を確認できるまで"
                    + "オンライン表示にはなりません（準備中）。"
            default:
                return "受け付けできませんでした（準備中）。"
            }
        }
    }

    struct Fleet: Equatable, Codable {
        var agents: [Agent] = []
        var machines: [Machine] = []
        var tasks: [FleetTask] = []
        var emergencyStop: Bool = false
        var seq: Int = 0

        func agent(_ id: String) -> Agent? {
            agents.first { $0.id == id }
        }
        func machine(_ id: String?) -> Machine? {
            guard let id else { return nil }
            return machines.first { $0.id == id }
        }
        func machines(of agent: Agent) -> [Machine] {
            // Look the agent up again so a stale copy
            // still sees machines added since.
            let ids = self.agent(agent.id)?.machineIds
                ?? agent.machineIds
            return ids.compactMap { machine($0) }
        }
        func tasks(of machine: Machine) -> [FleetTask] {
            tasks.filter { $0.machineId == machine.id }
        }
        var onlineCount: Int {
            machines.filter { $0.online }.count
        }

        private mutating func nextId(_ prefix: String) -> String {
            seq += 1
            return prefix + String(seq)
        }

        @discardableResult
        mutating func addAgent(name: String) -> Outcome {
            let trimmed = name.trimmingCharacters(
                in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                return .fail("name_required")
            }
            agents.append(Agent(
                id: nextId("ag"), name: trimmed,
                machineIds: [], activeMachineId: nil))
            return .success
        }

        /// Registration never marks a machine online:
        /// status stays 準備中・未接続 until a real
        /// verified connection (markVerifiedOnline).
        @discardableResult
        mutating func addMachine(
            agentId: String, kind: Kind, label: String,
            capabilities: [String]? = nil,
            extraFieldNames: [String] = []
        ) -> Outcome {
            guard let index = agents.firstIndex(
                where: { $0.id == agentId }) else {
                return .fail("agent_not_found")
            }
            if AureaAgentFleet.secretField(
                in: extraFieldNames) != nil {
                return .fail("secret_field_rejected")
            }
            let trimmed = label.trimmingCharacters(
                in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                return .fail("label_required")
            }
            let machine = Machine(
                id: nextId("mc"), agentId: agentId,
                kind: kind, label: trimmed,
                capabilities: capabilities
                    ?? kind.defaultCapabilities,
                online: false, status: .preparing)
            machines.append(machine)
            agents[index].machineIds.append(machine.id)
            if agents[index].activeMachineId == nil {
                agents[index].activeMachineId = machine.id
            }
            return .success
        }

        /// Online only ever comes from a real verified
        /// connection, never from registration. Nothing
        /// in the app calls this yet (準備中).
        @discardableResult
        mutating func markVerifiedOnline(
            machineId: String, verified: Bool
        ) -> Outcome {
            guard let index = machines.firstIndex(
                where: { $0.id == machineId }) else {
                return .fail("machine_not_found")
            }
            guard verified else {
                return .fail("verification_required")
            }
            machines[index].online = true
            machines[index].status = .online
            return .success
        }

        @discardableResult
        mutating func switchActive(
            agentId: String, machineId: String
        ) -> Outcome {
            guard let index = agents.firstIndex(
                where: { $0.id == agentId }),
                  let machine = machine(machineId),
                  machine.agentId == agentId else {
                return .fail("not_owned_by_agent")
            }
            agents[index].activeMachineId = machineId
            return .success
        }

        /// Delegate work: explicit machine > active
        /// machine > any owned machine with the needed
        /// capability. State-changing work waits for
        /// approval; offline machines only queue as
        /// 待機中（準備中・未接続）and never run.
        @discardableResult
        mutating func enqueueTask(
            agentId: String, title: String,
            stateChanging: Bool,
            machineId: String? = nil,
            capability: String? = nil,
            extraFieldNames: [String] = [],
            now: Double = Date().timeIntervalSince1970
        ) -> Outcome {
            if emergencyStop {
                return .fail("emergency_stop")
            }
            guard let agent = agent(agentId) else {
                return .fail("agent_not_found")
            }
            if AureaAgentFleet.secretField(
                in: extraFieldNames) != nil {
                return .fail("secret_field_rejected")
            }
            let trimmed = title.trimmingCharacters(
                in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                return .fail("title_required")
            }
            var target: Machine?
            if let machineId {
                guard let owned = machine(machineId),
                      owned.agentId == agentId else {
                    return .fail("not_owned_by_agent")
                }
                target = owned
            }
            if target == nil {
                target = machine(agent.activeMachineId)
            }
            if let capability,
               target?.capabilities.contains(capability)
                   != true {
                target = machines(of: agent).first {
                    $0.capabilities.contains(capability)
                } ?? target
            }
            guard let machine = target else {
                return .fail("no_machine_assigned")
            }
            let status: TaskStatus = stateChanging
                ? .awaitingApproval
                : (machine.online
                    ? .running : .queuedPreparing)
            tasks.append(FleetTask(
                id: nextId("tk"), agentId: agentId,
                machineId: machine.id,
                // Secret-shaped text is masked before
                // storage, never kept as typed.
                title: String(AureaSecretRedactor
                    .redact(trimmed).prefix(200)),
                stateChanging: stateChanging,
                status: status,
                createdAt: now, updatedAt: now))
            return .success
        }

        @discardableResult
        mutating func approveTask(
            taskId: String,
            now: Double = Date().timeIntervalSince1970
        ) -> Outcome {
            if emergencyStop {
                return .fail("emergency_stop")
            }
            guard let index = tasks.firstIndex(
                where: { $0.id == taskId }) else {
                return .fail("task_not_found")
            }
            guard tasks[index].status == .awaitingApproval
            else {
                return .fail("not_awaiting_approval")
            }
            let online = machine(tasks[index].machineId)?
                .online == true
            tasks[index].status = online
                ? .running : .queuedPreparing
            tasks[index].updatedAt = now
            return .success
        }

        /// Real completion / failure, recorded only
        /// when work actually finishes or fails on a
        /// connected machine. Nothing in the app calls
        /// these yet (準備中・未接続): they exist so the
        /// work history can show real 完了 / 失敗 rows
        /// the moment execution is connected, instead
        /// of inventing them.
        @discardableResult
        mutating func finishTask(
            taskId: String, failed: Bool,
            now: Double = Date().timeIntervalSince1970
        ) -> Outcome {
            guard let index = tasks.firstIndex(
                where: { $0.id == taskId }) else {
                return .fail("task_not_found")
            }
            guard tasks[index].status == .running
                    || tasks[index].status
                        == .queuedPreparing else {
                return .fail("not_running")
            }
            tasks[index].status = failed
                ? .failed : .completed
            tasks[index].updatedAt = now
            return .success
        }

        /// Screen peek verdict. Emergency stop (fleet
        /// or app-wide) blocks it at once; an offline
        /// machine is honestly 準備中・未接続; approval-
        /// waiting work stays behind the gate; even a
        /// verified-online machine shows no invented
        /// frame while the frame source is 準備中.
        func peekScreen(
            machineId: String,
            taskId: String? = nil,
            appEmergencyStopped: Bool = false
        ) -> ScreenPeek {
            func refuse(_ reason: String) -> ScreenPeek {
                ScreenPeek(
                    ok: false, reason: reason,
                    state: "preparing", canView: false,
                    agentName: "", machineLabel: "",
                    kind: nil, online: false,
                    taskTitle: nil, taskStatus: nil,
                    guide: "")
            }
            guard let machine = machine(machineId) else {
                return refuse("machine_not_found")
            }
            var task: FleetTask?
            if let taskId {
                guard let found = tasks.first(
                    where: { $0.id == taskId }) else {
                    return refuse("task_not_found")
                }
                guard found.machineId == machineId else {
                    return refuse("task_not_on_machine")
                }
                task = found
            }
            let state: String
            if emergencyStop || appEmergencyStopped {
                state = "blocked_emergency_stop"
            } else if !machine.online {
                state = "preparing_not_connected"
            } else if task?.status == .awaitingApproval {
                state = "awaiting_approval"
            } else {
                state = "frame_source_preparing"
            }
            return ScreenPeek(
                ok: true, reason: nil, state: state,
                canView: false,
                agentName: agent(machine.agentId)?.name
                    ?? "",
                machineLabel: machine.label,
                kind: machine.kind,
                online: machine.online,
                taskTitle: task?.title,
                taskStatus: task?.status,
                guide: machine.kind.connectionGuide)
        }

        /// Emergency stop: no new work, running work
        /// stops. Approval-waiting work stays waiting.
        mutating func setEmergencyStop(
            _ on: Bool,
            now: Double = Date().timeIntervalSince1970
        ) {
            emergencyStop = on
            if on {
                for index in tasks.indices
                where tasks[index].status == .running {
                    tasks[index].status = .stopped
                    tasks[index].updatedAt = now
                }
            }
        }
    }

    /// Secret-shaped field names are refused, same
    /// pattern as the Web core.
    static func secretField(in names: [String]) -> String? {
        let needles = ["secret", "password", "passwd",
            "token", "api_key", "api-key", "apikey",
            "private_key", "private-key", ".env",
            "credential"]
        for name in names {
            let lower = name.lowercased()
            if needles.contains(where: { lower.contains($0) }) {
                return name
            }
        }
        return nil
    }

    /// Initial cards, same composition as the Web
    /// workspace: ヴェルト (Windows / Chrome / iPhone),
    /// ボルト (クラウドPC / ブラウザ),
    /// ナイト教授 (Linux / ブラウザ). All 準備中・未接続.
    static func defaultFleet() -> Fleet {
        var fleet = Fleet()
        let seed: [(String, [(Kind, String)])] = [
            ("ヴェルト", [
                (.windowsPc, "Windows PC"),
                (.browser, "Chrome"),
                (.iphone, "iPhone"),
            ]),
            ("ボルト", [
                (.cloud, "クラウドPC"),
                (.browser, "ブラウザ"),
            ]),
            ("ナイト教授", [
                (.linuxPc, "Linux PC"),
                (.browser, "ブラウザ"),
            ]),
        ]
        for (name, machines) in seed {
            fleet.addAgent(name: name)
            guard let agent = fleet.agents.last else {
                continue
            }
            for (kind, label) in machines {
                fleet.addMachine(
                    agentId: agent.id, kind: kind,
                    label: label)
            }
        }
        return fleet
    }

    // MARK: - On-device storage (this device only)

    static func encode(_ fleet: Fleet) -> Data? {
        try? JSONEncoder().encode(fleet)
    }

    static func decode(_ data: Data?) -> Fleet? {
        guard let data else { return nil }
        return try? JSONDecoder().decode(
            Fleet.self, from: data)
    }

    static func load(
        defaults: UserDefaults = .standard
    ) -> Fleet {
        decode(defaults.data(forKey: storageKey))
            ?? defaultFleet()
    }

    static func save(
        _ fleet: Fleet,
        defaults: UserDefaults = .standard
    ) {
        if let data = encode(fleet) {
            defaults.set(data, forKey: storageKey)
        }
    }
}
