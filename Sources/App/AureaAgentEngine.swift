// AUREA Phone Agent in-app loop (added 2026-12-19, Apache-2.0 fork
// modification). Instruction -> server judgement (/api/phone-agent)
// -> local safety gate -> board tap/type -> result ack. Mirrors the
// Android AgentEngine: the server judges, this loop never invents a
// tap. Approval prompts wait for the user in AureaAgentView; the
// emergency stop is always available and checked every step.
#if !LAB_PAD
import Foundation
import SwiftUI
import Combine

@MainActor
final class AureaAgentEngine: ObservableObject {
    struct PendingApproval: Identifiable {
        let id = UUID()
        let label: String
        let category: String
        /// Decision deadline (120s, Android v26 parity): the sheet
        /// counts down to it and expiry auto-rejects, so a stale
        /// approval can never execute later.
        let deadlineMs: Int64
    }

    @Published private(set) var running = false
    /// Build 32: true from a chat/attachment send until its
    /// reply is appended; the transcript shows 入力中 only then.
    @Published private(set) var typing = false
    // Build 53: chat and attachment typing are tracked
    // separately; either finishing must not hide the
    // other, and a cancelled attachment must not leave
    // 入力中 stuck on.
    private var chatTyping = false
    private var attachmentTyping = false
    private func refreshTyping() {
        typing = chatTyping || attachmentTyping
    }
    /// Build 37: sends made while running wait here.
    @Published private(set) var queuedGoals: [String] = []
    /// Build 51: chats the server could not answer, waiting
    /// for a manual resend (deduped, never auto-resent).
    /// Build 72: restored from this iPhone's storage on
    /// launch and persisted on every change, so closing
    /// the app no longer loses them.
    @Published private(set) var offlineQueued: [String]
    /// Offline / confidential mode (2026-12-27,
    /// preparing): real connectivity from
    /// NWPathMonitor, confidential toggle persisted
    /// on this iPhone only. In either state nothing
    /// is sent to the cloud; held work is proposed
    /// for approval after reconnect, never auto-run.
    let connectivity = AureaConnectivity()
    @Published var confidentialMode: Bool {
        didSet {
            UserDefaults.standard.set(
                confidentialMode,
                forKey: "aurea.confidentialMode")
        }
    }
    /// Local AI endpoint (2026-12-27, preparing):
    /// loopback / home-LAN base URL for confidential
    /// and offline conversation. Empty = 未接続・
    /// 準備中 (the default). Validation lives in
    /// AureaLocalAiClient; an external or credential-
    /// carrying URL is stored as typed but never
    /// used. This iPhone only, never uploaded.
    @Published var localAiUrl: String {
        didSet {
            UserDefaults.standard.set(
                localAiUrl,
                forKey: "aurea.localAiUrl")
        }
    }
    /// Kit-in-Dive (2026-12-28, preparing): local kit +
    /// learning kit inside the app. State stays on this
    /// iPhone (UserDefaults JSON); submit/sync/train
    /// never run from here.
    @Published private(set) var kitState:
        AureaKitInDive.State
    var kitStatusText: String {
        AureaKitInDive.statusLines(
            kitState, ramGb: Self.deviceRamGb,
            online: connectivity.state == .online,
            confidential: confidentialMode,
            modelReady: AureaOfflineModelStore.modelReady)
            .joined(separator: "\n")
    }
    static var deviceRamGb: Double {
        Double(ProcessInfo.processInfo.physicalMemory)
            / 1024 / 1024 / 1024
    }
    func persistKit() {
        UserDefaults.standard.set(
            AureaKitInDive.encode(kitState),
            forKey: "aurea.kitInDiveState")
        objectWillChange.send()
    }
    /// Kit commands run on this iPhone only; returns the
    /// reply when handled, nil for ordinary chat.
    func runKitCommand(_ text: String) -> String? {
        let result = AureaKitInDive.handleCommand(
            kitState, text: text, ramGb: Self.deviceRamGb,
            online: connectivity.state == .online,
            confidential: confidentialMode,
            emergencyStopped:
                AureaSafety.shared.emergencyStopped,
            modelReady: AureaOfflineModelStore.modelReady)
        if !result.handled { return nil }
        persistKit()
        return result.reply
    }
    /// Device-data AI (2026-12-28, preparing): file /
    /// table / screen-number text read on this iPhone
    /// only, per-category permission (default OFF) in
    /// UserDefaults; emergency stop blocks new reads and
    /// send/pay/delete/sign are never executed here.
    @Published private(set) var deviceDataState:
        AureaDeviceDataAi.State
    func runDeviceDataCommand(_ text: String) -> String? {
        let result = AureaDeviceDataAi.handleCommand(
            deviceDataState, text: text,
            emergencyStopped:
                AureaSafety.shared.emergencyStopped)
        if !result.handled { return nil }
        UserDefaults.standard.set(
            AureaDeviceDataAi.encode(deviceDataState),
            forKey: "aurea.deviceDataAiState")
        objectWillChange.send()
        return result.reply
    }
    var offlineBanner: String? {
        AureaOfflineMode.bannerText(
            connectivity: connectivity.state,
            confidential: confidentialMode,
            modelReady: AureaOfflineModelStore.modelReady,
            pendingCount: offlineQueued.count)
    }

    init() {
        offlineQueued = AureaOfflineQueue.decode(
            UserDefaults.standard.string(
                forKey: AureaOfflineQueue.storageKey))
        confidentialMode = UserDefaults.standard
            .bool(forKey: "aurea.confidentialMode")
        localAiUrl = UserDefaults.standard
            .string(forKey: "aurea.localAiUrl") ?? ""
        kitState = AureaKitInDive.decode(
            UserDefaults.standard
                .string(forKey: "aurea.kitInDiveState"))
        deviceDataState = AureaDeviceDataAi.decode(
            UserDefaults.standard
                .string(forKey: "aurea.deviceDataAiState"))
        // Republish connectivity changes so the
        // offline banner appears/disappears live.
        connectivityCancellable = connectivity
            .objectWillChange.sink { [weak self] _ in
                self?.objectWillChange.send()
            }
    }
    private var connectivityCancellable: AnyCancellable?

    private func persistOffline() {
        UserDefaults.standard.set(
            AureaOfflineQueue.encode(offlineQueued),
            forKey: AureaOfflineQueue.storageKey)
    }
    /// Build 58: on-device perf log (labels + ms only).
    @Published private(set) var perfLog: [String] = []
    /// Build 64: clarify choices / connect card / measured
    /// worked time for the latest assistant reply. Cleared
    /// when a new send starts; never persisted.
    @Published private(set) var latestChoices: [String] = []
    @Published private(set) var latestConnectCard:
        AureaConnectCard?
    @Published private(set) var latestWorkedMs: Int?
    private var lastSession: PilotSession?
    @Published private(set) var log: [String] = []
    /// Visible-operation stage (2026-12-25, preparing):
    /// the real step now executing, mirrored inside the
    /// app (cursor / ripple / typing). Nil outside a run;
    /// conversation never publishes one.
    @Published private(set) var visibleAction:
        AureaVisibleAction?
    @Published private(set) var status = "指示待ち"
    @Published var pendingApproval: PendingApproval?

    private let client = AureaServerClient()
    private var task: Task<Void, Never>?
    /// Serial chain for attachment server replies (build 29),
    /// independent of the operation task so attaching during a
    /// run still gets an answer and files answer in order.
    private var attachmentTask: Task<Void, Never>?
    /// Build 47: newest send generation (stale-reply gate).
    private var replyGeneration = 0
    private var approvalContinuation: CheckedContinuation<Bool, Never>?
    /// One UUID per run intent; pair retries reuse it (no double charge).
    private var lastIntentKey: String?
    private var lastIntentGoal: String?
    /// 代わりに動く (2026-12-26): a work goal blocked by
    /// screen-share OFF / emergency stop, or failed, stays
    /// pending so 「始めて」 or the one-tap choice starts
    /// it as soon as the device is connected. Cleared on
    /// start, success, user stop and emergency stop.
    private var pendingProactiveGoal: String?
    // Deterministic action-safety state (2026-12-20,
    // AureaActionGuard): approvals bound to one concrete action +
    // screen, unknown outcomes never auto-retried, completion
    // requires recorded evidence. Reset per run in run().
    private var ledger = AureaActionGuard.Ledger()
    private var evidence = AureaActionGuard.EvidenceLog()
    private var approvalAskCounts: [String: Int] = [:]

    /// Chat replies are appended to persisted history only, never
    /// to the operation log: the transcript renders both, and
    /// writing both duplicated every reply bubble (build 30).
    ///
    /// Ordinary conversation: always answered, even while the
    /// emergency stop is on (it blocks device operations only)
    /// and without screen sharing. 2026-12-21 user report.
    func chat(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard !running else {
            queuedGoals = AureaChatQueue.enqueue(
                queuedGoals, trimmed)
            return
        }
        running = true
        visibleAction = nil
        chatTyping = true; refreshTyping()
        status = "考え中"
        latestChoices = []
        latestConnectCard = nil
        latestWorkedMs = nil
        replyGeneration += 1
        let generation = replyGeneration
        let startedAt = Date()
        task = Task {
            let reply: String
            var cardReply: AureaChatCardReply?
            // Offline / confidential gate: decide
            // before any network call. Confidential
            // never falls back to the cloud.
            let decision = AureaOfflineMode.decide(
                text: trimmed,
                connectivity: connectivity.state,
                confidential: confidentialMode,
                modelReady:
                    AureaOfflineModelStore.modelReady,
                emergencyStopped:
                    AureaSafety.shared.emergencyStopped,
                isOperation: false)
            // Offline brain (2026-12-28, preparing):
            // bundled on-device scope answers with no
            // network, distinct from the quantized
            // AUREA AIモデル (modelReady unchanged).
            // Plans are shown and execution stays held;
            // unknown scope falls through to local AI /
            // honest hold with one clarifying question.
            let brain = decision.mayUseNetwork
                ? nil
                : AureaOfflineBrain.answer(
                    trimmed,
                    emergencyStopped:
                        AureaSafety.shared.emergencyStopped)
            if let deviceDataReply =
                runDeviceDataCommand(trimmed) {
                // Device-data AI command: on-device
                // only, before any network decision.
                reply = deviceDataReply
            } else if let kitReply = runKitCommand(trimmed) {
                // Kit-in-Dive command: on-device only,
                // online/offline/confidential alike.
                reply = kitReply
            } else if let local = AureaChatReply.localReply(trimmed) {
                reply = local
            } else if let brain, brain.answered,
                      decision.route != .holdForApproval,
                      decision.route != .emergencyBlocked {
                reply = brain.text
            } else if let brain, brain.answered,
                      !brain.steps.isEmpty,
                      decision.route == .holdForApproval {
                offlineQueued = AureaOfflineQueue.enqueue(
                    offlineQueued, trimmed)
                persistOffline()
                reply = brain.text
                    + "\n実行は保留に入れました。"
                    + "接続が戻ったら承認してから実行します。"
            } else if !decision.mayUseNetwork {
                // Local AI (2026-12-27, preparing):
                // plain conversation in confidential /
                // offline mode goes to the configured
                // loopback / home-LAN endpoint only.
                // Network and approval work and secret-
                // looking text never go there, and a
                // local failure holds the text on this
                // iPhone -- never the cloud.
                let localEligible =
                    (decision.route == .modelMissing
                        || decision.route
                            == .onDeviceOnly)
                    && AureaLocalAiClient.isConfigured(
                        localAiUrl)
                var localReply: String?
                var localPrefix: String?
                if localEligible {
                    switch await AureaLocalAiClient.chat(
                        rawURL: localAiUrl,
                        userText: trimmed) {
                    case .answered(let text):
                        localReply = text
                    case .secretBlocked:
                        localPrefix =
                            AureaLocalAiClient.secretText
                    case .notConfigured, .failed:
                        localPrefix =
                            AureaLocalAiClient.failedText
                    }
                }
                if let localReply {
                    reply = localReply
                } else {
                    if decision.route == .modelMissing
                        || decision.route
                            == .holdForApproval {
                        offlineQueued =
                            AureaOfflineQueue.enqueue(
                                offlineQueued, trimmed)
                        persistOffline()
                    }
                    let held = AureaOfflineMode.heldReply(
                        text: trimmed, decision: decision,
                        connectivity: connectivity.state,
                        confidential: confidentialMode)
                    let brainPrefix = (brain?.answered == false)
                        ? brain?.text : nil
                    reply = [localPrefix, brainPrefix, held]
                        .compactMap { $0 }
                        .joined(separator: "\n")
                }
            } else {
                let history = AureaPhonePreferences.shared.history
                let context = history.suffix(4)
                    .map(\.text).joined(separator: "\n")
                if let answer = await client.chat(
                    trimmed, context: context,
                    history: history.suffix(31).map {
                        (fromUser: $0.fromUser, text: $0.text)
                    }) {
                    cardReply = answer
                    reply = answer.text
                } else {
                    // Build 51: queue for manual resend.
                    offlineQueued = AureaOfflineQueue.enqueue(
                        offlineQueued, trimmed)
                    persistOffline()
                    reply = AureaChatReply.offlineReply(trimmed)
                }
            }
            if AureaReplyGate.shouldAppend(
                generation: generation,
                currentGeneration: replyGeneration,
                cancelled: Task.isCancelled) {
                // Build 64: choices/card ride with this
                // reply only; worked time is the measured
                // send-to-response duration on this device.
                latestChoices = cardReply?.choices ?? []
                latestConnectCard = cardReply?.connectCard
                latestWorkedMs = cardReply == nil ? nil
                    : Int(Date().timeIntervalSince(startedAt)
                        * 1000)
                AureaPhonePreferences.shared.appendHistory(
                    fromUser: false, text: reply)
                perfLog = AureaPerfLog.append(
                    perfLog, label: .chatReply,
                    durationMs: Int(Date()
                        .timeIntervalSince(startedAt) * 1000))
                chatTyping = false; refreshTyping()
                running = false
                status = "指示待ち"
                runNextQueued()
            } else {
                chatTyping = false; refreshTyping()
            }
        }
    }

    /// Attachment sent from the composer (+ button): shown in
    /// the transcript and answered. Build 29: a text preview
    /// (already secret-redacted) also goes to the server chat
    /// and its reply is appended; the file itself never leaves
    /// the phone. Images / non-text keep the honest local
    /// reply (content reading is still 準備中).
    func attachment(name: String, isImage: Bool,
                    textPreview: String?, ask: String = "") {
        let reply = AureaChatReply.attachmentReply(
            name: name, isImage: isImage, textPreview: textPreview)
        AureaPhonePreferences.shared.appendHistory(
            fromUser: false, text: reply)
        if !running { status = "指示待ち" }
        guard let preview = textPreview, !preview.isEmpty else { return }
        // Offline / confidential: the preview never
        // leaves this iPhone; the local summary above
        // is the whole answer and the ask is held.
        if connectivity.state == .offline
            || confidentialMode {
            if !ask.isEmpty {
                offlineQueued = AureaOfflineQueue
                    .enqueue(offlineQueued, ask)
                persistOffline()
            }
            AureaPhonePreferences.shared.appendHistory(
                fromUser: false,
                text: AureaOfflineMode.modelMissingText
                    + AureaOfflineMode.cannotDoText)
            if !running { status = "指示待ち" }
            return
        }
        let question = AureaAttachmentAsk.serverQuestion(
            base: AureaChatReply.attachmentServerQuestion(
                name: name, textPreview: preview),
            ask: ask, isImage: isImage)
        attachmentTyping = true; refreshTyping()
        let attachmentStartedAt = Date()
        let previous = attachmentTask
        attachmentTask = Task {
            await previous?.value
            guard !Task.isCancelled else {
                attachmentTyping = false; refreshTyping()
                return
            }
            let history = AureaPhonePreferences.shared.history
            let context = history.suffix(4)
                .map(\.text).joined(separator: "\n")
            let answer = await client.chat(question, context: context,
                history: history.suffix(31).map {
                    (fromUser: $0.fromUser, text: $0.text)
                })?.text
                ?? "サーバーへつながらないため「\(name)」の要点は答えられませんでした。上の先頭部分は端末で読めています。"
            guard !Task.isCancelled else {
                attachmentTyping = false; refreshTyping()
                return
            }
            AureaPhonePreferences.shared.appendHistory(
                fromUser: false, text: answer)
            perfLog = AureaPerfLog.append(
                perfLog, label: .attachmentReply,
                durationMs: Int(Date()
                    .timeIntervalSince(attachmentStartedAt)
                    * 1000))
            attachmentTyping = false; refreshTyping()
        }
    }

    /// Attachment rejected on device (size/count): still a reply.
    func attachmentNotice(_ reply: String) {
        AureaPhonePreferences.shared.appendHistory(
            fromUser: false, text: reply)
        if !running { status = "指示待ち" }
    }

    func start(session: PilotSession, goal: String) {
        var trimmed = goal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        // 代わりに動く: 「始めて」「やって」 resumes the
        // pending blocked/failed goal as-is (typed or
        // voice, same start path), instead of chatting
        // about it.
        if !running, let pending = pendingProactiveGoal,
           AureaProactiveChat.isResumeCommand(trimmed) {
            trimmed = pending
            pendingProactiveGoal = nil
        }
        lastSession = session
        guard !running else {
            // Build 37: queue it; the queue bar shows it and
            // it runs after the current reply/run ends.
            queuedGoals = AureaChatQueue.enqueue(
                queuedGoals, trimmed)
            return
        }
        // Conversation never enters the operation engine, so the
        // emergency stop and screen-share gates cannot silence it.
        if AureaChatReply.intent(trimmed) == .conversation {
            chat(trimmed)
            return
        }
        // Offline / confidential: the operation
        // engine needs server judgement, so the goal
        // is held for approval after reconnect and
        // never executed or uploaded meanwhile.
        // Emergency stop keeps its own message below.
        if (connectivity.state == .offline
            || confidentialMode),
           !AureaSafety.shared.emergencyStopped {
            offlineQueued = AureaOfflineQueue.enqueue(
                offlineQueued, trimmed)
            persistOffline()
            let decision = AureaOfflineMode.decide(
                text: trimmed,
                connectivity: connectivity.state,
                confidential: confidentialMode,
                modelReady:
                    AureaOfflineModelStore.modelReady,
                emergencyStopped: false,
                isOperation: true)
            let held = AureaOfflineMode.heldReply(
                text: trimmed,
                decision: decision.route == .cloud
                    ? AureaOfflineMode.Decision(
                        route: .holdForApproval,
                        kind: decision.kind)
                    : decision,
                connectivity: connectivity.state,
                confidential: confidentialMode)
            append(held)
            AureaPhonePreferences.shared.appendHistory(
                fromUser: false, text: held)
            return
        }
        latestChoices = []
        latestConnectCard = nil
        latestWorkedMs = nil
        if AureaSafety.shared.emergencyStopped {
            // 代わりに動く: keep the goal pending; the
            // one-tap choice appears once released.
            pendingProactiveGoal = trimmed
            latestChoices = [AureaProactiveChat.resumeChoice]
            let blocked = AureaProactiveChat.blockedText(
                .emergencyStop, goal: trimmed)
            append(blocked)
            AureaPhonePreferences.shared.appendHistory(
                fromUser: false, text: blocked)
            return
        }
        guard session.prepared else {
            // 代わりに動く: never fake it. Say the one
            // last tap and keep the goal pending.
            pendingProactiveGoal = trimmed
            latestChoices = [AureaProactiveChat.resumeChoice]
            let blocked = AureaProactiveChat.blockedText(
                .screenShareOff, goal: trimmed)
            append(blocked)
            AureaPhonePreferences.shared.appendHistory(
                fromUser: false, text: blocked)
            return
        }
        // Re-running the same goal after a failure reuses the intent key,
        // so the start fee is charged at most once for that intent.
        let key: String
        if lastIntentGoal == trimmed, let existing = lastIntentKey {
            key = existing
        } else {
            key = UUID().uuidString
            lastIntentKey = key
            lastIntentGoal = trimmed
        }
        // 代わりに動く: plan card in chat first (steps +
        // approval stops), then the existing engine runs
        // observe -> act -> verify; result returns here.
        pendingProactiveGoal = nil
        AureaPhonePreferences.shared.appendHistory(
            fromUser: false,
            text: AureaProactiveChat.planCard(trimmed))
        running = true
        visibleAction = AureaVisibleAction(kind: .look)
        status = "実行中"
        task = Task { await run(session: session, goal: trimmed, idempotencyKey: key) }
    }

    /// Build 51: pop-then-send, so a double tap (or a tap
    /// while running) can never send the same item twice.
    func resendOffline() {
        guard !running else { return }
        // The tap is the approval. Still offline or
        // confidential: keep the queue untouched and
        // say so; nothing is sent and nothing is lost.
        guard AureaOfflineMode.mayResendHeld(
            connectivity: connectivity.state,
            confidential: confidentialMode,
            approved: true,
            emergencyStopped:
                AureaSafety.shared.emergencyStopped)
        else {
            let note = confidentialMode
                ? "機密モード中のため保留は送信しません。"
                    + "機密モードを切ってから承認してください。"
                : connectivity.state == .offline
                ? "まだオフラインです。保留はこの端末に"
                    + "残っています（外部送信なし）。"
                : "緊急停止中のため保留は送信しません。"
            AureaPhonePreferences.shared.appendHistory(
                fromUser: false, text: note)
            return
        }
        let (next, rest) = AureaOfflineQueue.dequeue(
            offlineQueued)
        offlineQueued = rest
        persistOffline()
        guard let next else { return }
        chat(next)
    }

    func discardOffline() {
        offlineQueued = []
        persistOffline()
    }

    func cancelQueued(at index: Int) {
        guard queuedGoals.indices.contains(index) else { return }
        queuedGoals.remove(at: index)
    }

    private func runNextQueued() {
        guard !running else { return }
        let (next, rest) = AureaChatQueue.dequeue(queuedGoals)
        queuedGoals = rest
        guard let next else { return }
        if let session = lastSession {
            start(session: session, goal: next)
        } else {
            chat(next)
        }
    }

    func stopByUser() {
        pendingProactiveGoal = nil
        visibleAction = AureaVisibleAction(kind: .stopped)
        replyGeneration += 1
        chatTyping = false; attachmentTyping = false
        refreshTyping()
        queuedGoals = []
        AureaApprovalRegistry.shared.revokeAll()
        task?.cancel()
        attachmentTask?.cancel()
        resolveApproval(false)
        finish("停止しました")
    }

    func emergencyStop() {
        pendingProactiveGoal = nil
        visibleAction = AureaVisibleAction(kind: .stopped)
        replyGeneration += 1
        chatTyping = false; attachmentTyping = false
        refreshTyping()
        queuedGoals = []
        AureaApprovalRegistry.shared.revokeAll()
        AureaSafety.shared.emergencyStop()
        task?.cancel()
        resolveApproval(false)
        finish("緊急停止しました")
    }

    /// ID-checked (build 24, same rule as the watch): a stale sheet
    /// tap after the 120s timeout must not decide the next approval.
    func answerApproval(id: UUID, _ approved: Bool) {
        guard pendingApproval?.id == id else { return }
        resolveApproval(approved)
    }

    private func resolveApproval(_ approved: Bool) {
        pendingApproval = nil
        approvalContinuation?.resume(returning: approved)
        approvalContinuation = nil
    }

    private func append(_ line: String) {
        // Log sink redaction: credential-shaped text never reaches
        // the on-screen log.
        log.append(AureaSecretRedactor.redact(line))
        if log.count > 200 { log.removeFirst(log.count - 200) }
    }

    private func finish(_ reason: String) {
        let wasRunning = running
        running = false
        status = reason
        // Persisted chat history (build 23): terminal result only,
        // redacted inside AureaPhonePreferences before storage.
        // Build 31: history XOR log, never both -- the transcript
        // renders both, so writing both duplicated the bubble.
        if !wasRunning { append(reason) }
        if wasRunning {
            // 代わりに動く: result + next hand in chat.
            // A failed goal stays pending for one-tap
            // retry (intent key is reused, no double
            // charge); stop/emergency already cleared it.
            let success = reason == "完了しました"
            let stopped = reason == "停止しました"
                || reason == "緊急停止しました"
            if success {
                pendingProactiveGoal = nil
            } else if !stopped,
                      !AureaSafety.shared.emergencyStopped {
                pendingProactiveGoal = lastIntentGoal
                if pendingProactiveGoal != nil {
                    latestChoices = [
                        AureaProactiveChat.retryChoice]
                }
            }
            AureaPhonePreferences.shared.appendHistory(
                fromUser: false,
                text: stopped ? reason : reason + "\n"
                    + AureaProactiveChat.resultNextStep(
                        success: success))
            FinishNotifier.shared.postEngineFinished(reason: reason)
            if reason == "完了しました" {
                AureaPhonePreferences.shared
                    .recordNotice(kind: "completed")
            }
        }
        if reason == "完了しました" {
            lastIntentKey = nil
            lastIntentGoal = nil
        }
        // Build 37: a finished run starts the next queued
        // send; stop/emergency cleared the queue already.
        if wasRunning { runNextQueued() }
    }

    private func requestApproval(label: String, category: String) async -> Bool {
        // Never overwrite a live continuation: a second request
        // while one is pending is refused, not queued.
        guard approvalContinuation == nil, pendingApproval == nil
        else { return false }
        let safeLabel = AureaSecretRedactor.redact(label)
        visibleAction = AureaVisibleAction(
            kind: .approval, label: safeLabel)
        append("承認待ち: 「\(safeLabel)」(\(category)) — AUREA AIアプリで承認してください")
        status = "承認待ち"
        FinishNotifier.shared.postApprovalNeeded(label: safeLabel)
        AureaPhonePreferences.shared
            .recordNotice(kind: "approvalWaiting")
        let pending = PendingApproval(
            label: safeLabel, category: category,
            deadlineMs: nowMs() + AureaApprovalSheetInfo.timeoutMs)
        // Auto-reject at the deadline if still undecided.
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(
                Int(AureaApprovalSheetInfo.timeoutMs)))
            guard let self, self.pendingApproval?.id == pending.id else { return }
            self.append("承認の有効期限が切れたため自動的に却下しました")
            self.resolveApproval(false)
        }
        return await withCheckedContinuation { continuation in
            approvalContinuation = continuation
            pendingApproval = pending
        }
    }

    private func nowMs() -> Int64 {
        Int64(Date().timeIntervalSince1970 * 1000)
    }

    private func guardElements(
        _ elements: [AureaScreenElement]
    ) -> [AureaActionGuard.Element] {
        elements.map {
            AureaActionGuard.Element(label: $0.label, x: $0.x, y: $0.y,
                                     kind: $0.kind)
        }
    }

    private func run(session: PilotSession, goal: String, idempotencyKey: String) async {
        ledger = AureaActionGuard.Ledger()
        evidence = AureaActionGuard.EvidenceLog()
        approvalAskCounts = [:]
        AureaApprovalRegistry.shared.revokeAll()
        let pair = await client.pair(idempotencyKey: idempotencyKey)
        guard let sessionId = pair["session_id"] as? String, !sessionId.isEmpty else {
            append(AureaHumanLine.connectionError())
            finish("接続失敗")
            return
        }
        let charged = (pair["charged"] as? NSNumber)?.doubleValue ?? 0
        let billing = pair["billing"] as? String ?? "unknown"
        let balance = (pair["balance"] as? NSNumber).map { "\($0.doubleValue)" } ?? "—"
        append("セッション開始 (charged=\(charged), billing=\(billing), balance=\(balance))")
        if billing == "preparing_no_auth" {
            append("未ログインのため課金なし（準備中）。ログインすると開始時に0.01クレジットです。")
        }

        let parsed = AureaGoalParser.parse(goal)
        if let app = parsed.appName {
            visibleAction = AureaVisibleAction(
                kind: .open, label: app)
            let opened = await session.runPhoneCommand("phone.open", params: ["name": app])
            let ok = opened["ok"] as? Bool == true
            append("アプリ起動 \(app): \(ok ? "成功" : "失敗")")
            if ok { try? await Task.sleep(for: .milliseconds(1200)) }
            if Task.isCancelled || AureaSafety.shared.emergencyStopped {
                finish("緊急停止しました"); return
            }
            if !ok {
                finish("アプリを開けませんでした"); return
            }
        }

        var approvedLabels = Set<String>()
        var approvedBindings: [AureaApprovalBinding] = []
        var completedLabels = Set<String>()
        var completedTypes = Set<String>()
        var completedActions = Set<String>()
        var steps = 0
        var executedCount = 0
        var preflightRefusals = 0
        let maxSteps = 30

        while steps < maxSteps {
            if Task.isCancelled || AureaSafety.shared.emergencyStopped {
                finish("緊急停止しました"); return
            }
            visibleAction = AureaVisibleAction(
                kind: .look, step: steps + 1)
            guard let snap = await session.screen.captureSnapshot(includeImage: false) else {
                finish("画面を読み取れませんでした（画面共有を確認）"); return
            }
            let size = session.calibration?.screen
                ?? CGSize(width: 402, height: 874)
            let elements = snap.texts.compactMap { item -> AureaScreenElement? in
                let label = item.text.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !label.isEmpty, !AureaGoalParser.isGoalEcho(label: label, goal: goal)
                else { return nil }
                return AureaScreenElement(
                    label: label,
                    x: Int((item.rect.midX * size.width).rounded()),
                    y: Int((item.rect.midY * size.height).rounded()),
                    kind: "text")
            }
            let observedHash = AureaActionGuard.screenHash(
                guardElements(elements))
            evidence.recordObservation(screenHash: observedHash,
                                       atMs: nowMs())
            append("画面要素 \(elements.count)件 screen=\(String(observedHash.prefix(12)))")
            let reply = await client.next(
                sessionId: sessionId, goal: goal, elements: elements,
                approvedLabels: approvedLabels,
                approvedBindings: approvedBindings.filter {
                    $0.isFresh(nowMs: nowMs())
                },
                completedLabels: completedLabels,
                parsed: parsed, completedTypes: completedTypes,
                completedActions: completedActions,
                screenWidth: Int(size.width), screenHeight: Int(size.height),
                emergencyStop: AureaSafety.shared.emergencyStopped)
            // Approvals are single-transmission: whatever was just
            // sent is consumed, so a later screen can never reuse
            // a stale label/binding approval (build 24).
            approvedLabels = []
            approvedBindings = []
            let verdict = reply["verdict"] as? String ?? ""
            let action = reply["action"] as? [String: Any] ?? [:]
            let kind = action["kind"] as? String ?? "stop"
            let label = action["target_label"] as? String ?? ""
            let category = reply["category"] as? String ?? ""
            // Binding freshness runs from the server reply, not
            // from the user's tap, so the 120s cap is strict.
            let replyBinding = AureaApprovalBinding.parse(
                reply["approval_binding"] as? [String: Any],
                nowMs: nowMs())
            append("step \(steps + 1): verdict=\(verdict) kind=\(kind) label=\(label)")

            var serverForceAsk = false
            switch verdict {
            case "emergency_stopped":
                finish("緊急停止しました"); return
            case "blocked_password":
                finish("パスワード画面のため入力を止めました"); return
            case "stop_ambiguous":
                finish("同じ名前の要素が複数あるため止めました"); return
            case "needs_approval":
                // Approval is taken at the execution gate below,
                // bound to this concrete action and screen.
                if AureaSafety.shared.emergencyStopped {
                    finish("緊急停止しました"); return
                }
                serverForceAsk = true
            default:
                break
            }

            if kind == "done" {
                // Completion needs recorded evidence (observation
                // plus execution/verification records). Dangerous
                // unverified actions already stopped as unknown.
                if evidence.canComplete(requiredVerified: 0)
                    && (executedCount == 0 || evidence.size >= 2) {
                    append("完了の証拠: records=\(evidence.size) verified=\(evidence.verifiedCount)")
                    finish("完了しました")
                } else {
                    finish("完了の証拠が記録されていないため止めました")
                }
                return
            }
            if kind == "stop" { finish("止めました（次の操作が決められませんでした）"); return }
            if (kind == "tap" || kind == "type"),
               AureaGoalParser.isGoalEcho(label: label, goal: goal) {
                finish("指示文そのものを対象にしたため止めました"); return
            }
            if kind == "tap", completedLabels.contains(label) {
                // Same tap asked again: done only with verified
                // effect (or a non-dangerous known no-effect with
                // a recorded observation); never repeat it blindly.
                let dangerous = AureaSafety.shared.check(
                    actionKind: "tap", targetLabel: label,
                    screenLabels: []) != .ok
                if evidence.verifiedCount > 0
                    || (!dangerous && evidence.hasObservation()) {
                    finish("完了しました")
                } else {
                    finish("結果を確認できないため止めました（再実行しません）")
                }
                return
            }
            let text = action["text"] as? String
            if kind == "type", let text, !text.isEmpty, completedTypes.contains(text) {
                if evidence.verifiedCount > 0 || evidence.hasObservation() {
                    finish("完了しました")
                } else {
                    finish("結果を確認できないため止めました（再実行しません）")
                }
                return
            }

            // Local gate, independent of the server verdict.
            let screenLabels = elements.map(\.label)
            var gateCategory: String? = category.isEmpty ? nil : category
            switch AureaSafety.shared.check(
                actionKind: kind, targetLabel: label, screenLabels: screenLabels) {
            case .emergencyStopped:
                finish("緊急停止しました"); return
            case .blockedPassword:
                finish("パスワード画面のため入力を止めました"); return
            case .needsApproval(let cat):
                gateCategory = cat.rawValue
                serverForceAsk = true
            default:
                break
            }

            let direction = action["direction"] as? String ?? "up"
            let actionKey: String? = kind == "swipe"
                ? (direction == "down" ? "swipe_down" : "swipe_up")
                : (kind == "back" ? "back" : nil)
            if let actionKey, completedActions.contains(actionKey) {
                if evidence.canComplete(requiredVerified: 0) {
                    finish("完了しました")
                } else {
                    finish("完了の証拠が記録されていないため止めました")
                }
                return
            }

            // Concrete action identity + approval/preflight gate +
            // idempotency ledger, immediately before execution.
            let observedEl = elements.first {
                $0.label.trimmingCharacters(in: .whitespaces)
                    == label.trimmingCharacters(in: .whitespaces)
            }
            let specX = (action["x"] as? NSNumber)?.intValue
                ?? observedEl?.x ?? 0
            let specY = (action["y"] as? NSNumber)?.intValue
                ?? observedEl?.y ?? 0
            let spec = AureaActionGuard.Spec(
                kind: kind, label: label, x: specX, y: specY,
                text: kind == "type" ? text
                    : (kind == "swipe" ? direction : nil))
            let approvalRequired = gateCategory != nil
                && (serverForceAsk
                    || AureaSafety.shared.approvalOn[
                        AureaApprovalCategory(
                            rawValue: gateCategory!) ?? .send] != false)
            var approvalToken: String? = nil
            var approvalScreenHash: String? = nil

            // Fresh observation right before executing: the target
            // must still be where the decision saw it.
            func freshElements() async -> [AureaScreenElement]? {
                guard let snap = await session.screen
                    .captureSnapshot(includeImage: false) else {
                    return nil
                }
                return snap.texts.compactMap { item in
                    let l = item.text.trimmingCharacters(
                        in: .whitespacesAndNewlines)
                    guard !l.isEmpty,
                          !AureaGoalParser.isGoalEcho(label: l, goal: goal)
                    else { return nil }
                    return AureaScreenElement(
                        label: l,
                        x: Int((item.rect.midX * size.width).rounded()),
                        y: Int((item.rect.midY * size.height).rounded()),
                        kind: "text")
                }
            }
            if kind == "tap" || kind == "type" {
                guard let fresh = await freshElements() else {
                    finish("画面を読み取れませんでした（画面共有を確認）")
                    return
                }
                let pf = AureaActionGuard.preflight(
                    spec: spec, observedScreenHash: observedHash,
                    fresh: guardElements(fresh))
                if pf != .ok {
                    append("実行前確認で不一致のため実行しません: \(pf) action=\(spec.shortHash)")
                    if preflightRefusals >= 3 {
                        finish("画面が変わったため止めました")
                        return
                    }
                    preflightRefusals += 1
                    continue
                }
            }
            if approvalRequired, let cat = gateCategory {
                let asks = (approvalAskCounts[spec.hash] ?? 0) + 1
                approvalAskCounts[spec.hash] = asks
                if asks > 3 {
                    finish("承認の有効期限が切れたため止めました")
                    return
                }
                if AureaSafety.shared.emergencyStopped {
                    finish("緊急停止しました"); return
                }
                let ok = await requestApproval(label: label, category: cat)
                status = "実行中"
                guard ok else {
                    finish("承認されなかったため止めました"); return
                }
                approvedLabels.insert(label)
                if let replyBinding {
                    approvedBindings = [replyBinding]
                }
                // Bind the grant to this action on the screen as
                // re-observed after the approval sheet; a screen
                // change since the decision expires it.
                guard let fresh = await freshElements() else {
                    finish("画面を読み取れませんでした（画面共有を確認）")
                    return
                }
                let freshHash = AureaActionGuard.screenHash(
                    guardElements(fresh))
                // Approval is bound to the observed screen: a
                // change since the decision expires it and the
                // loop re-observes before asking again.
                if freshHash != observedHash {
                    append("承認後に画面が変わったため実行しません")
                    if preflightRefusals >= 3 {
                        finish("画面が変わったため止めました")
                        return
                    }
                    preflightRefusals += 1
                    continue
                }
                if kind == "tap" || kind == "type" {
                    let pf = AureaActionGuard.preflight(
                        spec: spec, observedScreenHash: observedHash,
                        fresh: guardElements(fresh))
                    if pf != .ok {
                        append("承認後に画面が変わったため実行しません: \(pf)")
                        if preflightRefusals >= 3 {
                            finish("画面が変わったため止めました")
                            return
                        }
                        preflightRefusals += 1
                        continue
                    }
                }
                let grant = AureaActionGuard.Grant(
                    spec: spec, screenHash: freshHash,
                    issuedAtMs: nowMs())
                if kind == "tap" {
                    // The tap executor consumes this single-use
                    // token; a bare approved flag is never accepted.
                    approvalToken = AureaApprovalRegistry.shared
                        .issue(grant)
                    approvalScreenHash = freshHash
                } else if !grant.consume(
                    for: spec, currentScreenHash: freshHash,
                    nowMs: nowMs()) {
                    finish("承認の有効期限が切れたため止めました")
                    return
                }
            }
            let ledgerKey = AureaActionGuard.idempotencyKey(
                intent: idempotencyKey, stepIndex: 0, spec: spec)
            if !ledger.begin(ledgerKey) {
                append("同じ操作の再実行を止めました action=\(spec.shortHash)")
                finish("結果を確認できないため止めました（再実行しません）")
                return
            }

            // Mirror the real step on the in-app stage
            // before the board executes it in the other
            // app. Unknown kinds publish nothing.
            if let stageKind =
                AureaVisibleAction.kind(forEngineKind: kind) {
                visibleAction = AureaVisibleAction(
                    kind: stageKind, label: label,
                    text: kind == "type" ? (text ?? "") : "",
                    x: AureaVisibleAction.fraction(
                        points: specX,
                        extent: Double(size.width)),
                    y: AureaVisibleAction.fraction(
                        points: specY,
                        extent: Double(size.height)),
                    step: steps + 1)
            }
            let executed: Bool
            switch kind {
            case "tap":
                var params: [String: Any] = ["label": label]
                if specX > 0 { params["x"] = specX }
                if specY > 0 { params["y"] = specY }
                if let approvalToken, let approvalScreenHash {
                    params["aurea_approval_token"] = approvalToken
                    params["aurea_screen_hash"] = approvalScreenHash
                }
                executed = await session.runPhoneCommand("phone.tap", params: params)["ok"] as? Bool == true
            case "type":
                var params: [String: Any] = ["text": text ?? ""]
                if !label.isEmpty { params["label"] = label }
                executed = await session.runPhoneCommand("phone.type", params: params)["ok"] as? Bool == true
            case "swipe":
                // Server "up" = scroll down; PhoneController names the
                // scroll direction, so the mapping flips.
                let dir = direction == "down" ? "up" : "down"
                executed = await session.runPhoneCommand(
                    "phone.swipe", params: ["direction": dir])["ok"] as? Bool == true
            case "home":
                executed = await session.runPhoneCommand("phone.home", params: [:])["ok"] as? Bool == true
            case "back":
                executed = await session.runPhoneCommand("phone.back", params: [:])["ok"] as? Bool == true
            case "open":
                executed = await session.runPhoneCommand(
                    "phone.open", params: ["name": label])["ok"] as? Bool == true
            default:
                executed = false
            }
            append("実行: \(executed ? "成功" : "失敗") action=\(spec.shortHash)")
            if executed {
                executedCount += 1
                evidence.recordLog(line: "executed \(spec.hash)",
                                   atMs: nowMs())
                if kind == "tap", !label.isEmpty { completedLabels.insert(label) }
                if kind == "type", let text, !text.isEmpty { completedTypes.insert(text) }
                if let actionKey { completedActions.insert(actionKey) }
            }
            steps += 1
            await client.result(sessionId: sessionId, steps: steps)
            if !executed {
                if gateCategory != nil {
                    // Dangerous action without a success report may
                    // still have dispatched: outcome unknown, and
                    // it is never auto-retried.
                    ledger.markUnknown(ledgerKey)
                    finish("結果を確認できないため止めました（再実行しません）")
                } else {
                    ledger.markFailedKnown(ledgerKey)
                    finish("実行できませんでした")
                }
                return
            }
            try? await Task.sleep(for: .milliseconds(900))
            // Verify the effect on a fresh observation and record
            // it as evidence; a dangerous action with no observed
            // effect is unknown, not done and not retried.
            if let after = await freshElements() {
                let afterHash = AureaActionGuard.screenHash(
                    guardElements(after))
                if afterHash != observedHash {
                    ledger.markSucceeded(ledgerKey)
                    evidence.recordVerified(
                        actionHash: spec.hash,
                        beforeScreenHash: observedHash,
                        afterScreenHash: afterHash, atMs: nowMs())
                    append("効果を確認 screen=\(String(afterHash.prefix(12)))")
                } else if gateCategory != nil {
                    ledger.markUnknown(ledgerKey)
                    ledger.reconcile(ledgerKey, effectObserved: false)
                    finish("結果を確認できないため止めました（再実行しません）")
                    return
                } else {
                    ledger.markFailedKnown(ledgerKey)
                }
            } else if gateCategory != nil {
                ledger.markUnknown(ledgerKey)
                finish("結果を確認できないため止めました（再実行しません）")
                return
            }
        }
        finish("上限ステップに達したため止めました")
    }
}
#endif
