// AUREA Phone Agent in-app loop (added 2026-12-19, Apache-2.0 fork
// modification). Instruction -> server judgement (/api/phone-agent)
// -> local safety gate -> board tap/type -> result ack. Mirrors the
// Android AgentEngine: the server judges, this loop never invents a
// tap. Approval prompts wait for the user in AureaAgentView; the
// emergency stop is always available and checked every step.
#if !LAB_PAD
import Foundation
import SwiftUI

@MainActor
final class AureaAgentEngine: ObservableObject {
    struct PendingApproval: Identifiable {
        let id = UUID()
        let label: String
        let category: String
    }

    @Published private(set) var running = false
    @Published private(set) var log: [String] = []
    @Published private(set) var status = "指示待ち"
    /// Latest spoken reply, shown as a bubble under Vert.
    @Published private(set) var lastReply = ""
    @Published var pendingApproval: PendingApproval?

    private let client = AureaServerClient()
    /// Natural Japanese voice replies (build 14). Emergency stop
    /// silences it immediately; approval is prompted by voice but
    /// still decided by tap, never by voice alone.
    let speaker = ReplySpeaker()
    @Published var voiceReplies = true
    private var task: Task<Void, Never>?
    private var approvalContinuation: CheckedContinuation<Bool, Never>?
    /// One UUID per run intent; pair retries reuse it (no double charge).
    private var lastIntentKey: String?
    private var lastIntentGoal: String?

    func start(session: PilotSession, goal: String) {
        let trimmed = goal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !running, !trimmed.isEmpty else { return }
        if AureaSafety.shared.emergencyStopped {
            append("緊急停止中です。解除してから開始してください。")
            return
        }
        // Build 17: do not dead-end when sharing is on but the pointer
        // is not lined up yet (the phone looked ready and never moved).
        // Start preparation ourselves and wait for it, naming what is
        // missing; the goal runs only once control is actually ready.
        let needsPrepare = !session.prepared
        if needsPrepare {
            append("準備します（不足: \(session.missingReadiness.joined(separator: "・"))）。画面共有の許可が出たら「画面全体を共有」を押してください。")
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
        running = true
        status = needsPrepare ? "準備中" : "実行中"
        lastReply = "承知しました。\(trimmed)を行います。"
        if voiceReplies { speaker.say(lastReply) }
        task = Task {
            if needsPrepare {
                session.prepareAndWait()
                // Bring-up: board (15s) + sharing sheet + calibration.
                for _ in 0..<240 {
                    if Task.isCancelled { return }
                    if AureaSafety.shared.emergencyStopped { finish("緊急停止しました"); return }
                    if session.prepared { break }
                    try? await Task.sleep(for: .milliseconds(500))
                }
                guard session.prepared else {
                    append("準備できませんでした（不足: \(session.missingReadiness.joined(separator: "・"))）。\(session.note)")
                    finish("準備できませんでした")
                    return
                }
                append("準備できました。操作を始めます。")
                status = "実行中"
            }
            await run(session: session, goal: trimmed, idempotencyKey: key)
        }
    }

    func stopByUser() {
        speaker.stop()
        task?.cancel()
        resolveApproval(false)
        finish("停止しました")
    }

    func emergencyStop() {
        speaker.stop()
        AureaSafety.shared.emergencyStop()
        task?.cancel()
        resolveApproval(false)
        finish("緊急停止しました")
    }

    func answerApproval(_ approved: Bool) { resolveApproval(approved) }

    private func resolveApproval(_ approved: Bool) {
        pendingApproval = nil
        approvalContinuation?.resume(returning: approved)
        approvalContinuation = nil
    }

    private func append(_ line: String) {
        log.append(line)
        if log.count > 200 { log.removeFirst(log.count - 200) }
    }

    private func finish(_ reason: String) {
        running = false
        status = reason
        append(reason)
        if voiceReplies, reason != "緊急停止しました", reason != "停止しました" {
            speaker.say(Self.spokenFinish(reason))
        }
        if reason == "完了しました" {
            lastIntentKey = nil
            lastIntentGoal = nil
        }
    }

    private func requestApproval(label: String, category: String) async -> Bool {
        append("承認待ち: 「\(label)」(\(category)) — AUREA Diveアプリで承認してください")
        status = "承認待ち"
        if voiceReplies {
            speaker.say("承認が必要です。「\(label)」を操作します。画面で承認か、止めるを押してください。")
        }
        return await withCheckedContinuation { continuation in
            approvalContinuation = continuation
            pendingApproval = PendingApproval(label: label, category: category)
        }
    }

    /// Finish reasons phrased the way a person would say them.
    static func spokenFinish(_ reason: String) -> String {
        switch reason {
        case "完了しました": return "完了しました。"
        case "接続失敗": return "接続できませんでした。ログイン情報を確認してください。"
        case "アプリを開けませんでした": return "アプリを開けませんでした。"
        case "承認されなかったため止めました": return "承認されなかったため、実行しませんでした。"
        case "パスワード画面のため入力を止めました":
            return "パスワードの画面のため、入力を止めました。"
        case "画面を読み取れませんでした（画面共有を確認）":
            return "画面を読み取れませんでした。画面共有を確認してください。"
        default: return reason.hasSuffix("。") ? reason : reason + "。"
        }
    }

    private func run(session: PilotSession, goal: String, idempotencyKey: String) async {
        let pair = await client.pair(idempotencyKey: idempotencyKey)
        guard let sessionId = pair["session_id"] as? String, !sessionId.isEmpty else {
            let error = pair["error"] as? String ?? "unknown"
            append("接続できませんでした (\(error))。ログイン情報が古い場合は入れ直してください。")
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
            let opened = await session.runPhoneCommand("phone.open", params: ["name": app])
            let ok = opened["ok"] as? Bool == true
            let openError = opened["error"] as? String ?? ""
            append("アプリ起動 \(app): \(ok ? "成功" : "失敗\(openError.isEmpty ? "" : " (\(openError))")")")
            if ok { try? await Task.sleep(for: .milliseconds(1200)) }
            if Task.isCancelled || AureaSafety.shared.emergencyStopped {
                finish("緊急停止しました"); return
            }
            if !ok {
                finish(openError.isEmpty ? "アプリを開けませんでした"
                       : "アプリを開けませんでした (\(openError))"); return
            }
        }

        var approvedLabels = Set<String>()
        var completedLabels = Set<String>()
        var completedTypes = Set<String>()
        var completedActions = Set<String>()
        var steps = 0
        let maxSteps = 30
        var history: [[String: Any]] = []
        var lastAction: [String: Any]? = nil
        var previousLabels: [String] = []
        // Completion is only recorded after the server verifies the
        // previous action on the fresh screen (build 15 loop).
        var pendingLabel: String? = nil
        var pendingType: String? = nil
        var pendingActionKey: String? = nil

        while steps < maxSteps {
            if Task.isCancelled || AureaSafety.shared.emergencyStopped {
                finish("緊急停止しました"); return
            }
            var snap = await session.screen.captureSnapshot(includeImage: false)
            if snap?.texts.isEmpty == true {
                // Icon-only / still-loading screen: one fresh-frame
                // recapture before asking the server, which then
                // takes the coordinate fallback for known chrome
                // or answers screen_unreadable (never false-done).
                try? await Task.sleep(for: .milliseconds(800))
                if Task.isCancelled || AureaSafety.shared.emergencyStopped {
                    finish("緊急停止しました"); return
                }
                snap = await session.screen.captureSnapshot(includeImage: false) ?? snap
            }
            guard let snap else {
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
            append("画面要素 \(elements.count)件")
            let reply = await client.next(
                sessionId: sessionId, goal: goal, elements: elements,
                approvedLabels: approvedLabels, completedLabels: completedLabels,
                parsed: parsed, completedTypes: completedTypes,
                completedActions: completedActions,
                screenWidth: Int(size.width), screenHeight: Int(size.height),
                emergencyStop: AureaSafety.shared.emergencyStopped,
                history: history, lastAction: lastAction,
                previousLabels: previousLabels)
            let verdict = reply["verdict"] as? String ?? ""
            let action = reply["action"] as? [String: Any] ?? [:]
            let kind = action["kind"] as? String ?? "stop"
            let label = action["target_label"] as? String ?? ""
            let category = reply["category"] as? String ?? ""
            append("step \(steps + 1): verdict=\(verdict) kind=\(kind) label=\(label)")
            if let browserAction = action["browser_action"] as? String,
               !browserAction.isEmpty {
                append("ブラウザ操作: \(browserAction)")
            }
            if let folderAction = action["folder_action"] as? String,
               !folderAction.isEmpty {
                append("ファイル操作: \(folderAction)")
            }
            if action["fallback"] as? String == "coordinate" {
                append("座標タップで操作します（アイコンのみの画面）")
            }
            let verification = reply["verification"] as? [String: Any]
            let verifyStatus = verification?["status"] as? String ?? ""
            if !verifyStatus.isEmpty {
                append("検証: \(verifyStatus)")
            }
            if verifyStatus != "failed" {
                if let pendingLabel { completedLabels.insert(pendingLabel) }
                if let pendingType { completedTypes.insert(pendingType) }
                if let pendingActionKey {
                    completedActions.insert(pendingActionKey)
                }
            }
            pendingLabel = nil; pendingType = nil; pendingActionKey = nil
            if let say = reply["say"] as? String, !say.isEmpty {
                lastReply = say
            }

            switch verdict {
            case "emergency_stopped":
                finish("緊急停止しました"); return
            case "blocked_password":
                finish("パスワード画面のため入力を止めました"); return
            case "stop_ambiguous":
                finish("同じ名前の要素が複数あるため止めました"); return
            case "needs_clarification":
                let question = reply["question"] as? String
                    ?? reply["say"] as? String
                    ?? "もう少し具体的に教えてください。"
                lastReply = question
                if voiceReplies { speaker.say(question) }
                finish("聞き返しました: \(question)"); return
            case "blocked_forbidden":
                finish("しないでと言われた操作のため実行しませんでした"); return
            case "condition_not_met":
                finish("条件に当てはまらなかったため、何も実行しませんでした"); return
            case "screen_unreadable":
                finish("画面を読み取れませんでした（画面共有を確認）"); return
            case "stop_not_found":
                finish("対象が画面に見つからなかったため止めました"); return
            case "stop_retry_exhausted":
                finish("うまくいかなかったため止めました"); return
            case "stop_step_limit":
                finish("上限ステップに達したため止めました"); return
            case "needs_approval":
                if AureaSafety.shared.emergencyStopped {
                    finish("緊急停止しました"); return
                }
                let ok = await requestApproval(label: label, category: category)
                status = "実行中"
                guard ok else { finish("承認されなかったため止めました"); return }
                approvedLabels.insert(label)
                continue
            default:
                break
            }

            if kind == "done" { finish("完了しました"); return }
            if kind == "stop" { finish("止めました（次の操作が決められませんでした）"); return }
            if (kind == "tap" || kind == "type"),
               AureaGoalParser.isGoalEcho(label: label, goal: goal) {
                finish("指示文そのものを対象にしたため止めました"); return
            }
            if kind == "tap", completedLabels.contains(label) {
                finish("完了しました"); return
            }
            let text = action["text"] as? String
            if kind == "type", let text, !text.isEmpty, completedTypes.contains(text) {
                finish("完了しました"); return
            }

            // Local gate, independent of the server verdict.
            let screenLabels = elements.map(\.label)
            switch AureaSafety.shared.check(
                actionKind: kind, targetLabel: label, screenLabels: screenLabels) {
            case .emergencyStopped:
                finish("緊急停止しました"); return
            case .blockedPassword:
                finish("パスワード画面のため入力を止めました"); return
            case .needsApproval(let cat) where !approvedLabels.contains(label):
                let ok = await requestApproval(label: label, category: cat.rawValue)
                status = "実行中"
                guard ok else { finish("承認されなかったため止めました"); return }
                approvedLabels.insert(label)
                continue
            default:
                break
            }

            let direction = action["direction"] as? String ?? "up"
            let actionKey: String? = kind == "swipe"
                ? (direction == "down" ? "swipe_down" : "swipe_up")
                : (kind == "back" ? "back" : nil)
            if let actionKey, completedActions.contains(actionKey) {
                finish("完了しました"); return
            }

            if Task.isCancelled || AureaSafety.shared.emergencyStopped {
                finish("緊急停止しました"); return
            }
            let result: [String: Any]
            switch kind {
            case "tap":
                var params: [String: Any] = ["label": label,
                                             "aurea_approved": approvedLabels.contains(label)]
                if let x = action["x"] as? NSNumber { params["x"] = x }
                if let y = action["y"] as? NSNumber { params["y"] = y }
                if let ms = action["long_press_ms"] as? NSNumber {
                    params["long_press_ms"] = ms
                }
                result = await session.runPhoneCommand("phone.tap", params: params)
            case "type":
                var params: [String: Any] = ["text": text ?? "",
                                             "aurea_approved": approvedLabels.contains(label)]
                if !label.isEmpty { params["label"] = label }
                // Address-bar style targets often have no OCR label;
                // the server's coordinate fallback must reach phone.type
                // or focus fails before typing (build 21 fix).
                if let x = action["x"] as? NSNumber { params["x"] = x }
                if let y = action["y"] as? NSNumber { params["y"] = y }
                result = await session.runPhoneCommand("phone.type", params: params)
            case "swipe":
                // Server "up" = scroll down; PhoneController names the
                // scroll direction, so the mapping flips.
                let dir = direction == "down" ? "up" : "down"
                result = await session.runPhoneCommand(
                    "phone.swipe", params: ["direction": dir])
            case "home":
                result = await session.runPhoneCommand("phone.home", params: [:])
            case "back":
                result = await session.runPhoneCommand("phone.back", params: [:])
            case "open":
                result = await session.runPhoneCommand(
                    "phone.open", params: ["name": label])
            default:
                result = ["ok": false, "error": "unknown_kind:\(kind)"]
            }
            let executed = result["ok"] as? Bool == true
            let execError = (result["error"] as? String) ?? ""
            append("実行: \(executed ? "成功" : "失敗\(execError.isEmpty ? "" : " (\(execError))")")")
            previousLabels = screenLabels
            var record: [String: Any] = ["kind": kind, "label": label,
                                         "ok": executed]
            if let text, !text.isEmpty { record["text"] = text }
            history.append(record)
            lastAction = record
            if executed {
                if kind == "tap", !label.isEmpty { pendingLabel = label }
                if kind == "type", let text, !text.isEmpty {
                    pendingType = text
                }
                if let actionKey { pendingActionKey = actionKey }
            }
            steps += 1
            await client.result(sessionId: sessionId, steps: steps,
                                outcome: ["kind": kind, "label": label,
                                          "ok": executed])
            if !executed {
                finish(execError.isEmpty ? "実行できませんでした"
                       : "実行できませんでした (\(execError))")
                return
            }
            try? await Task.sleep(for: .milliseconds(900))
        }
        finish("上限ステップに達したため止めました")
    }
}
#endif
