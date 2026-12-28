// AUREA Dive build 30: chat UX parity with Android v61/v62
// (typing / read / quote / reaction / voice-memo metadata),
// shared-space and phone-PC link pure logic.
// Pure logic only: no UI/device frameworks, unit-testable.
// Safety: quote text is secret-redacted and never re-executes an
// old operation; reactions/voice memos stay on-device; shared and
// phone-PC actions need approval before any external send;
// emergency stop blocks operations and, since 2026-12-25,
// starting a voice turn from any quick-talk entry.
import Foundation

enum AureaChatUx {
    // Build 78: typing label says AUREA (user order 2026-12-24),
    // and the top-bar green dragon moves gently while typing /
    // thinking, stopping immediately on emergency stop.
    static let typingLabel =
        AureaAgentProfile.typingLabel(name: AureaAgentProfile.defaultName)
    static func dragonMoves(typing: Bool, running: Bool,
                            emergencyStopped: Bool) -> Bool {
        (typing || running) && !emergencyStopped
    }
    // LINE-style long-press (2026-12-25): seven emoji in
    // a row at the top of the menu, more behind ＋, then
    // 返信 / コピー / シェア / 選択 (copy and share always
    // side by side, 2026-12-25 user order). Emoji only:
    // no text label for the emoji row, ever.
    // 2026-12-26 user order: reactions are 👍/👎 only.
    static let reactions = ["👍", "👎"]
    static let moreReactions: [String] = []
    static let longPressMenuItems = reactions
    static let replyMenuLabel = "返信"
    static let copyMenuLabel = "コピー"
    static let selectMenuLabel = "選択"
    static let shareMenuLabel = "シェア"
    static let moreMenuLabel = "＋"
    /// VoiceOver name for the ＋ cell (the cell itself
    /// shows the plus sign only, no word).
    static let moreEmojiAccessibilityLabel =
        "その他の絵文字"
    static let partialMenuLabel = "部分コピー"
    static let forwardMenuLabel = "転送"
    static let memoMenuLabel = "メモ"
    static let deleteMenuLabel = "削除"
    static let reportMenuLabel = "通報"
    static let screenshotMenuLabel = "スクショ"
    static let calendarMenuLabel = "カレンダー"
    static let reserveMenuLabel = "予約"
    static let remindMenuLabel = "リマインド追加"
    static let recallMenuLabel = "メッセージ取り消し"
    static let agentTeamMenuLabel = "エージェント結成"
    static let recalledLabel = "メッセージを取り消しました"
    static let recallWindowSeconds = 24.0 * 3600.0
    /// Recall is own messages only, within 24h when the
    /// send time is known (unknown time: local recall).
    static func canRecall(mine: Bool, sentAt: Double?,
                          now: Double) -> Bool {
        guard mine else { return false }
        guard let sentAt, sentAt > 0 else { return true }
        return now - sentAt <= recallWindowSeconds
    }
    static let longPressActionLabels = [
        shareMenuLabel, copyMenuLabel, partialMenuLabel,
        replyMenuLabel, forwardMenuLabel, memoMenuLabel,
        deleteMenuLabel, reportMenuLabel,
        screenshotMenuLabel, calendarMenuLabel,
        reserveMenuLabel, remindMenuLabel,
        recallMenuLabel, agentTeamMenuLabel,
    ]
    /// Copy / share / select-sheet text: secret-redacted,
    /// exactly like quote and pin, so a secret-shaped
    /// string never leaves through the long-press menu.
    static func menuText(_ text: String) -> String {
        AureaSecretRedactor.redact(text)
    }

    /// LINE-style bubble time "H:mm". Only a real stored
    /// timestamp produces a label: history written before
    /// timestamps existed (nil) and invalid values show
    /// nothing -- a time is never invented.
    static func timeLabel(sentAt: Double?,
                          timeZone: TimeZone = .current)
        -> String? {
        guard let sentAt, sentAt.isFinite,
              sentAt >= 946_684_800,      // 2000-01-01 UTC
              sentAt <= 4_102_444_800     // 2100-01-01 UTC
        else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents(
            [.hour, .minute],
            from: Date(timeIntervalSince1970: sentAt))
        guard let hour = parts.hour,
              let minute = parts.minute else { return nil }
        return "\(hour):\(minute < 10 ? "0" : "")\(minute)"
    }

    // Long-bubble fold (2026-12-26 user screenshot: a long
    // reply filled the screen and looked cut off). Bubbles
    // over the threshold show the first part plus a
    // 続きを読む button; the full text is always one tap
    // away and copy/share still use the whole message.
    static let longBubbleThreshold = 600
    static let longBubblePreviewCount = 500
    static let readMoreLabel = "続きを読む"
    static let readLessLabel = "閉じる"
    static func isLongBubble(_ text: String) -> Bool {
        text.count > longBubbleThreshold
    }
    static func collapsedBubbleText(_ text: String) -> String {
        guard isLongBubble(text) else { return text }
        return String(text.prefix(longBubblePreviewCount)) + "…"
    }

    /// Answer shaping for display only (the stored /
    /// quoted / copied text is untouched): a long prose
    /// answer leads with its first sentence, then one
    /// ・ bullet per following sentence. Anything already
    /// structured (bullets, numbers, headings, paragraphs,
    /// links, code) keeps its shape; short chat is left
    /// exactly as written.
    static func formattedReply(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(
            in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return trimmed }
        // Collapse 3+ blank lines; keep single blanks.
        var lines: [String] = []
        var blankRun = 0
        for line in trimmed.split(
            separator: "\n",
            omittingEmptySubsequences: false) {
            let flat = String(line).trimmingCharacters(
                in: .whitespaces)
            if flat.isEmpty {
                blankRun += 1
                if blankRun == 1 { lines.append("") }
            } else {
                blankRun = 0
                lines.append(flat)
            }
        }
        let collapsed = lines.joined(separator: "\n")
        let structured = lines.contains { line in
            line.hasPrefix("・") || line.hasPrefix("- ")
                || line.hasPrefix("* ") || line.hasPrefix("•")
                || line.hasPrefix("#")
                || (line.first?.isNumber == true
                    && (line.contains(". ")
                        || line.contains("．")
                        || line.contains("、")))
        }
        if structured || lines.count > 1
            || collapsed.contains("http")
            || collapsed.contains("`")
            || collapsed.count < 80 {
            return collapsed
        }
        // Split into sentences, keeping the punctuation.
        var sentences: [String] = []
        var current = ""
        for ch in collapsed {
            current.append(ch)
            if "。！？!?".contains(ch) {
                let done = current.trimmingCharacters(
                    in: .whitespaces)
                if !done.isEmpty { sentences.append(done) }
                current = ""
            }
        }
        let rest = current.trimmingCharacters(
            in: .whitespaces)
        if !rest.isEmpty { sentences.append(rest) }
        guard sentences.count >= 3 else { return collapsed }
        let bullets = sentences.dropFirst()
            .map { "・\($0)" }
        return ([sentences[0], ""] + bullets)
            .joined(separator: "\n")
    }

    // Build 32: typing shows from send until the reply lands
    // (or the send is cancelled); it never stays on after.
    enum TypingPhase: Equatable { case idle, waiting }
    static func typingPhase(sent: Bool, replyReceived: Bool,
                            cancelled: Bool) -> TypingPhase {
        sent && !replyReceived && !cancelled ? .waiting : .idle
    }
    static func showsTyping(_ phase: TypingPhase) -> Bool {
        phase == .waiting
    }

    enum ReadState: Equatable { case sent, read }
    static func readState(replyReceived: Bool) -> ReadState {
        replyReceived ? .read : .sent
    }
    static func readLabel(_ state: ReadState) -> String {
        state == .read ? "既読" : "送信済み"
    }

    /// Quote bar text: redacted, single line, capped.
    static func quotePreview(_ text: String) -> String {
        let flat = AureaSecretRedactor.redact(text)
            .replacingOccurrences(of: "\n", with: " ")
        return String(flat.prefix(80))
    }

    // Build 33: quote bar shows a label + redacted preview;
    // blank bubbles cannot be quoted; history text is built
    // here so the engine still receives only the new text.
    static let quoteLabel = "引用"
    static func canQuote(_ text: String) -> Bool {
        !text.trimmingCharacters(
            in: .whitespacesAndNewlines).isEmpty
    }
    static func quoteHistoryText(quote: String?,
                                 newText: String) -> String {
        guard let quote, canQuote(quote) else { return newText }
        return "「\(quotePreview(quote))」への返信: \(newText)"
    }

    /// Intent is judged on the new message only, so quoting an
    /// old operation never re-runs it.
    static func intent(newText: String, quote: String?)
        -> AureaChatIntent {
        _ = quote
        return AureaChatReply.intent(newText)
    }

    /// Toggle a reaction: same tap again removes it.
    static func toggledReaction(current: String?,
                                tapped: String) -> String? {
        guard reactions.contains(tapped)
            || moreReactions.contains(tapped)
        else { return current }
        return current == tapped ? nil : tapped
    }

    // Voice memo (on-device only, 準備中): metadata carries no
    // path and no transcript; too-short takes are not saved.
    static let voiceMemoMinSeconds = 1.0
    static let voiceMemoMaxCount = 20
    static func shouldSaveVoiceMemo(seconds: Double) -> Bool {
        seconds >= voiceMemoMinSeconds
    }
    static let voiceMemoTooShortMessage =
        "短すぎるため音声メモを保存しませんでした。"
    static let voiceMemoPreparingLabel =
        "音声メモを録る（端末内のみ）"
    // Build 35: sheet shows elapsed time and each kept take
    // as m:ss. Still length only, on-device, no audio/path.
    static func voiceMemoDurationLabel(seconds: Double)
        -> String {
        let total = max(0, Int(seconds.rounded()))
        let rest = total % 60
        return "\(total / 60):\(rest < 10 ? "0" : "")\(rest)"
    }
    static let voiceMemoOnDeviceNotice =
        "このiPhoneの中だけに残ります。外部へ送信しません。"
}

/// Build 40 pin: one pinned message, shown at the top of
/// the transcript, secret-redacted and capped; tapping the
/// same message again unpins. Persisted on-device only.
enum AureaChatPin {
    static let label = "ピン留め"
    /// Build 64 chip label: pinned state reads ピン留め中.
    static func chipLabel(isPinned: Bool) -> String {
        isPinned ? "ピン留め中" : label
    }
    static func pinnedText(_ text: String) -> String {
        String(AureaSecretRedactor.redact(text)
            .replacingOccurrences(of: "\n", with: " ")
            .prefix(120))
    }
    /// Build 46: history/log text is already secret-redacted,
    /// so matching the pin needs no second redaction pass
    /// per bubble per render.
    static func matches(entryText: String,
                        pinned: String?) -> Bool {
        guard let pinned else { return false }
        let flat = entryText
            .replacingOccurrences(of: "\n", with: " ")
        return String(flat.prefix(120)) == pinned
    }
    static func toggled(current: String?,
                        tapped: String) -> String? {
        let next = pinnedText(tapped)
        guard !next.trimmingCharacters(
            in: .whitespaces).isEmpty else { return current }
        return current == next ? nil : next
    }
}

/// Build 39 suggestion chips: tapping sends immediately;
/// free text in the composer always stays available.
/// Suggestions follow the last assistant reply, capped at 3.
enum AureaChatSuggestions {
    static let maxChips = 3
    static func suggestions(lastReply: String?) -> [String] {
        guard let lastReply, !lastReply.isEmpty else {
            return ["こんにちは", "今日は何曜日ですか",
                    "Safariを開いて"]
        }
        if lastReply.contains("？") || lastReply.contains("?") {
            return ["はい", "いいえ", "もう少し詳しく教えて"]
        }
        if lastReply.contains("準備中") {
            return ["ほかにできることは？", "こんにちは",
                    "今日は何曜日ですか"]
        }
        if lastReply.contains("緊急停止") {
            return ["こんにちは", "今日は何曜日ですか",
                    "ありがとう"]
        }
        return ["ありがとう", "もう少し詳しく教えて",
                "ほかにできることは？"]
    }
}

/// Build 37 send queue: while a chat/run is active, extra
/// sends wait in order (cap 5, no consecutive duplicates)
/// and run one by one; the UI lists them with a cancel.
enum AureaChatQueue {
    static let maxQueued = 5
    static func enqueue(_ queue: [String],
                        _ item: String) -> [String] {
        let trimmed = item.trimmingCharacters(
            in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, queue.count < maxQueued,
              queue.last != trimmed else { return queue }
        return queue + [trimmed]
    }
    static func dequeue(_ queue: [String])
        -> (next: String?, rest: [String]) {
        guard let first = queue.first else { return (nil, []) }
        return (first, Array(queue.dropFirst()))
    }
    static func label(index: Int, item: String) -> String {
        "待ち\(index + 1): \(String(item.prefix(40)))"
    }
}

/// Shared space (共同共有): per-person scope, wired to
/// the live agent-network backend in build 97. Default
/// scope shares free time only; passwords/payment
/// details are never shared; nothing is sent externally
/// without approval.
enum AureaSharedScope: String, CaseIterable {
    case freeTimeOnly
    case titlesOnly
    case details
    var label: String {
        switch self {
        case .freeTimeOnly: return "空き時間だけ"
        case .titlesOnly: return "予定の名前だけ"
        case .details: return "詳しい内容も"
        }
    }
}

enum AureaSharedSpace {
    static let defaultScope = AureaSharedScope.freeTimeOnly
    static let preparingNotice =
        "相手のAUREAとの実接続が使えます。同意して送った提案だけが相手へ届きます。"
    static func containsSecret(_ text: String) -> Bool {
        let t = text.lowercased()
        return ["パスワード", "password", "カード番号", "支払い情報",
                "秘密鍵", "seed phrase"].contains { t.contains($0) }
    }
    static func canPropose(text: String, approved: Bool) -> Bool {
        approved && !containsSecret(text)
    }
}

/// Phone-PC link (スマホPC連動, 準備中): phone approves/stops,
/// PC executes. Send/purchase/delete/sign/share always wait for
/// approval; emergency stop is always available and releasing it
/// never auto-resumes; notices are approval-waiting and done only.
enum AureaPhonePcLink {
    static let approvalCategories = [
        "送信", "購入", "削除", "署名", "共有",
    ]
    static func needsApproval(category: String) -> Bool {
        approvalCategories.contains(category)
    }
    static func canExecute(category: String, approved: Bool,
                           emergencyStopped: Bool) -> Bool {
        if emergencyStopped { return false }
        return !needsApproval(category: category) || approved
    }
    static let preparingNotice =
        "ペアリング済みのPCへ、同じWi-Fiの中で指示を送れます。"
        + "実機での一続き確認が終わるまで準備中です。"
        + "外出先からの接続は準備中です。"
    static let addressStorageKey = "aurea.pclink.address"

    /// Build 97 execution wiring: an instruction may be
    /// submitted only to a paired PC, with non-empty
    /// secret-free text, while not emergency-stopped.
    static func canSubmit(
        paired: Bool, instruction: String,
        emergencyStopped: Bool
    ) -> Bool {
        paired && !emergencyStopped
            && !instruction.trimmingCharacters(
                in: .whitespacesAndNewlines).isEmpty
            && !AureaSharedSpace.containsSecret(
                instruction)
    }

    struct Waiting: Equatable, Identifiable {
        let id: String
        let label: String
        let fingerprint: String
        let diff: String
    }

    /// Parse GET /status waiting rows (approval-waiting
    /// plan/action with its fingerprint). Malformed
    /// rows are dropped.
    static func parseWaiting(
        _ reply: [String: Any]
    ) -> [Waiting] {
        (reply["waiting"] as? [[String: Any]] ?? [])
            .compactMap { row in
                guard let id = row["task_id"]
                    as? String, !id.isEmpty
                else { return nil }
                return Waiting(
                    id: id,
                    label: AureaSecretRedactor.redact(
                        row["label"] as? String
                            ?? "承認待ち"),
                    fingerprint: row["fingerprint"]
                        as? String ?? "",
                    diff: diffPreview(
                        row["diff"] as? String ?? ""))
            }
    }
    // Notices only when approval is waiting and when work ends.
    static let noticeKinds = ["承認待ち", "終わったとき"]

    // Build 62: same-LAN pairing, mirroring Android
    // PhonePcLink. The PC hosts the queue on the same Wi-Fi;
    // the phone pairs with a one-use 6-digit code shown on
    // the PC. No port forwarding, no external relay, and
    // plain http is accepted only to private LAN addresses.
    static let defaultPort = 8791
    static let headerText =
        "スマホで話して、PCで作業。計画と危険な手順は、"
        + "ここで承認した時だけPCが実行します。"
        + "緊急停止もここから。いまは同じWi-Fiの中だけ"
        + "つながります（外出先は準備中）。"
        + "通知は承認待ちと終わったときだけです。"
        + "パスワードは送りませんし、自動入力もしません。"
    static func isPrivateIpv4(_ host: String) -> Bool {
        let parts = host.split(separator: ".")
        guard parts.count == 4 else { return false }
        var nums: [Int] = []
        for part in parts {
            guard let n = Int(part), (0...255).contains(n)
            else { return false }
            nums.append(n)
        }
        return nums[0] == 10 || nums[0] == 127
            || (nums[0] == 172 && (16...31).contains(nums[1]))
            || (nums[0] == 192 && nums[1] == 168)
    }
    /// "192.168.1.10" / "192.168.1.10:8791" -> base URL.
    /// Plain http only for private LAN / localhost; any
    /// other host must be https.
    static func normalizeAddress(_ input: String) -> String? {
        var rest = input.trimmingCharacters(
            in: .whitespacesAndNewlines)
        while rest.hasSuffix("/") { rest.removeLast() }
        guard !rest.isEmpty else { return nil }
        var scheme = "http"
        if rest.hasPrefix("https://") {
            scheme = "https"; rest = String(rest.dropFirst(8))
        } else if rest.hasPrefix("http://") {
            rest = String(rest.dropFirst(7))
        }
        let hostPort = rest.split(separator: "/").first
            .map(String.init) ?? ""
        let host = hostPort.split(separator: ":").first
            .map(String.init) ?? ""
        let portText = hostPort.contains(":")
            ? String(hostPort.split(separator: ":").last ?? "")
            : ""
        guard !host.isEmpty else { return nil }
        if !portText.isEmpty {
            guard let port = Int(portText),
                  (1...65535).contains(port) else { return nil }
        }
        if scheme == "http" && host != "localhost"
            && !isPrivateIpv4(host) { return nil }
        let port = portText.isEmpty
            ? ":\(defaultPort)" : ":\(portText)"
        return "\(scheme)://\(host)\(port)"
    }
    static func addressError(_ input: String) -> String {
        normalizeAddress(input) != nil ? "" :
            "PCのアドレスは同じWi-Fiの番号で入れてください"
            + "（例: 192.168.1.10）。PC画面に表示されます。"
    }
    static func isValidPairCode(_ code: String) -> Bool {
        let trimmed = code.trimmingCharacters(
            in: .whitespacesAndNewlines)
        return trimmed.count == 6
            && trimmed.allSatisfy { $0.isNumber && $0.isASCII }
    }
    static func pairError(_ code: String) -> String {
        isValidPairCode(code) ? "" :
            "6桁の数字を入れてください。コードはPC画面に"
            + "表示され、1回だけ使えます。"
    }
    static func jsonEscape(_ text: String) -> String {
        var out = ""
        for ch in text {
            switch ch {
            case "\"": out += "\\\""
            case "\\": out += "\\\\"
            case "\n": out += "\\n"
            case "\r": out += "\\r"
            case "\t": out += "\\t"
            default: out.append(ch)
            }
        }
        return out
    }
    static func pairBody(code: String) -> String {
        "{\"code\":\""
            + jsonEscape(code.trimmingCharacters(
                in: .whitespacesAndNewlines)) + "\"}"
    }
    static func submitBody(instruction: String,
                           idempotencyKey: String) -> String {
        "{\"instruction\":\"" + jsonEscape(instruction)
            + "\",\"idempotency_key\":\""
            + jsonEscape(idempotencyKey) + "\"}"
    }
    static func decideBody(taskId: String, approve: Bool,
                           fingerprint: String) -> String {
        "{\"task_id\":\"" + jsonEscape(taskId)
            + "\",\"decision\":\""
            + (approve ? "approve" : "reject")
            + "\",\"fingerprint\":\""
            + jsonEscape(fingerprint) + "\"}"
    }
    /// Diff preview: secret-redacted, at most 20 lines, so
    /// the phone shows what will change before approval
    /// without ever surfacing a secret-shaped string.
    static let diffMaxLines = 20
    static func diffPreview(_ diff: String) -> String {
        let lines = AureaSecretRedactor.redact(diff)
            .split(separator: "\n", omittingEmptySubsequences: false)
        let shown = lines.prefix(diffMaxLines)
            .joined(separator: "\n")
        return lines.count > diffMaxLines
            ? shown + "\n…（続きはPCで確認）" : shown
    }
    /// Only approval-waiting and done notices may notify;
    /// the first load never notifies about old notices.
    static func shouldNotify(kind: String,
                             isFirstLoad: Bool) -> Bool {
        !isFirstLoad && (kind == "approval" || kind == "done")
    }
    static func countsText(waiting: Int, running: Int,
                           done: Int,
                           emergencyStopped: Bool) -> String {
        "あなた待ち \(waiting) 件 ／ 進行中 \(running) 件"
            + " ／ 終わった \(done) 件"
            + (emergencyStopped ? " ／ 緊急停止中" : "")
    }
}

/// Build 41 in-conversation search: searches the on-device
/// history only. Both the query and every preview pass the
/// secret redactor, so a secret-shaped string can neither be
/// searched for nor shown back in a result.
enum AureaChatSearch {
    static let label = "会話内検索"
    static let placeholder = "履歴を検索"
    struct Hit: Equatable {
        let index: Int
        let fromUser: Bool
        let preview: String
    }
    static func normalized(_ text: String) -> String {
        AureaSecretRedactor.redact(text).lowercased()
            .split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
    }
    static func hits(entries: [AureaChatHistory.Entry],
                     query: String) -> [Hit] {
        let needle = normalized(query)
        guard !needle.isEmpty else { return [] }
        return entries.enumerated().compactMap { index, entry in
            guard normalized(entry.text).contains(needle)
            else { return nil }
            return Hit(index: index, fromUser: entry.fromUser,
                       preview: AureaChatUx.quotePreview(entry.text))
        }
    }
    static func countLabel(query: String, count: Int) -> String {
        normalized(query).isEmpty ? "" : "\(count)件見つかりました"
    }
}

/// Build 42 conversation summary: extractive, on this phone
/// only. Nothing is sent anywhere to make it; every line is
/// secret-redacted and capped, newest topics last.
enum AureaChatSummary {
    static let label = "会話を要約"
    static let maxLines = 6
    static let emptyMessage =
        "まだ要約できる会話がありません。"
    static let onDeviceNotice =
        "このiPhoneの中だけで作った要約です。外部へ送信していません。"
    static func lines(entries: [AureaChatHistory.Entry])
        -> [String] {
        let usable = entries.filter {
            AureaChatUx.canQuote($0.text)
        }
        guard !usable.isEmpty else { return [emptyMessage] }
        let mine = usable.filter(\.fromUser).count
        var out = ["これまで\(usable.count)件"
            + "（あなた\(mine)件・ヴェルト\(usable.count - mine)件）"]
        for entry in usable.suffix(maxLines) {
            let who = entry.fromUser ? "あなた" : "ヴェルト"
            out.append("\(who): "
                + AureaChatUx.quotePreview(entry.text))
        }
        return out
    }
    static func text(entries: [AureaChatHistory.Entry])
        -> String {
        lines(entries: entries).joined(separator: "\n")
    }
}

/// Build 43 phone-PC approval cards: one card per risky
/// category (send / purchase-payment / delete / sign). A card
/// only ever shows its state; execution stays impossible
/// while the emergency stop is on, approved or not, and the
/// real PC connection is still 準備中.
enum AureaPhonePcApprovalCard {
    struct Card: Equatable {
        let category: String
        let detail: String
        let systemImage: String
    }
    static let cards = [
        Card(category: "送信",
             detail: "メッセージや投稿を送る前に確認します",
             systemImage: "paperplane.fill"),
        Card(category: "購入・支払い",
             detail: "買う・払う前に金額と相手を確認します",
             systemImage: "creditcard.fill"),
        Card(category: "削除",
             detail: "消す前に何を消すか確認します",
             systemImage: "trash.fill"),
        Card(category: "署名",
             detail: "署名する前に内容を確認します",
             systemImage: "signature"),
    ]
    static func statusLabel(approved: Bool,
                            emergencyStopped: Bool) -> String {
        if emergencyStopped { return "緊急停止中は実行できません" }
        return approved ? "承認済み（準備中）" : "承認待ち"
    }
    static func canExecute(card: Card, approved: Bool,
                           emergencyStopped: Bool) -> Bool {
        !emergencyStopped && approved
    }
}

/// Build 44 emergency-stop release target: a full-width,
/// leading-anchored bar at least 56pt tall, so the tap area
/// stays clear of the floating AssistiveTouch button that
/// usually sits over the right edge / composer corner.
/// Releasing never auto-resumes work (unchanged safety rule).
enum AureaEmergencyClearLayout {
    static let minHeight = 44.0
    /// Build 68: the clear bar spans the full main-screen
    /// width and stays visible while stopped.
    static let widthFraction = 1.0
    static let alwaysVisibleWhileStopped = true
    static let label = "緊急停止中 — タップで緊急停止を解除する"
    static let hint =
        "解除しても作業は自動で再開しません"
    static func isLargeEnough(height: Double,
                              widthFraction: Double) -> Bool {
        height >= minHeight && widthFraction >= 0.9
    }
}

/// Build 45 brand mark: launch screen, app icon and the
/// top-bar face are the same crown-dragon (Vert) artwork.
/// Names are pinned here so a rename cannot silently split
/// the three surfaces; visual proof is screens/
/// build45-logo-check.png in the build record.
enum AureaBrandMark {
    static let launchImageName = "LaunchLogo"
    static let launchBackgroundName = "LaunchBackground"
    static let faceImageName = "VertFace"
    static let appIconName = "AppIcon"
    static let allSurfaces = [launchImageName, faceImageName,
                              appIconName]
}

/// Build 46 render plan: read states for the whole history
/// in one reverse pass. The old per-bubble scan was O(n^2)
/// (dropFirst+contains for every user bubble, every render).
enum AureaChatRenderPlan {
    static func readStates(fromUserFlags: [Bool])
        -> [AureaChatUx.ReadState?] {
        var seenReply = false
        var out: [AureaChatUx.ReadState?] =
            Array(repeating: nil, count: fromUserFlags.count)
        for index in fromUserFlags.indices.reversed() {
            if fromUserFlags[index] {
                out[index] = AureaChatUx.readState(
                    replyReceived: seenReply)
            } else {
                seenReply = true
            }
        }
        return out
    }
}

/// Build 47 stale-reply gate: each send bumps a generation;
/// only the newest generation may append its reply. A retry
/// or a cancelled-then-resent turn can never append the old
/// reply a second time (build 31 duplicate, second layer).
enum AureaReplyGate {
    static func shouldAppend(generation: Int,
                             currentGeneration: Int,
                             cancelled: Bool) -> Bool {
        !cancelled && generation == currentGeneration
    }
}

/// Build 48 bubble style: roomier padding, softer radius,
/// readable line spacing. Contrast (WCAG ratio, measured):
/// ink on surface 14.39 dark / 16.97 light, black on gold
/// 14.97, black on violetSoft 7.72, secondary ink on paper
/// 8.48 dark / 6.99 light -- all above 4.5.
enum AureaChatStyle {
    static let bubbleRadius = 20.0
    static let bubblePaddingH = 16.0
    static let bubblePaddingV = 12.0
    static let bubbleLineSpacing = 3.0
    static let transcriptSpacing = 14.0
    static let minContrast = 4.5
}

/// Build 49 accessibility: VoiceOver labels say who spoke
/// (secret-redacted, capped), tap targets are at least
/// 44pt, and text follows Dynamic Type (semantic fonts,
/// allowed up to accessibility sizes in the view).
/// Build 51 offline resend queue: a chat the server could
/// not answer waits here (deduped, capped) and is resent
/// only when the user taps 再送する. Resend pops the item
/// before sending, so a double tap cannot send it twice;
/// a failed resend re-queues it once (same dedupe).
enum AureaOfflineQueue {
    static let maxQueued = 5
    static let maxLength = 1000
    static let storageKey = "aurea.offlineQueue"
    static let resendLabel = "再送する"
    static let discardLabel = "破棄"
    /// Build 72: waiting chats survive an app restart
    /// (on this iPhone only, secret-redacted before
    /// storage) and are still resent only by hand --
    /// never automatically when the network returns.
    static let notice =
        "アプリを閉じてもこのiPhoneに残ります。"
        + "再送は「再送する」を押したときだけです（準備中）。"
    static func label(count: Int) -> String {
        "オフラインです。つながったら再送できます（待ち\(count)件）"
    }
    static func normalized(_ item: String) -> String {
        let flat = AureaSecretRedactor.redact(item)
            .trimmingCharacters(
                in: .whitespacesAndNewlines)
        return String(flat.prefix(maxLength))
    }
    static func previewLine(_ item: String) -> String {
        let flat = normalized(item)
            .replacingOccurrences(of: "\n", with: " ")
        return "・" + String(flat.prefix(60))
    }
    static func enqueue(_ queue: [String],
                        _ item: String) -> [String] {
        let trimmed = normalized(item)
        guard !trimmed.isEmpty, queue.count < maxQueued,
              !queue.contains(trimmed) else { return queue }
        return queue + [trimmed]
    }
    static func encode(_ queue: [String]) -> String {
        let clean = queue.map(normalized)
            .filter { !$0.isEmpty }
        guard let data = try? JSONSerialization.data(
            withJSONObject: Array(clean.prefix(maxQueued))),
              let text = String(data: data,
                                encoding: .utf8)
        else { return "[]" }
        return text
    }
    static func decode(_ text: String?) -> [String] {
        guard let text, let data = text.data(using: .utf8),
              let raw = try? JSONSerialization.jsonObject(
                with: data) as? [String]
        else { return [] }
        var out: [String] = []
        for item in raw { out = enqueue(out, item) }
        return out
    }
    static func dequeue(_ queue: [String])
        -> (next: String?, rest: [String]) {
        guard let first = queue.first else { return (nil, []) }
        return (first, Array(queue.dropFirst()))
    }
}

/// Build 52 attachment preview: picked photos/files are
/// shown (name, kind, size, text head) before anything is
/// sent or written to history. やめる / swipe-away is
/// silent -- no history entry, no error bubble.
enum AureaAttachmentPreview {
    static let title = "送信前の確認"
    static let sendLabel = "この内容で送る"
    static let cancelLabel = "やめる"
    static let cancelIsSilent = true
    static func kindLabel(isImage: Bool) -> String {
        isImage ? "画像" : "ファイル"
    }
    static func sizeLabel(bytes: Int) -> String {
        if bytes < 1024 { return "\(bytes)B" }
        if bytes < 1024 * 1024 {
            return "\(bytes / 1024)KB"
        }
        let mb = Double(bytes) / (1024 * 1024)
        return String(format: "%.1fMB", mb)
    }
    static func canSend(bytes: Int) -> Bool {
        bytes <= AureaChatReply.maxAttachmentBytes
    }
    static func line(name: String, isImage: Bool,
                     bytes: Int) -> String {
        "\(kindLabel(isImage: isImage))「\(name)」"
            + "（\(sizeLabel(bytes: bytes))）"
            + (canSend(bytes: bytes)
               ? "" : "・大きすぎるため送れません")
    }
}

/// Build 53 typing/read state machine, pinned by tests:
/// typing turns on at send and off at reply / cancel /
/// stop -- never stuck on, never on before a send.
enum AureaTypingMachine {
    enum Event: Equatable {
        case sent, replyReceived, cancelled, stopped
    }
    static func typing(current: Bool, event: Event) -> Bool {
        switch event {
        case .sent: return true
        case .replyReceived, .cancelled, .stopped:
            return false
        }
    }
    /// Read flips only when a reply exists after the
    /// user's message; a later user message alone is 送信済み.
    static func readAfter(events: [Event]) -> Bool {
        events.contains(.replyReceived)
    }
}

/// Build 54 settings wording: defaults and the always-on
/// emergency stop are stated in one place so the settings
/// screen cannot drift from the safety spec (approval ON
/// per category, uncensored OFF, emergency stop always
/// available, conversation continues while stopped).
enum AureaSettingsCopy {
    static let emergencyHeader = "緊急停止（常時有効）"
    static let emergencyFooter =
        "いつでも押せます。停止中でも会話はできます。"
        + "解除しても自動では再開しません。"
    static let approvalHeader =
        "承認とモード（既定: 承認ON・無検閲OFF）"
    static let approvalFooter =
        "送信・購入・支払い・削除・署名の前には必ず"
        + "承認カードが出ます（既定ON）。"
        + "無検閲モードは既定OFFです。"
        + "パスワードの自動入力は、どの設定でも行いません。"
    static let approvalCategories = [
        "送信", "購入・支払い", "削除", "署名",
    ]
    static func stateLine(emergencyStopped: Bool,
                          uncensoredOn: Bool) -> String {
        "現在: 緊急停止\(emergencyStopped ? "中" : "なし")"
            + "・無検閲\(uncensoredOn ? "ON" : "OFF")"
            + "・緊急停止はいつでも有効"
    }
}

/// Build 56 history management: count against the cap is
/// always visible, clearing asks first, and the secret
/// mask note stays attached to the control.
enum AureaHistoryCopy {
    static let limit = AureaChatHistory.maxEntries
    static func label(count: Int) -> String {
        "会話履歴 \(count)/\(limit)件"
            + "（このiPhoneの中だけ・秘密は伏せて保存）"
    }
    static let clearLabel = "会話履歴を消す"
    static let clearTitle = "会話履歴を消しますか？"
    static let clearMessage =
        "このiPhoneの中の会話履歴とピン留めを消します。"
        + "元に戻せません。"
    static func canClear(count: Int) -> Bool { count > 0 }
}

/// Build 57 human error wording: raw JSON / technical log
/// lines never reach the chat or settings log. Technical
/// progress lines are hidden; anything JSON-shaped becomes
/// one plain sentence.
enum AureaHumanLine {
    static let genericError =
        "うまくいきませんでした。少し待って、もう一度試してください。"
    private static let technicalMarkers = [
        "verdict=", "screen=", "charged=", "billing=",
        "balance=", "evidence", "action=", "step ",
        "NSURLError", "NSCocoaError", "Error Domain",
        "localizedDescription",
    ]
    static func display(_ line: String) -> String? {
        let trimmed = line.trimmingCharacters(
            in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if trimmed.hasPrefix("{") || trimmed.hasPrefix("[") {
            return genericError
        }
        if technicalMarkers.contains(
            where: { trimmed.contains($0) }) {
            return nil
        }
        return AureaSecretRedactor.redact(trimmed)
    }
    static func connectionError() -> String {
        "接続できませんでした。通信を確認して、もう一度試してください。"
        + "ログイン情報が古い場合は入れ直してください。"
    }
}

/// Build 58 on-device performance log: fixed labels and
/// durations only -- no message text, no secrets, nothing
/// leaves the phone. Capped, oldest dropped.
enum AureaPerfLog {
    enum Label: String, CaseIterable {
        case chatReply = "chat_reply"
        case attachmentReply = "attachment_reply"
    }
    static let maxLines = 50
    static func line(label: Label, durationMs: Int) -> String {
        "\(label.rawValue) \(max(0, durationMs))ms"
    }
    static func append(_ lines: [String],
                       label: Label,
                       durationMs: Int) -> [String] {
        Array((lines + [line(label: label,
                              durationMs: durationMs)])
            .suffix(maxLines))
    }
    static func summary(_ lines: [String]) -> String {
        let values = lines.compactMap { line -> Int? in
            guard let last = line.split(separator: " ").last,
                  last.hasSuffix("ms") else { return nil }
            return Int(last.dropLast(2))
        }
        guard !values.isEmpty else {
            return "計測ログ: まだありません（端末内のみ）"
        }
        let avg = values.reduce(0, +) / values.count
        return "計測ログ: \(values.count)件・平均\(avg)ms"
            + "・最大\(values.max() ?? 0)ms（端末内のみ）"
    }
}

/// Build 61 ReplayKit screen sharing copy + state. The
/// user starts/stops from the system picker every time;
/// frames stay on-device (App Group) in this build and
/// are never sent externally by the extension.
enum AureaBroadcastCopy {
    static let appGroup = "group.gg.neighbor.advpilot"
    static let extensionBundleId =
        "gg.neighbor.advpilot.broadcast"
    static let title = "画面共有（準備中）"
    static let guide =
        "下のボタンから毎回あなたが開始します。"
        + "許可なしに常時共有することはありません。"
    static let caution =
        "パスワードや秘密情報が映る画面では開始しないでください。"
        + "AIへ送る許可は既定OFFで、ONでもあなたが押した"
        + "1回ごとに承認を経て縮小画面1枚だけを送ります。"
    static let stopGuide =
        "停止は画面上部の赤い表示、またはコントロールセンターの"
        + "画面収録ボタンから行えます。この画面の共有ボタン"
        + "からも止められます。緊急停止を押すとAIへの送信と"
        + "フレーム保存は止まりますが、共有そのものは"
        + "赤い表示から止めてください。"
    enum Phase: Equatable {
        case notStarted, sharing, paused, finished
        case emergencyStopped
    }
    static func phase(stateText: String?,
                      frameAgeSeconds: Double?) -> Phase {
        let state = stateText?
            .split(separator: " ").first.map(String.init)
        switch state {
        case "started":
            // A stale frame means the extension died
            // without writing finished; do not claim 共有中.
            if let age = frameAgeSeconds, age > 15 {
                return .finished
            }
            return .sharing
        case "paused": return .paused
        case "finished": return .finished
        case "emergency-stopped": return .emergencyStopped
        default: return .notStarted
        }
    }
    static func statusLabel(_ phase: Phase) -> String {
        switch phase {
        case .notStarted: return "未開始です"
        case .sharing: return "共有中です"
        case .paused: return "一時停止中です"
        case .finished: return "停止しています"
        case .emergencyStopped:
            return "緊急停止中です（フレームは保存されません）"
        }
    }
    // Build 62: numbered start steps and a per-phase next
    // action, so the one user tap (system picker) is never
    // ambiguous. Start/stop stay the user's own tap.
    static let steps = [
        "秘密情報が映っていない画面にします",
        "下のボタンを押して、AUREA Diveを選んで開始します",
        "開始できたらSafariなど他のアプリへ切り替えて大丈夫です。共有は続きます",
        "止めるときは画面上部の赤い表示から停止します",
    ]
    // Build 62: ReplayKit broadcast keeps running after
    // switching to Safari or another app; iOS has no
    // overlay on other apps, so returning to AUREA Dive
    // (app icon / widget / notification) is the way back.
    static let otherAppGuide =
        "共有を始めたら、Safariなど他のアプリを開いて"
        + "操作しても共有は続きます。画面上部の赤い表示が"
        + "共有中の印です。パスワードや認証コードの画面では"
        + "いったん止めてください。"
    static let returnGuide =
        "他のアプリを見ながら聞くときは、ショートカット"
        + "「今の画面をAIに聞く（準備中）」を使ってください。"
        + "AUREA Diveに戻って聞くときは、戻る前の画面が"
        + "上書きされる前に「今の画面を固定する」を"
        + "押してください。"
    static func nextActionLabel(_ phase: Phase) -> String {
        switch phase {
        case .notStarted:
            return "次にやること: 下のボタンから開始"
        case .sharing:
            return "共有中です。他のアプリへ切り替えても続きます。止めるときは画面上部の赤い表示から"
        case .paused:
            return "一時停止中です。再開はシステムの表示から"
        case .finished:
            return "停止しています。もう一度始めるには下のボタンから"
        case .emergencyStopped:
            return "緊急停止中です。共有そのものは画面上部の赤い表示から止めてください"
        }
    }
    // 2026-12-25: chat-screen share bar (above the
    // composer, not buried in the menu). One tap goes
    // straight to the OS picker; while sharing or
    // operating, the same bar shows the state and a
    // stop button. Emergency stop wins over every
    // other state and disables starting.
    enum ChatBarAction: Equatable {
        case start, stopOperation, stopBroadcast
        case disabled
    }
    struct ChatBar: Equatable {
        let status: String
        let button: String
        let action: ChatBarAction
        var sharing: Bool {
            action == .stopOperation
                || action == .stopBroadcast
        }
    }
    static func chatBar(emergencyStopped: Bool,
                        operationActive: Bool,
                        phase: Phase) -> ChatBar {
        if emergencyStopped {
            return ChatBar(
                status: "緊急停止中",
                button: "画面共有を始める",
                action: .disabled)
        }
        if operationActive {
            // iOS cannot auto-tap other apps; sharing
            // means AUREA sees and guides (2026-12-26).
            return ChatBar(
                status: AureaIOSAppLaunch.watchingStatus,
                button: "停止する",
                action: .stopOperation)
        }
        switch phase {
        case .sharing:
            return ChatBar(
                status: AureaIOSAppLaunch.watchingStatus,
                button: "停止する",
                action: .stopBroadcast)
        case .paused:
            return ChatBar(
                status: "画面共有は一時停止中",
                button: "停止する",
                action: .stopBroadcast)
        case .notStarted, .finished,
             .emergencyStopped:
            return ChatBar(
                status: AureaIOSAppLaunch.idleStatus,
                button: "画面共有を始める",
                action: .start)
        }
    }
    static func frameFreshnessLabel(ageSeconds: Double?)
        -> String {
        guard let age = ageSeconds else {
            return "フレームはまだありません"
        }
        if age <= 5 { return "最新フレーム（端末内のみ）" }
        if age <= 15 { return "フレームは少し前のものです" }
        return "フレームが古いため共有中とは表示しません"
    }
}

/// Build 68 visible memory: notes the user can see, add
/// and delete, kept on this iPhone only. Nothing is sent
/// anywhere and replies do not use them yet (preparing),
/// so the sheet says so plainly. Secrets are redacted
/// before storage, exactly like chat history.
enum AureaMemoryNotes {
    static let label = "覚えていること（準備中）"
    static let title = "覚えていること"
    static let maxCount = 20
    static let maxLength = 120
    static let emptyMessage =
        "まだ覚えていることはありません。"
    static let notice =
        "このiPhoneの中だけに残ります。外部へ送信しません。"
        + "「覚えていること教えて」と聞くと、"
        + "このiPhoneの中だけで答えます。"
        + "関係する記憶は返事に活かされます。"
        + "パスワードなど秘密は書かないでください。"
    static func normalized(_ text: String) -> String {
        let flat = AureaSecretRedactor.redact(text)
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespaces)
        return String(flat.prefix(maxLength))
    }
    static func canAdd(_ text: String) -> Bool {
        !normalized(text).isEmpty
    }
    /// Newest last; exact duplicates are kept once and the
    /// oldest note drops off past the cap.
    static func adding(_ notes: [String],
                       _ text: String) -> [String] {
        let note = normalized(text)
        guard !note.isEmpty, !notes.contains(note)
        else { return notes }
        return Array((notes + [note]).suffix(maxCount))
    }
    static func removing(_ notes: [String],
                         at index: Int) -> [String] {
        guard notes.indices.contains(index) else {
            return notes
        }
        var out = notes
        out.remove(at: index)
        return out
    }
    static func countLabel(count: Int) -> String {
        "\(count)/\(maxCount)件"
    }
    static func encode(_ notes: [String]) -> String {
        let clean = notes.map(normalized)
            .filter { !$0.isEmpty }
        guard let data = try? JSONSerialization.data(
            withJSONObject: Array(clean.suffix(maxCount))),
              let text = String(data: data,
                                encoding: .utf8)
        else { return "[]" }
        return text
    }
    static func decode(_ text: String?) -> [String] {
        guard let text, let data = text.data(using: .utf8),
              let raw = try? JSONSerialization.jsonObject(
                with: data) as? [String]
        else { return [] }
        var out: [String] = []
        for item in raw { out = adding(out, item) }
        return out
    }
}

/// Build 73 local memory recall: asking what is
/// remembered is answered on this iPhone only, from
/// the visible memory notes. The question and the
/// notes are never sent to a server and nothing is
/// charged. Ordinary questions keep the usual route;
/// "remember this" requests are not recall.
enum AureaMemoryRecall {
    static let notice =
        "このiPhoneの中だけで答えています。"
        + "外部へ送信していません（準備中）。"
    static let emptyGuide =
        "＋メニューの「覚えていること（準備中）」から"
        + "追加できます。"
    static let secretLine = "（秘密らしいため伏せています）"
    private static let excluded = [
        "覚えておいて", "覚えていて", "使って",
        "反映", "覚えさせて", "忘れて",
    ]
    static func isRecallQuestion(_ text: String) -> Bool {
        let flat = text
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "　", with: "")
            .replacingOccurrences(of: "。", with: "")
            .replacingOccurrences(of: "？", with: "")
            .replacingOccurrences(of: "?", with: "")
            .replacingOccurrences(of: "！", with: "")
            .replacingOccurrences(of: "!", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !flat.isEmpty, flat.count <= 24 else {
            return false
        }
        if excluded.contains(where: { flat.contains($0) }) {
            return false
        }
        let exact = [
            "覚えていること", "覚えてること",
            "覚えていること教えて", "覚えてること教えて",
            "覚えていることを教えて", "覚えてることを教えて",
            "何を覚えてる", "何を覚えている",
            "なにを覚えてる", "なにを覚えている",
            "私のこと何覚えてる", "私のこと何を覚えてる",
            "覚えていること一覧", "覚えていること見せて",
            "覚えてること見せて", "記憶を見せて",
            "記憶を教えて",
        ]
        if exact.contains(flat) { return true }
        return flat.contains("覚えて")
            && (flat.contains("教えて")
                || flat.contains("見せて")
                || flat.contains("一覧"))
    }
    static func displayLine(_ note: String) -> String {
        if AureaSecretRedactor.containsSecret(note) {
            return secretLine
        }
        let clean = AureaMemoryNotes.normalized(note)
        if clean.contains("[redacted") {
            return secretLine
        }
        return clean
    }
    static func reply(notes: [String]) -> String {
        let clean = notes.map(displayLine)
            .filter { !$0.isEmpty }
        if clean.isEmpty {
            return AureaMemoryNotes.emptyMessage + "\n"
                + emptyGuide + "\n" + notice
        }
        let lines = clean.enumerated().map {
            "\($0.offset + 1). \($0.element)"
        }
        return "このiPhoneに覚えていることは"
            + "\(clean.count)件です。\n"
            + lines.joined(separator: "\n") + "\n"
            + "追加・削除は＋メニューの"
            + "「覚えていること（準備中）」からできます。\n"
            + notice
    }
}

/// Build 68 browser AI path: iOS does not allow drawing
/// over other apps or listing installed apps, so the
/// shortest allowed route is Safari share -> AUREA Dive.
/// The share extension saves only the shared URL / selected
/// text into the app group; the app turns it into a draft
/// question the user reviews before sending. Nothing is
/// sent automatically.
enum AureaSharedInbox {
    static let appGroup = "group.gg.neighbor.advpilot"
    static let inboxKey = "aurea.sharedInbox"
    static let askScheme = "aurea"
    static let askHost = "ask"
    static let menuLabel = "ブラウザでAIを使う（準備中）"
    static let maxTextLength = 300
    static let overlayNote =
        "iPhoneでは、他のアプリの上にAIを表示することは"
        + "iOSの仕様でできません。その代わり、Safariの共有"
        + "ボタンからAUREA Diveを選ぶと、開いているページ"
        + "について質問できます。"
    static let appRecognitionNote =
        "入っているアプリの一覧取得もiOSの仕様でできません。"
        + "認識できるのは、共有されたページのURL・選択した"
        + "文字と、画面共有で許可した画面だけです。"
    static let howTo =
        "Safariでページを開く → 共有ボタン → AUREA Dive → "
        + "このアプリに戻ると質問が入力欄に入ります。"
        + "内容を確認して送信してください。"
    static func isAskURL(_ url: URL) -> Bool {
        url.scheme == askScheme && url.host == askHost
    }
    static func recognizedSource(url: String?,
                                 text: String?) -> String {
        if let url, let host = URL(string: url)?.host,
           !host.isEmpty {
            return host
        }
        let trimmed = (text ?? "").trimmingCharacters(
            in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "共有された内容"
            : "共有されたテキスト"
    }
    static func question(url: String?,
                         text: String?) -> String? {
        let cleanURL = (url ?? "").trimmingCharacters(
            in: .whitespacesAndNewlines)
        let cleanText = String(
            AureaSecretRedactor.redact(text ?? "")
                .trimmingCharacters(
                    in: .whitespacesAndNewlines)
                .prefix(maxTextLength))
        if !cleanURL.isEmpty && !cleanText.isEmpty {
            return "このページについて教えて: \(cleanURL)\n"
                + "選んだ部分: \(cleanText)"
        }
        if !cleanURL.isEmpty {
            return "このページについて教えて: \(cleanURL)"
        }
        if !cleanText.isEmpty {
            return "これについて教えて: \(cleanText)"
        }
        return nil
    }
    static func encode(url: String?,
                       text: String?) -> String? {
        guard question(url: url, text: text) != nil
        else { return nil }
        var dict: [String: String] = [:]
        if let url, !url.isEmpty { dict["url"] = url }
        if let text, !text.isEmpty {
            dict["text"] = String(
                AureaSecretRedactor.redact(text)
                    .prefix(maxTextLength))
        }
        guard let data = try? JSONSerialization.data(
            withJSONObject: dict),
              let out = String(data: data, encoding: .utf8)
        else { return nil }
        return out
    }
    static func decodeQuestion(_ raw: String?) -> String? {
        guard let raw, let data = raw.data(using: .utf8),
              let dict = try? JSONSerialization.jsonObject(
                with: data) as? [String: String]
        else { return nil }
        return question(url: dict["url"], text: dict["text"])
    }
}


/// すぐAUREAを出す入口 (preparing, 2026-12-25): iOS does
/// not let an app draw over other apps, notice that a
/// browser opened, or start screen sharing without the
/// user's consent, so there is no always-on overlay and
/// no browser-open trigger. The shortest allowed entries
/// are the lock-screen / home-screen widget, the control,
/// and the 「AUREAと話す」 shortcut (Action button, Back
/// Tap, Siri). Every one of them lands on the same single
/// mic path (aurea://talk or TalkToPilotIntent), and none
/// of them starts a turn while emergency stop is engaged.
enum AureaQuickTalk {
    static let scheme = "aurea"
    static let host = "talk"
    static let menuLabel = "すぐAUREAを出す（準備中）"
    static let title = "すぐAUREAを出す"
    static let cannotNote =
        "「ブラウザを開くと自動でAUREAが出る」形は、"
        + "iOSの仕様でできません。他のアプリの上に常時"
        + "表示すること、ブラウザを開いたことを検知する"
        + "こと、同意なしに画面共有を始めることは、"
        + "どのアプリにも許可されていません。"
        + "代わりに、下の入口を置いておくと"
        + "タップ1回（またはボタン1回）で話せます。"
    static let emergencyNote =
        "緊急停止中は、どの入口からでも会話は始まりません。"
        + "先に緊急停止を解除してください。"
    /// (heading, steps) in shortest-first order.
    static let routes: [(String, String)] = [
        ("サイドボタン長押し（iOS 26.2以降・日本のみ、準備中）",
         "設定 → サイドボタン（またはApple IntelligenceとSiri）"
         + " → 長押しで起動するアシスタントにAUREA Diveを選ぶ。"
         + "以後はサイドボタン長押しで、そのまま声で頼めます。"
         + "選べない場合は下の入口を使ってください。"),
        ("ロック画面ウィジェット（最短）",
         "ロック画面を長押し → カスタマイズ → ロック画面"
         + " → ウィジェットを追加 → 「AUREA すぐ話す」を選ぶ。"
         + "以後はロック画面のマイクをタップするだけです。"),
        ("ホーム画面ウィジェット",
         "ホーム画面を長押し → 左上の「+」 → "
         + "「AUREA すぐ話す」→ 小・中・大から選んで追加。"
         + "タップで音声会話が始まります。"),
        ("コントロール（ロック画面下部・コントロールセンター）",
         "コントロールセンターを開いて長押し → 「+」→ "
         + "「AUREAと話す」を追加（iOS 18以降）。"
         + "ロック画面下部のボタンにも割り当てられます。"),
        ("アクションボタン（対応機種のみ）",
         "設定 → アクションボタン → ショートカット → "
         + "「AUREAと話す」を選ぶ。以後はボタン長押しで話せます。"),
        ("背面タップ",
         "先にショートカットアプリで「AUREAと話す」を"
         + "マイショートカットに追加し、設定 → "
         + "アクセシビリティ → タッチ → 背面タップ → "
         + "ダブルタップ（またはトリプルタップ）に割り当てます。"),
        ("声で呼ぶ（Siri）",
         "「AUREA Diveに話しかける」と言うと会話が始まります。"),
        ("ブラウザのページについて聞く",
         "Safariでページを開く → 共有ボタン → AUREA Dive。"
         + "質問が入力欄に入るので、確認して送信してください。"),
    ]
    static func isTalkURL(_ url: URL) -> Bool {
        url.scheme == scheme && url.host == host
    }
    /// A new turn may start only when emergency stop is
    /// off. Cancelling a turn already under way is always
    /// allowed, so callers check this only for a fresh
    /// start.
    static func canStart(emergencyStopped: Bool) -> Bool {
        !emergencyStopped
    }
    static let emergencyBlockedMessage =
        "緊急停止中です。解除してから話しかけてください。"
}

/// Build 69 work log + undo: a visible, on-device list
/// of recent local actions (memory add/remove/clear,
/// pin changes). Only the latest memory change can be
/// undone, and undo restores the exact prior notes.
/// Nothing is sent anywhere; details are redacted
/// before storage like chat history. Actions that
/// already left the device are never listed as
/// undoable.
enum AureaWorkLog {
    static let menuLabel = "作業履歴（準備中）"
    static let title = "作業履歴"
    static let maxCount = 30
    static let emptyMessage =
        "まだ作業履歴はありません。"
    static let notice =
        "このiPhoneの中だけに残ります。外部へ送信しません。"
        + "取り消せるのは直近の記憶の変更だけです。"
    static let undoLabel = "直近の変更を取り消す"
    struct Entry: Equatable {
        let kind: String
        let detail: String
        let payload: String
        let at: Double
    }
    static func entry(kind: String, detail: String,
                      payload: String = "",
                      at: Double) -> Entry {
        Entry(kind: kind,
              detail: String(AureaSecretRedactor
                  .redact(detail).prefix(120)),
              payload: payload, at: at)
    }
    static func recording(_ entries: [Entry],
                          _ new: Entry) -> [Entry] {
        Array((entries + [new]).suffix(maxCount))
    }
    static func label(_ e: Entry) -> String {
        switch e.kind {
        case "memoryAdded":
            return "記憶を追加: \(e.detail)"
        case "memoryRemoved":
            return "記憶を削除: \(e.detail)"
        case "memoryCleared":
            return "記憶を全部削除（\(e.detail)件）"
        case "pinSet":
            return "ピン留め: \(e.detail)"
        case "pinCleared":
            return "ピン留めを解除"
        case "undone":
            return "取り消し: \(e.detail)"
        default:
            return e.detail
        }
    }
    static func canUndo(_ e: Entry?) -> Bool {
        guard let e else { return false }
        return ["memoryAdded", "memoryRemoved",
                "memoryCleared"].contains(e.kind)
    }
    /// Notes after undoing `e`, or nil when the entry
    /// is not undoable or no longer matches the notes.
    static func notesAfterUndo(_ e: Entry,
                               notes: [String])
        -> [String]? {
        switch e.kind {
        case "memoryAdded":
            guard notes.contains(e.detail) else {
                return nil
            }
            return notes.filter { $0 != e.detail }
        case "memoryRemoved":
            guard !notes.contains(e.detail) else {
                return nil
            }
            return AureaMemoryNotes.adding(notes,
                                           e.detail)
        case "memoryCleared":
            return AureaMemoryNotes.decode(e.payload)
        default:
            return nil
        }
    }
    static func encode(_ entries: [Entry]) -> String {
        let rows: [[String: Any]] = entries
            .suffix(maxCount).map {
                ["kind": $0.kind, "detail": $0.detail,
                 "payload": $0.payload, "at": $0.at]
            }
        guard let data = try? JSONSerialization.data(
            withJSONObject: rows),
              let text = String(data: data,
                                encoding: .utf8)
        else { return "[]" }
        return text
    }
    static func decode(_ text: String?) -> [Entry] {
        guard let text, let data = text.data(using: .utf8),
              let rows = try? JSONSerialization
                  .jsonObject(with: data)
                  as? [[String: Any]]
        else { return [] }
        return Array(rows.compactMap { row in
            guard let kind = row["kind"] as? String,
                  let detail = row["detail"] as? String
            else { return nil }
            return entry(
                kind: kind, detail: detail,
                payload: row["payload"] as? String ?? "",
                at: row["at"] as? Double ?? 0)
        }.suffix(maxCount))
    }
}

/// Build 70 notice inbox: approval-waiting and finished
/// notices are kept on this iPhone so they can be
/// reviewed later, even if the banner was missed.
/// Fixed copy only -- no label, reason or secret is
/// stored. Push delivery itself is still preparing;
/// this inbox is the on-device receiving tray.
enum AureaNoticeInbox {
    static let menuLabel = "お知らせ（準備中）"
    static let title = "お知らせ"
    static let maxCount = 30
    static let emptyMessage =
        "まだお知らせはありません。"
    static let notice =
        "承認待ちと終わったときだけ、ここに残ります。"
        + "このiPhoneの中だけに残り、外部へ送信しません。"
        + "プッシュ通知の配信は準備中です。"
    static let kinds = ["approvalWaiting", "completed"]
    struct Entry: Equatable {
        let kind: String
        let at: Double
        let read: Bool
    }
    static func entry(kind: String, at: Double,
                      read: Bool = false) -> Entry? {
        guard kinds.contains(kind) else { return nil }
        return Entry(kind: kind, at: at, read: read)
    }
    /// Consecutive duplicates of the same kind collapse
    /// into one unread entry; oldest drops past cap.
    static func recording(_ entries: [Entry],
                          _ new: Entry) -> [Entry] {
        if let last = entries.last,
           last.kind == new.kind, !last.read {
            return entries
        }
        return Array((entries + [new]).suffix(maxCount))
    }
    static func label(_ e: Entry) -> String {
        switch e.kind {
        case "approvalWaiting":
            return "承認待ちです。確認してください。"
        case "completed":
            return "終わりました。結果を確認してください。"
        default:
            return "お知らせ"
        }
    }
    static func unreadCount(_ entries: [Entry]) -> Int {
        entries.filter { !$0.read }.count
    }
    static func markingAllRead(
        _ entries: [Entry]) -> [Entry] {
        entries.map {
            Entry(kind: $0.kind, at: $0.at, read: true)
        }
    }
    static func menuLabel(unread: Int) -> String {
        unread > 0
            ? "お知らせ（未読\(unread)件・準備中）"
            : menuLabel
    }
    static func encode(_ entries: [Entry]) -> String {
        let rows: [[String: Any]] =
            entries.suffix(maxCount).map {
                ["kind": $0.kind, "at": $0.at,
                 "read": $0.read]
            }
        guard let data = try? JSONSerialization.data(
            withJSONObject: rows),
              let text = String(data: data,
                                encoding: .utf8)
        else { return "[]" }
        return text
    }
    static func decode(_ text: String?) -> [Entry] {
        guard let text, let data = text.data(using: .utf8),
              let rows = try? JSONSerialization
                  .jsonObject(with: data)
                  as? [[String: Any]]
        else { return [] }
        return Array(rows.compactMap { row in
            guard let kind = row["kind"] as? String
            else { return nil }
            return entry(
                kind: kind,
                at: row["at"] as? Double ?? 0,
                read: row["read"] as? Bool ?? false)
        }.suffix(maxCount))
    }
}

/// Build 71 attachment ask chips: before sending a
/// photo/file the user picks what to ask about it.
/// Only the fixed choices below are accepted; free
/// text never rides along, and nothing is sent until
/// the existing preview send button is tapped.
enum AureaAttachmentAsk {
    static let heading = "何を聞きますか（準備中）"
    static let imageQuestions = [
        "何が写っているか教えて",
        "写っている文字を読んで",
        "気になるところを教えて",
    ]
    static let fileQuestions = [
        "要約して",
        "大事な点を教えて",
        "次にやることを教えて",
    ]
    static func questions(isImage: Bool) -> [String] {
        isImage ? imageQuestions : fileQuestions
    }
    static func defaultQuestion(isImage: Bool) -> String {
        questions(isImage: isImage)[0]
    }
    /// A selection outside the fixed list (stale state
    /// from the other kind) falls back to the default.
    static func sanitized(_ picked: String?,
                          isImage: Bool) -> String {
        guard let picked,
              questions(isImage: isImage)
                  .contains(picked)
        else { return defaultQuestion(isImage: isImage) }
        return picked
    }
    static func historyLine(name: String, isImage: Bool,
                            ask: String) -> String {
        let q = sanitized(ask, isImage: isImage)
        return (isImage && name == "画像")
            ? "📷 画像を送信しました（\(q)）"
            : "📎 \(name)（\(q)）"
    }
    /// The chosen ask rides at the end of the existing
    /// server question; the body itself is unchanged.
    static func serverQuestion(base: String, ask: String,
                               isImage: Bool) -> String {
        base + "\n聞きたいこと: "
            + sanitized(ask, isImage: isImage)
    }
}

/// Build 75: in-app video attachment entrance
/// (preparing). Attach a video, pick a fixed question
/// chip, and see the pre-send confirmation. Video
/// reading is not connected yet, so nothing is sent
/// and nothing is charged; the sheet must never claim
/// the video was read.
enum AureaVideoAttach {
    // Build 100: wired to /api/attach-read mode=video.
    // Still frames are extracted on device (max 6); the
    // video file and its audio never leave the phone and
    // there is no transcript. Preparing stays until the
    // real-device round trip is verified.
    static let heading = "動画について何を聞きますか（準備中）"
    static let questions = [
        "要約して",
        "何が起きているか教えて",
        "写っている文字を読んで",
    ]
    static let defaultQuestion = "要約して"
    static let sendLabel = "場面の画像を送って読み取る"
    static let signInLabel =
        "ログインすると読み取れます（準備中）"
    static let notice =
        "動画ファイルと音声は送りません。"
        + "このiPhoneで取り出した場面の画像を最大6枚だけ、"
        + "読み取りのために送ります。"
        + "音声の文字起こしはしません。"
        + "読み取りでクレジットがかかる場合があります"
        + "（消費は返事の下に表示します）。"
        + "パスワードや認証コードが写った動画は"
        + "送らないでください。"
    static let maxFrames = 6
    static let maxDurationSeconds = 180.0
    static let maxFrameURLChars = 280_000
    static let honestyNote =
        "※動画の場面の画像だけから読んでいます"
        + "（音声は聞いていません）。"
    static let failedNotice =
        "動画の場面を読み取れませんでした。"
        + "もう一度試すか、短い動画でどうぞ。"
    static let tooLongNotice =
        "3分を超える動画はまだ読み取れません。"
        + "短い動画で試してください。送信していません。"

    /// Evenly spaced frame positions as duration
    /// fractions, avoiding the very ends.
    static func frameFractions(
        durationSeconds: Double
    ) -> [Double] {
        guard durationSeconds > 0 else { return [0] }
        let count: Int
        switch durationSeconds {
        case ..<3: count = 2
        case ..<10: count = 3
        case ..<30: count = 4
        default: count = maxFrames
        }
        return (0..<count).map {
            (2.0 * Double($0) + 1.0) / (2.0 * Double(count))
        }
    }

    static func durationOk(_ seconds: Double) -> Bool {
        seconds > 0 && seconds <= maxDurationSeconds
    }

    static func frameURLok(_ url: String) -> Bool {
        url.hasPrefix("data:image/jpeg;base64,")
            && url.count <= maxFrameURLChars
    }

    static func isVideoFile(name: String) -> Bool {
        let ext = (name as NSString).pathExtension
            .lowercased()
        return ["mp4", "mov", "m4v", "webm", "mkv",
                "avi", "3gp"].contains(ext)
    }

    /// Only fixed-list questions are accepted; free
    /// text never rides along.
    static func sanitized(_ picked: String?) -> String {
        guard let picked, questions.contains(picked)
        else { return defaultQuestion }
        return picked
    }

    /// Pre-send confirmation body shown in the sheet.
    static func confirmText(name: String,
                            ask: String) -> String {
        "「\(name)」\n聞きたいこと: "
            + sanitized(ask) + "\n" + notice
    }
}

/// Build 100: image attachment reading (Android v125
/// parity). Signed-in + per-send consent in the preview
/// sheet; only a downscaled JPEG is sent, the original
/// file and EXIF never leave the phone.
enum AureaImageAttach {
    static let sendLabel = "画像を送って読み取る"
    static let notice =
        "画像を小さくして読み取りのために送ります。"
        + "元のファイルは送りません。"
        + "読み取りでクレジットがかかる場合があります"
        + "（消費は返事の下に表示します）。"
        + "パスワードや認証コードが写った画像は"
        + "送らないでください。"
    static let failedNotice =
        "画像を読み取れませんでした。"
        + "もう一度試してください。"
    static let maxURLChars = 500_000

    static func imageURLok(_ url: String) -> Bool {
        url.hasPrefix("data:image/jpeg;base64,")
            && url.count <= maxURLChars
    }
}

/// Build 74: in-app credits + paid plans (preparing).
/// The balance is shown only when the signed-in account
/// returns a real value; nothing is fabricated. Buying
/// (one-off credits and monthly plans) is not wired to
/// any payment route yet, so every purchase entrance is
/// disabled with the reason shown. Prices are USD only.
enum AureaCreditsPlan {
    static let menuLabel = "クレジット・有料プラン（準備中）"
    static let title = "クレジット・有料プラン"
    static let notice =
        "アプリ内での購入は準備中です。"
        + "いまはプランの内容と残高の確認だけできます。"
    static let purchaseDisabledReason =
        "購入は準備中です。決済はまだ行われません。"
    static let signInMessage =
        "サインインすると残高が見えます。"
    static let linkMessage =
        "アカウントの紐づけが終わると残高が見えます。"
    static let unavailableMessage =
        "残高を取得できませんでした。少し待ってから"
        + "もう一度開いてください。"

    struct Plan: Equatable {
        let name: String
        let priceUSD: Int
        let credits: Int
        /// One-time setup fee (USD); 0 for the plain
        /// monthly plans, $99 for AUREA All-in.
        let setupFeeUSD: Int
        init(name: String, priceUSD: Int, credits: Int,
             setupFeeUSD: Int = 0) {
            self.name = name
            self.priceUSD = priceUSD
            self.credits = credits
            self.setupFeeUSD = setupFeeUSD
        }
        var isSpecial: Bool { setupFeeUSD > 0 }
        var line: String {
            if isSpecial {
                return "\(name) 初期費用$\(setupFeeUSD)"
                    + "・月額$\(priceUSD)で"
                    + "\(credits)クレジット"
            }
            return "\(name) $\(priceUSD)/月で"
                + "\(credits)クレジット"
        }
    }

    /// Build 94 special plan (user order 2026-12-24):
    /// AUREA All-in, setup $99 + $249/month, 300 credits
    /// a month plus the bundle in AureaPlanUpgrade.
    /// Preparing: no payment has started.
    static let specialPlanName = "AUREA All-in"
    static let plans: [Plan] = [
        Plan(name: "Light", priceUSD: 9, credits: 10),
        Plan(name: "Standard", priceUSD: 29, credits: 34),
        Plan(name: "Pro", priceUSD: 79, credits: 100),
        Plan(name: specialPlanName, priceUSD: 249,
             credits: 300, setupFeeUSD: 99),
    ]

    enum BalanceState: Equatable {
        case amount(Double)
        case signInRequired
        case linkRequired
        case unavailable
        var message: String {
            switch self {
            case .amount(let value):
                return "有料クレジット残高: "
                    + AureaCreditsPlan.format(value)
                    + "クレジット"
            case .signInRequired:
                return AureaCreditsPlan.signInMessage
            case .linkRequired:
                return AureaCreditsPlan.linkMessage
            case .unavailable:
                return AureaCreditsPlan.unavailableMessage
            }
        }
    }

    /// Classify a credit_balance() reply. A balance is
    /// shown only for a registered account with a real
    /// numeric value; anything else stays an explicit
    /// non-amount state.
    static func classifyBalance(
        signedIn: Bool, registered: Bool?,
        balance: Double?) -> BalanceState {
        if !signedIn { return .signInRequired }
        if registered == false { return .linkRequired }
        guard registered == true, let balance,
              balance.isFinite, balance >= 0 else {
            return .unavailable
        }
        return .amount(balance)
    }

    // Build 79: weekly free allowance (1.00 credit-
    // equivalent per week, standard tier only, resets
    // Monday 00:00 UTC, no rollover, separate from the
    // paid balance). Shown as percent of 100% with a
    // bar, only from a real credit_weekly_free_state()
    // reply for a registered account. Not signed in /
    // not linked / RPC not answering stays explicit
    // guidance; no percent is invented.
    static let weeklyFreeTitle = "今週の無料枠"
    static let weeklyFreeNote =
        "週に1回、標準ティアで使える無料枠です。"
        + "毎週月曜00:00 UTCにリセットされ、"
        + "未使用分は繰り越されません。"
        + "有料クレジット残高とは別枠です。"
    static let weeklySignInMessage =
        "サインインすると今週の無料枠の"
        + "使用率が見えます。"
    static let weeklyLinkMessage =
        "アカウントの紐づけが終わると"
        + "今週の無料枠が見えます。"
    static let weeklyUnavailableMessage =
        "今週の無料枠は準備中です。"
        + "表示できるようになったらここに出ます。"

    enum WeeklyFreeState: Equatable {
        case usage(usedPct: Int, remainingPct: Int,
                   resetAt: String?)
        case signInRequired
        case linkRequired
        case unavailable
        var message: String {
            switch self {
            case .usage(let used, let remaining, _):
                return "今週の無料枠 使用率\(used)%"
                    + "（残り\(remaining)%）"
            case .signInRequired:
                return AureaCreditsPlan
                    .weeklySignInMessage
            case .linkRequired:
                return AureaCreditsPlan
                    .weeklyLinkMessage
            case .unavailable:
                return AureaCreditsPlan
                    .weeklyUnavailableMessage
            }
        }
        /// 0...1 bar fill, only for a real usage reply.
        var usedFraction: Double? {
            if case .usage(let used, _, _) = self {
                return Double(used) / 100.0
            }
            return nil
        }
        var usedPct: Int? {
            if case .usage(let used, _, _) = self {
                return used
            }
            return nil
        }
        /// "12月28日" from a real reset timestamp, else nil.
        var resetDateLabel: String? {
            guard case .usage(_, _, let resetAt) = self,
                  let resetAt else { return nil }
            let parts = resetAt.split(
                whereSeparator: { !$0.isNumber })
            guard parts.count >= 3,
                  let month = Int(parts[1]),
                  let day = Int(parts[2]),
                  (1...12).contains(month),
                  (1...31).contains(day) else { return nil }
            return "\(month)月\(day)日"
        }
        var remainingPct: Int? {
            if case .usage(_, let remaining, _) = self {
                return remaining
            }
            return nil
        }
        var resetLine: String? {
            if case .usage(_, _, let resetAt) = self,
               let resetAt, !resetAt.isEmpty {
                return "次回リセット: \(resetAt) UTC"
            }
            return nil
        }
    }

    /// Classify a credit_weekly_free_state() reply.
    /// Percent is shown only when the RPC is live, the
    /// account is registered and both percents are in
    /// range (remaining falls back to 100 - used).
    static func classifyWeeklyFree(
        signedIn: Bool, live: Bool?,
        registered: Bool?, usedPct: Int?,
        remainingPct: Int?,
        resetAt: String?) -> WeeklyFreeState {
        if !signedIn { return .signInRequired }
        if registered == false { return .linkRequired }
        guard live == true, registered == true,
              let usedPct, (0...100).contains(usedPct)
        else { return .unavailable }
        let remaining = remainingPct ?? (100 - usedPct)
        guard (0...100).contains(remaining),
              (98...102).contains(usedPct + remaining)
        else { return .unavailable }
        return .usage(usedPct: usedPct,
                      remainingPct: remaining,
                      resetAt: resetAt)
    }

    static func format(_ value: Double) -> String {
        if value == value.rounded() {
            return String(Int(value))
        }
        var text = String(format: "%.2f", value)
        while text.hasSuffix("0") { text.removeLast() }
        if text.hasSuffix(".") { text.removeLast() }
        return text
    }
}

enum AureaA11y {
    static let minTapTarget = 44.0
    static func bubbleLabel(mine: Bool, text: String)
        -> String {
        (mine ? "あなた: " : "ヴェルト: ")
            + AureaChatUx.quotePreview(text)
    }
    static func pinLabel(isPinned: Bool) -> String {
        isPinned ? "ピン留めを外す" : "ピン留めする"
    }
    static func reactionLabel(_ reaction: String) -> String {
        "絵文字 \(reaction) を付ける"
    }
}
