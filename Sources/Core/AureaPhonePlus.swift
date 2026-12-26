// AUREA Dive build 24 phone-plus layer (build 23 parity + fixes) (added 2026-12-20, Apache-2.0
// fork modification). Pure logic ported from the Android v26 spec:
// voice choice (build 64: natural default / bright / calm, plus
// own-voice preparing; legacy saved ids migrate), hands-free
// conversation-loop decisions, chat-history
// persistence codec, approval-sheet countdown wording and
// screen-share recovery detection. No UI or device frameworks here,
// so Scripts/test.sh can unit-test it on macOS.
//
// Safety invariants (same as Android):
// - Conversation mode never re-listens after an emergency stop,
//   while a run/approval is active, or past a turn cap.
// - History entries are secret-redacted before encoding; the codec
//   caps count/length and drops blanks.
// - Screen-share consent is single-use on iOS too, so recovery is
//   "ask the user to grant again", never a silent restart.
// - AUREA is always read 「オーリア」 in spoken text.
import Combine
import Foundation

/// Build 64 voice choices. Internal ids (natural / bright /
/// calm / own) never appear on screen; the labels below are
/// the only user-facing names. Legacy saved values migrate:
/// yamato -> natural, mio -> bright. Own voice is preparing
/// and cannot be selected yet.
enum AureaVoicePersona: String, CaseIterable {
    case natural
    case bright
    case calm
    case own

    /// Unknown/blank/own values fall back to the default.
    static func normalize(_ raw: String?) -> AureaVoicePersona {
        guard let raw else { return .natural }
        switch raw.trimmingCharacters(in: .whitespaces)
            .lowercased() {
        case "yamato", "natural": return .natural
        case "mio", "bright": return .bright
        case "calm": return .calm
        default: return .natural
        }
    }

    var isSelectable: Bool { self != .own }
    static var selectable: [AureaVoicePersona] {
        allCases.filter(\.isSelectable)
    }

    /// Short display name (no internal id, no state suffix).
    var label: String {
        switch self {
        case .natural: return "自然で人間らしい声"
        case .bright: return "明るい声"
        case .calm: return "落ち着いた声"
        case .own: return "自分の声"
        }
    }

    /// Full display name with the state suffix.
    var detail: String {
        switch self {
        case .natural: return "自然で人間らしい声（既定）"
        case .own: return "自分の声（準備中）"
        case .bright, .calm: return label
        }
    }

    var next: AureaVoicePersona {
        switch self {
        case .natural: return .bright
        case .bright: return .calm
        case .calm, .own: return .natural
        }
    }

    /// Server/device voice profile (2026-12-23 spec). The
    /// on-device TTS fallback uses the same numbers: rate
    /// near normal speed, pitch never pushed up.
    struct Profile: Equatable {
        let speed: Double
        let pitchShift: Double
        let pitchRange: Double
        let sentenceGapMs: Int
        let peakLimit: Double
    }
    var profile: Profile {
        switch self {
        case .natural, .own:
            return Profile(speed: 1.04, pitchShift: -0.06,
                           pitchRange: 0.92, sentenceGapMs: 190,
                           peakLimit: 0.92)
        case .bright:
            return Profile(speed: 1.03, pitchShift: -0.08,
                           pitchRange: 0.92, sentenceGapMs: 175,
                           peakLimit: 0.92)
        case .calm:
            return Profile(speed: 0.99, pitchShift: -0.12,
                           pitchRange: 0.86, sentenceGapMs: 240,
                           peakLimit: 0.92)
        }
    }
    var pitchMultiplier: Float { Float(1 + profile.pitchShift) }
    var rateMultiplier: Float { Float(profile.speed) }

    static let defaultPersona = AureaVoicePersona.natural
    static let spokenName = "オーリア"
    var isDefault: Bool { self == Self.defaultPersona }

    /// Short preview spoken when a voice is selected. The
    /// brand reading is always オーリア.
    static let previewText =
        "こんにちは。オーリアです。今日は、どんなことをしましょうか。"
    var selectedMessage: String { Self.previewText }
}

enum AureaConversationLoop {
    static let maxTurns = 20
    static let maxConsecutiveNoSpeech = 2
    static let relistenDelayMs = 900

    /// Whether to start listening again after a finished run.
    /// Emergency-stop reasons never re-listen. Approval rejection
    /// may (the user can give a different instruction).
    static func shouldRelisten(enabled: Bool, finishedReason: String,
                               emergencyStop: Bool, runActive: Bool,
                               turnsSoFar: Int) -> Bool {
        if !enabled || emergencyStop || runActive { return false }
        if ["emergency_stopped", "stopped_by_user", "stopped",
            "緊急停止しました", "停止しました"].contains(finishedReason) {
            return false
        }
        return turnsSoFar < maxTurns
    }

    static func loopEndedMessage() -> String {
        "聞き取りを終了しました。マイクをタップすると再開します。"
    }

    static func turnCapMessage() -> String {
        "長く話したので一度聞き取りを終了しました。"
            + "マイクをタップすると続けられます。"
    }
}

enum AureaChatHistory {
    static let maxEntries = 30
    // 4000 (2026-12-26): 500 truncated long numbered
    // answers in stored history, so "4くわしく" lost
    // the item it referred to before history was sent.
    static let maxEntryChars = 4000

    struct Entry: Equatable {
        let fromUser: Bool
        let text: String
        /// Real append time (epoch seconds) for entries
        /// written since 2026-12-25; nil for older history,
        /// which therefore shows no time (never invented).
        let sentAt: Double?
        /// Chat-stamp index (2026-12-26, AureaChatStamps)
        /// for a user entry sent as a stamp; the text
        /// stays the stamp word, so search / quote / copy
        /// and the AI context keep working. nil = plain
        /// text bubble (all older history).
        let stampIndex: Int?
        init(fromUser: Bool, text: String,
             sentAt: Double? = nil,
             stampIndex: Int? = nil) {
            self.fromUser = fromUser
            self.text = text
            self.sentAt = sentAt
            self.stampIndex = stampIndex
        }
    }

    static func sanitize(_ entries: [Entry]) -> [Entry] {
        let cleaned = entries.map {
            Entry(fromUser: $0.fromUser,
                  text: String($0.text
                      .trimmingCharacters(in: .whitespacesAndNewlines)
                      .prefix(maxEntryChars)),
                  sentAt: ($0.sentAt?.isFinite == true
                           && ($0.sentAt ?? 0) > 0)
                      ? $0.sentAt : nil,
                  stampIndex: ($0.fromUser
                               && AureaChatStamps
                                   .isValid($0.stampIndex))
                      ? $0.stampIndex : nil)
        }.filter { !$0.text.isEmpty }
        return Array(cleaned.suffix(maxEntries))
    }

    /// One entry per line: "u\t<escaped>" (old),
    /// "u\t<epoch>\t<escaped>" (with a real timestamp) or
    /// "u\t<epoch>\ts<stamp>\t<escaped>" (chat stamp,
    /// 2026-12-26). Escaped text never contains a raw
    /// tab, so the shapes cannot be confused; old
    /// history decodes with sentAt / stampIndex nil.
    static func encode(_ entries: [Entry]) -> String {
        sanitize(entries).map { entry in
            let who = entry.fromUser ? "u" : "a"
            if let stamp = entry.stampIndex {
                return who
                    + "\t\(Int(entry.sentAt ?? 0))"
                    + "\ts\(stamp)\t" + escape(entry.text)
            }
            if let sentAt = entry.sentAt {
                return who + "\t\(Int(sentAt))\t"
                    + escape(entry.text)
            }
            return who + "\t" + escape(entry.text)
        }.joined(separator: "\n")
    }

    static func decode(_ raw: String?) -> [Entry] {
        guard let raw, !raw.trimmingCharacters(
            in: .whitespacesAndNewlines).isEmpty else { return [] }
        let entries: [Entry] = raw.split(separator: "\n").compactMap { line in
            let parts = line.split(
                separator: "\t",
                omittingEmptySubsequences: false)
                .map(String.init)
            guard parts.count >= 2,
                  parts[0] == "u" || parts[0] == "a"
            else { return nil }
            if parts.count >= 4, parts[2].hasPrefix("s"),
               let stamp = Int(parts[2].dropFirst()),
               AureaChatStamps.isValid(stamp) {
                let epoch = Double(parts[1]) ?? 0
                return Entry(
                    fromUser: parts[0] == "u",
                    text: unescape(
                        parts.dropFirst(3)
                            .joined(separator: "\t")),
                    sentAt: epoch > 0 ? epoch : nil,
                    stampIndex: stamp)
            }
            if parts.count >= 3, let epoch = Double(parts[1]),
               epoch > 0 {
                return Entry(
                    fromUser: parts[0] == "u",
                    text: unescape(
                        parts.dropFirst(2)
                            .joined(separator: "\t")),
                    sentAt: epoch)
            }
            return Entry(fromUser: parts[0] == "u",
                         text: unescape(
                            parts.dropFirst()
                                .joined(separator: "\t")))
        }
        return sanitize(entries)
    }

    static func append(_ entries: [Entry], _ entry: Entry) -> [Entry] {
        // Build 31 duplicate guard: the same assistant reply
        // appended twice in a row (no user entry between) is one
        // bubble, not two. A repeated reply after a new user
        // message, and repeated user messages, are kept.
        let current = sanitize(entries)
        // Build 47: a retry may re-append the same reply
        // with different spacing / trailing punctuation;
        // that is still one bubble. A repeat after a user
        // entry, and repeated user entries, stay kept
        // (build 31 regression rule).
        if let next = sanitize([entry]).first,
           !next.fromUser, let last = current.last,
           !last.fromUser,
           normalizedForDedupe(last.text)
               == normalizedForDedupe(next.text) {
            return current
        }
        return sanitize(entries + [entry])
    }

    static func normalizedForDedupe(_ text: String) -> String {
        var flat = text.split(
            whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
        while let last = flat.last,
              "。．.!！?？".contains(last) {
            flat.removeLast()
        }
        return flat.trimmingCharacters(in: .whitespaces)
    }

    private static func escape(_ s: String) -> String {
        s.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\n", with: "\\n")
            .replacingOccurrences(of: "\r", with: "\\r")
            .replacingOccurrences(of: "\t", with: "\\t")
    }

    private static func unescape(_ s: String) -> String {
        var out = ""
        var index = s.startIndex
        while index < s.endIndex {
            let c = s[index]
            let next = s.index(after: index)
            if c == "\\", next < s.endIndex {
                switch s[next] {
                case "n": out.append("\n"); index = s.index(after: next)
                case "r": out.append("\r"); index = s.index(after: next)
                case "t": out.append("\t"); index = s.index(after: next)
                case "\\": out.append("\\"); index = s.index(after: next)
                default: out.append(c); index = next
                }
            } else {
                out.append(c)
                index = next
            }
        }
        return out
    }
}

enum AureaApprovalSheetInfo {
    /// Matches AureaActionGuard.defaultTTLms (120s): the sheet
    /// countdown and the grant expiry are the same deadline.
    static let timeoutMs: Int64 = 120_000

    static func remainingSeconds(deadlineMs: Int64, nowMs: Int64) -> Int {
        max(0, Int((deadlineMs - nowMs + 999) / 1000))
    }

    static func categoryJapanese(_ category: String) -> String {
        AureaApprovalCategory(rawValue: category)?.japaneseLabel ?? category
    }

    static func message(label: String, category: String,
                        remainingSec: Int) -> String {
        "カテゴリ: \(categoryJapanese(category))\n"
            + "対象: \(label)\n"
            + "承認するとこの操作だけを1回実行します。\n"
            + "残り\(remainingSec)秒で自動的に却下されます。実行しますか？"
    }
}

/// Server approval binding (build 24): the needs_approval reply
/// carries {label, category, x, y, screen_fingerprint}; after the
/// user taps 許可する the client sends it back exactly once as
/// approved_bindings, so the server only honours the approval for
/// that target on that screen (a changed screen re-asks). It is
/// single-transmission and expires with the 120s sheet deadline.
struct AureaApprovalBinding: Equatable {
    let label: String
    let category: String
    let x: Int
    let y: Int
    let screenFingerprint: String
    let issuedAtMs: Int64

    static func parse(_ raw: [String: Any]?, nowMs: Int64)
        -> AureaApprovalBinding? {
        guard let raw,
              let label = raw["label"] as? String, !label.isEmpty,
              let fingerprint = raw["screen_fingerprint"] as? String,
              !fingerprint.isEmpty else { return nil }
        return AureaApprovalBinding(
            label: label,
            category: raw["category"] as? String ?? "",
            x: (raw["x"] as? NSNumber)?.intValue ?? 0,
            y: (raw["y"] as? NSNumber)?.intValue ?? 0,
            screenFingerprint: fingerprint,
            issuedAtMs: nowMs)
    }

    func isFresh(nowMs: Int64) -> Bool {
        nowMs - issuedAtMs < AureaApprovalSheetInfo.timeoutMs
    }

    var payload: [String: Any] {
        ["label": AureaSecretRedactor.redact(label),
         "category": category, "x": x, "y": y,
         "screen_fingerprint": screenFingerprint]
    }
}

enum AureaScreenShareRecovery {
    /// True when a share that was active disappeared without the
    /// user stopping it and without an emergency stop (system
    /// revoke / lock-screen stop). Consent is single-use, so the
    /// only recovery is asking the user to grant again.
    static func needsReconsentNotice(wasActive: Bool, isActive: Bool,
                                     userStopped: Bool,
                                     emergencyStop: Bool) -> Bool {
        wasActive && !isActive && !userStopped && !emergencyStop
    }

    static func noticeMessage() -> String {
        "画面共有が止まりました。もう一度使う場合は、"
            + "「画面共有を始める」から許可してください。"
    }
}

/// Persisted phone-plus preferences (voice, conversation
/// mode, chat history). Defaults: natural voice,
/// conversation mode OFF (explicit opt-in), empty history.
/// Build 64: a legacy saved voice id is migrated in place
/// (yamato -> natural, mio -> bright) on first load.
final class AureaPhonePreferences: ObservableObject {
    static let shared = AureaPhonePreferences()

    @Published private(set) var voicePersona: AureaVoicePersona
    @Published private(set) var conversationMode: Bool
    /// Visible-operation stage speed (2026-12-25,
    /// preparing): display only, default 見える操作.
    @Published private(set) var operationSpeed:
        AureaOperationSpeed
    @Published private(set) var history: [AureaChatHistory.Entry]
    /// Build 40: pinned message (redacted), on-device only.
    @Published private(set) var pinnedText: String?
    /// Build 68: visible memory notes (redacted),
    /// on-device only; replies do not use them yet.
    @Published private(set) var memoryNotes: [String]
    /// Autonomous learning (2026-12-26): procedures with
    /// real success/failure counts + loop board, on-device
    /// only; account sync in preparation.
    @Published private(set) var autoLearnState:
        AureaAutoLearn.State
    /// Build 69: visible work log (redacted),
    /// on-device only; latest memory change undoable.
    @Published private(set) var workLog:
        [AureaWorkLog.Entry]
    /// Build 70: notice inbox (fixed copy only),
    /// on-device; push delivery is still preparing.
    @Published private(set) var notices:
        [AureaNoticeInbox.Entry]
    /// Build 83: /fork branch snapshots of the chat
    /// history (redacted, on-device only).
    @Published private(set) var chatBranches:
        [[AureaChatHistory.Entry]]

    private let defaults: UserDefaults
    private static let personaKey = "aurea.voicePersona"
    private static let conversationKey = "aurea.conversationMode"
    private static let historyKey = "aurea.chatHistory"
    private static let pinKey = "aurea.pinnedText"
    private static let memoryKey = "aurea.memoryNotes"
    private static let autoLearnKey = "aurea.autoLearn"
    private static let workLogKey = "aurea.workLog"
    private static let noticeKey = "aurea.noticeInbox"
    private static let branchKey = "aurea.chatBranches"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let savedVoice = defaults.string(forKey: Self.personaKey)
        let normalizedVoice = AureaVoicePersona.normalize(savedVoice)
        voicePersona = normalizedVoice
        if savedVoice != normalizedVoice.rawValue {
            defaults.set(normalizedVoice.rawValue,
                         forKey: Self.personaKey)
        }
        conversationMode = defaults.object(
            forKey: Self.conversationKey) as? Bool == true
        operationSpeed = AureaOperationSpeed.normalize(
            defaults.string(
                forKey: AureaOperationSpeed.defaultsKey))
        history = AureaChatHistory.decode(
            defaults.string(forKey: Self.historyKey))
        let pin = defaults.string(forKey: Self.pinKey)
        pinnedText = (pin?.isEmpty == false) ? pin : nil
        memoryNotes = AureaMemoryNotes.decode(
            defaults.string(forKey: Self.memoryKey))
        autoLearnState = AureaAutoLearn.decode(
            defaults.string(forKey: Self.autoLearnKey))
        workLog = AureaWorkLog.decode(
            defaults.string(forKey: Self.workLogKey))
        notices = AureaNoticeInbox.decode(
            defaults.string(forKey: Self.noticeKey))
        chatBranches = AureaChatBranch.decodeBranches(
            defaults.string(forKey: Self.branchKey))
    }

    private func recordWork(kind: String,
                            detail: String,
                            payload: String = "") {
        workLog = AureaWorkLog.recording(
            workLog,
            AureaWorkLog.entry(
                kind: kind, detail: detail,
                payload: payload,
                at: Date().timeIntervalSince1970))
        defaults.set(AureaWorkLog.encode(workLog),
                     forKey: Self.workLogKey)
    }

    /// Undo the latest entry when it is a memory
    /// change. Returns false (and changes nothing)
    /// otherwise. Undo itself is logged, not undoable.
    @discardableResult
    func undoLastWork() -> Bool {
        guard let last = workLog.last,
              AureaWorkLog.canUndo(last),
              let restored = AureaWorkLog.notesAfterUndo(
                  last, notes: memoryNotes)
        else { return false }
        memoryNotes = restored
        defaults.set(AureaMemoryNotes.encode(memoryNotes),
                     forKey: Self.memoryKey)
        recordWork(kind: "undone",
                   detail: AureaWorkLog.label(last))
        return true
    }

    /// Record a fixed-copy notice; unknown kinds and
    /// consecutive duplicates are ignored.
    func recordNotice(kind: String) {
        guard let new = AureaNoticeInbox.entry(
            kind: kind,
            at: Date().timeIntervalSince1970)
        else { return }
        notices = AureaNoticeInbox.recording(
            notices, new)
        defaults.set(AureaNoticeInbox.encode(notices),
                     forKey: Self.noticeKey)
    }

    func markNoticesRead() {
        notices = AureaNoticeInbox.markingAllRead(
            notices)
        defaults.set(AureaNoticeInbox.encode(notices),
                     forKey: Self.noticeKey)
    }

    func clearNotices() {
        notices = []
        defaults.set(AureaNoticeInbox.encode([]),
                     forKey: Self.noticeKey)
    }

    func clearWorkLog() {
        workLog = []
        defaults.set(AureaWorkLog.encode([]),
                     forKey: Self.workLogKey)
    }

    private func saveAutoLearn() {
        defaults.set(AureaAutoLearn.encode(autoLearnState),
                     forKey: Self.autoLearnKey)
    }

    /// Learn from one user message (outcomes, taught
    /// procedures) and merge explicit facts into
    /// long-term memory. Never consumes the message.
    func captureAutoLearn(_ text: String) {
        autoLearnState = AureaAutoLearn.capture(
            autoLearnState, text: text)
        saveAutoLearn()
        let merged = AureaLongTermMemory.capture(
            notes: memoryNotes, message: text)
        if merged.notes != memoryNotes {
            memoryNotes = merged.notes
            defaults.set(
                AureaMemoryNotes.encode(memoryNotes),
                forKey: Self.memoryKey)
        }
    }

    func teachAutoLearn(_ text: String) {
        autoLearnState = AureaAutoLearn.learnProcedure(
            autoLearnState, title: text)
        saveAutoLearn()
    }

    func removeAutoLearnProc(at index: Int) {
        autoLearnState = AureaAutoLearn.removeProc(
            autoLearnState, index: index)
        saveAutoLearn()
    }

    func addAutoLearnLoop(_ text: String) {
        autoLearnState = AureaAutoLearn.addLoop(
            autoLearnState, title: text)
        saveAutoLearn()
    }

    func advanceAutoLearnLoop(at index: Int) {
        autoLearnState = AureaAutoLearn.advanceLoop(
            autoLearnState, index: index)
        saveAutoLearn()
    }

    func removeAutoLearnLoop(at index: Int) {
        autoLearnState = AureaAutoLearn.removeLoop(
            autoLearnState, index: index)
        saveAutoLearn()
    }

    // Five added sections (2026-12-26, source only):
    // gap queue / operation failures / preferences /
    // habits / SNS reactions. Same on-device store;
    // capture wiring is captureAutoLearn above.
    func addAutoLearnGap(_ question: String,
                         sourceURL: String = "") {
        autoLearnState = AureaAutoLearn.enqueueGap(
            autoLearnState, question: question,
            sourceURL: sourceURL)
        saveAutoLearn()
    }

    func markAutoLearnGapLearned(at index: Int,
                                 sourceURL: String = "") {
        autoLearnState = AureaAutoLearn.markGapLearned(
            autoLearnState, index: index,
            sourceURL: sourceURL)
        saveAutoLearn()
    }

    func removeAutoLearnGap(at index: Int) {
        autoLearnState = AureaAutoLearn.removeGap(
            autoLearnState, index: index)
        saveAutoLearn()
    }

    func clearAutoLearnGaps() {
        autoLearnState = AureaAutoLearn.clearGaps(
            autoLearnState)
        saveAutoLearn()
    }

    func addAutoLearnOpFail(app: String, reason: String,
                            fix: String = "") {
        autoLearnState = AureaAutoLearn.recordOpFailure(
            autoLearnState, app: app, reason: reason,
            fix: fix)
        saveAutoLearn()
    }

    func removeAutoLearnOpFail(at index: Int) {
        autoLearnState = AureaAutoLearn.removeOpFail(
            autoLearnState, index: index)
        saveAutoLearn()
    }

    func clearAutoLearnOpFails() {
        autoLearnState = AureaAutoLearn.clearOpFails(
            autoLearnState)
        saveAutoLearn()
    }

    func removeAutoLearnPref(at index: Int) {
        autoLearnState = AureaAutoLearn.removePref(
            autoLearnState, index: index)
        saveAutoLearn()
    }

    func removeAutoLearnWorkType(at index: Int) {
        autoLearnState = AureaAutoLearn.removeWorkType(
            autoLearnState, index: index)
        saveAutoLearn()
    }

    func clearAutoLearnPrefs() {
        autoLearnState = AureaAutoLearn.clearPrefs(
            autoLearnState)
        saveAutoLearn()
    }

    func removeAutoLearnHabit(at index: Int) {
        autoLearnState = AureaAutoLearn.removeHabit(
            autoLearnState, index: index)
        saveAutoLearn()
    }

    func clearAutoLearnHabits() {
        autoLearnState = AureaAutoLearn.clearHabits(
            autoLearnState)
        saveAutoLearn()
    }

    func addAutoLearnSnsPost(title: String, likes: Int,
                             views: Int, bookmarks: Int) {
        autoLearnState = AureaAutoLearn.recordSnsPost(
            autoLearnState, title: title, likes: likes,
            views: views, bookmarks: bookmarks)
        saveAutoLearn()
    }

    func removeAutoLearnSnsPost(at index: Int) {
        autoLearnState = AureaAutoLearn.removeSnsPost(
            autoLearnState, index: index)
        saveAutoLearn()
    }

    func clearAutoLearnSnsPosts() {
        autoLearnState = AureaAutoLearn.clearSnsPosts(
            autoLearnState)
        saveAutoLearn()
    }

    func addMemoryNote(_ text: String) {
        let before = memoryNotes
        memoryNotes = AureaMemoryNotes.adding(
            memoryNotes, text)
        defaults.set(AureaMemoryNotes.encode(memoryNotes),
                     forKey: Self.memoryKey)
        if memoryNotes != before,
           let added = memoryNotes.last {
            recordWork(kind: "memoryAdded",
                       detail: added)
        }
    }

    func removeMemoryNote(at index: Int) {
        guard memoryNotes.indices.contains(index)
        else { return }
        let removed = memoryNotes[index]
        memoryNotes = AureaMemoryNotes.removing(
            memoryNotes, at: index)
        defaults.set(AureaMemoryNotes.encode(memoryNotes),
                     forKey: Self.memoryKey)
        recordWork(kind: "memoryRemoved",
                   detail: removed)
    }

    func clearMemoryNotes() {
        guard !memoryNotes.isEmpty else { return }
        let snapshot = AureaMemoryNotes.encode(
            memoryNotes)
        let count = memoryNotes.count
        memoryNotes = []
        defaults.set(AureaMemoryNotes.encode([]),
                     forKey: Self.memoryKey)
        recordWork(kind: "memoryCleared",
                   detail: String(count),
                   payload: snapshot)
    }

    func setPinnedText(_ text: String?) {
        let before = pinnedText
        pinnedText = text.map { AureaChatPin.pinnedText($0) }
        defaults.set(pinnedText ?? "", forKey: Self.pinKey)
        if pinnedText != before {
            if let pinnedText {
                recordWork(kind: "pinSet",
                           detail: pinnedText)
            } else {
                recordWork(kind: "pinCleared",
                           detail: "")
            }
        }
    }

    func setVoicePersona(_ persona: AureaVoicePersona) {
        // Own voice is preparing: never selectable yet.
        guard persona.isSelectable else { return }
        voicePersona = persona
        defaults.set(persona.rawValue, forKey: Self.personaKey)
    }

    func cycleVoicePersona() {
        setVoicePersona(voicePersona.next)
    }

    func setConversationMode(_ on: Bool) {
        conversationMode = on
        defaults.set(on, forKey: Self.conversationKey)
    }

    func setOperationSpeed(_ speed: AureaOperationSpeed) {
        operationSpeed = speed
        defaults.set(speed.rawValue,
                     forKey: AureaOperationSpeed.defaultsKey)
    }

    /// History is redacted before it is stored, exactly like the
    /// on-screen log sink.
    func appendHistory(fromUser: Bool, text: String,
                       stampIndex: Int? = nil) {
        history = AureaChatHistory.append(
            history,
            AureaChatHistory.Entry(
                fromUser: fromUser,
                text: AureaSecretRedactor.redact(text),
                sentAt: Date().timeIntervalSince1970,
                stampIndex: stampIndex))
        defaults.set(AureaChatHistory.encode(history),
                     forKey: Self.historyKey)
    }

    func clearHistory() {
        history = []
        chatBranches = []
        defaults.set("", forKey: Self.historyKey)
        defaults.set("", forKey: Self.branchKey)
    }

    /// Build 83 /fork: snapshot the current history as
    /// a branch (on-device only) and keep chatting from
    /// here. Returns the stored branch count.
    @discardableResult
    func forkHistory() -> Int {
        chatBranches = AureaChatBranch.fork(
            history: history, branches: chatBranches)
        defaults.set(
            AureaChatBranch.encodeBranches(chatBranches),
            forKey: Self.branchKey)
        return chatBranches.count
    }

    /// Build 83 /rewind: restore the newest branch
    /// snapshot, or drop the last exchange when there
    /// is no branch. History and branches persist
    /// together so a relaunch keeps the same state.
    @discardableResult
    func rewindHistory() -> AureaChatBranch.RewindResult {
        let outcome = AureaChatBranch.rewind(
            history: history, branches: chatBranches)
        history = outcome.history
        chatBranches = outcome.branches
        defaults.set(AureaChatHistory.encode(history),
                     forKey: Self.historyKey)
        defaults.set(
            AureaChatBranch.encodeBranches(chatBranches),
            forKey: Self.branchKey)
        return outcome.result
    }
}
