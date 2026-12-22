import Foundation

// AUREA Dive build 23 phone-plus logic: voice persona, conversation
// loop, chat history codec, approval countdown, share recovery.
// Mirrors the Android v26 PhonePlusTest cases.

typealias Persona = AureaVoicePersona
typealias Loop = AureaConversationLoop
typealias History = AureaChatHistory

// Voice persona: yamato default, mio selectable, unknown falls back.
expectEqual(Persona.normalize(nil), .yamato)
expectEqual(Persona.normalize(""), .yamato)
expectEqual(Persona.normalize("unknown"), .yamato)
expectEqual(Persona.normalize(" MIO "), .mio)
expectEqual(Persona.yamato.next, .mio)
expectEqual(Persona.mio.next, .yamato)
expect(Persona.mio.pitchMultiplier > Persona.yamato.pitchMultiplier)
expect(Persona.yamato.selectedMessage.contains("オーリア"))
expect(!Persona.yamato.selectedMessage.contains("あうれあ"))

// Conversation loop: never after emergency stop / while running /
// past the turn cap; approval rejection may re-listen.
expect(Loop.shouldRelisten(enabled: true, finishedReason: "done",
                           emergencyStop: false, runActive: false,
                           turnsSoFar: 0))
expect(!Loop.shouldRelisten(enabled: false, finishedReason: "done",
                            emergencyStop: false, runActive: false,
                            turnsSoFar: 0))
expect(!Loop.shouldRelisten(enabled: true,
                            finishedReason: "emergency_stopped",
                            emergencyStop: false, runActive: false,
                            turnsSoFar: 0))
expect(!Loop.shouldRelisten(enabled: true, finishedReason: "done",
                            emergencyStop: true, runActive: false,
                            turnsSoFar: 0))
expect(!Loop.shouldRelisten(enabled: true, finishedReason: "done",
                            emergencyStop: false, runActive: true,
                            turnsSoFar: 0))
expect(!Loop.shouldRelisten(enabled: true, finishedReason: "done",
                            emergencyStop: false, runActive: false,
                            turnsSoFar: Loop.maxTurns))
expect(Loop.shouldRelisten(enabled: true,
                           finishedReason: "approval_rejected",
                           emergencyStop: false, runActive: false,
                           turnsSoFar: 1))

// Chat history codec: round-trip, caps, blanks, malformed lines.
let entries = [
    History.Entry(fromUser: true, text: "メモを開いて"),
    History.Entry(fromUser: false, text: "開きました。\n次は？\tはい\\"),
]
expectEqual(History.decode(History.encode(entries)), entries)
expectEqual(History.decode(nil), [])
expectEqual(History.decode(""), [])
expectEqual(History.decode("x\tbad\nno-tab"), [])
let many = (0..<40).map { History.Entry(fromUser: true, text: "goal \($0)") }
expectEqual(History.sanitize(many).count, History.maxEntries)
expectEqual(History.sanitize(many).first?.text, "goal 10")
let long = History.Entry(fromUser: false,
                         text: String(repeating: "あ", count: 600))
expectEqual(History.sanitize([long]).first?.text.count,
            History.maxEntryChars)
expectEqual(History.sanitize([History.Entry(fromUser: true, text: "  ")]),
            [])

// Approval sheet: 120s deadline, ceil countdown, Japanese category.
expectEqual(AureaApprovalSheetInfo.timeoutMs, 120_000)
expectEqual(AureaApprovalSheetInfo.remainingSeconds(
    deadlineMs: 120_000, nowMs: 0), 120)
expectEqual(AureaApprovalSheetInfo.remainingSeconds(
    deadlineMs: 120_000, nowMs: 119_500), 1)
expectEqual(AureaApprovalSheetInfo.remainingSeconds(
    deadlineMs: 120_000, nowMs: 999_999), 0)
let sheet = AureaApprovalSheetInfo.message(
    label: "送信", category: "send", remainingSec: 42)
expect(sheet.contains("カテゴリ: 送信"))
expect(sheet.contains("この操作だけを1回"))
expect(sheet.contains("残り42秒"))

// Screen-share recovery: only an unrequested disappearance asks.
expect(AureaScreenShareRecovery.needsReconsentNotice(
    wasActive: true, isActive: false, userStopped: false,
    emergencyStop: false))
expect(!AureaScreenShareRecovery.needsReconsentNotice(
    wasActive: true, isActive: false, userStopped: true,
    emergencyStop: false))
expect(!AureaScreenShareRecovery.needsReconsentNotice(
    wasActive: true, isActive: true, userStopped: false,
    emergencyStop: false))
expect(!AureaScreenShareRecovery.needsReconsentNotice(
    wasActive: false, isActive: false, userStopped: false,
    emergencyStop: false))

// Preferences: defaults, persistence, redacted history.
let suite = "aurea-phone-plus-tests-\(UUID().uuidString)"
let defaults = UserDefaults(suiteName: suite)!
let prefs = AureaPhonePreferences(defaults: defaults)
expectEqual(prefs.voicePersona, .yamato)
expect(!prefs.conversationMode)
expectEqual(prefs.history, [])
prefs.cycleVoicePersona()
prefs.setConversationMode(true)
prefs.appendHistory(fromUser: true, text: "Bearer abcdefgh12345678 を送って")
let reloaded = AureaPhonePreferences(defaults: defaults)
expectEqual(reloaded.voicePersona, .mio)
expect(reloaded.conversationMode)
expectEqual(reloaded.history.count, 1)
expect(!(reloaded.history.first?.text.contains("abcdefgh12345678") ?? true),
       "history stored redacted")
reloaded.clearHistory()
expectEqual(AureaPhonePreferences(defaults: defaults).history, [])
defaults.removePersistentDomain(forName: suite)

// Build 24 approval binding: parse, freshness, payload shape.
let binding = AureaApprovalBinding.parse(
    ["label": "送信", "category": "send", "x": NSNumber(value: 200),
     "y": NSNumber(value: 700), "screen_fingerprint": "abc12345"],
    nowMs: 1_000)
expect(binding != nil)
expectEqual(binding?.label, "送信")
expectEqual(binding?.x, 200)
expect(binding?.isFresh(nowMs: 1_000 + 119_999) == true)
expect(binding?.isFresh(nowMs: 1_000 + 120_000) == false)
expectEqual(binding?.payload["screen_fingerprint"] as? String, "abc12345")
expect(AureaApprovalBinding.parse(nil, nowMs: 0) == nil)
expect(AureaApprovalBinding.parse(["label": "送信"], nowMs: 0) == nil)
expect(AureaApprovalBinding.parse(
    ["label": "", "screen_fingerprint": "x"], nowMs: 0) == nil)

// Build 31 duplicate guard: same assistant reply appended twice
// in a row stays one entry; a repeat after a user message and
// repeated user messages are kept.
let replyEntry = History.Entry(fromUser: false, text: "元気だよ")
let once = History.append([], replyEntry)
expectEqual(History.append(once, replyEntry), once)
let asked = History.append(once, History.Entry(fromUser: true, text: "もう一度"))
expectEqual(History.append(asked, replyEntry).count, 3)
let userTwice = History.append(
    History.append([], History.Entry(fromUser: true, text: "あ")),
    History.Entry(fromUser: true, text: "あ"))
expectEqual(userTwice.count, 2)
let otherReply = History.append(once, History.Entry(fromUser: false, text: "別の返信"))
expectEqual(otherReply.count, 2)

// Build 47: retry re-append with spacing/punctuation
// differences is still one bubble; build 31 rules hold.
let spaced = History.append(once, History.Entry(
    fromUser: false, text: "元気だよ。"))
expectEqual(spaced, once)
let spaced2 = History.append(once, History.Entry(
    fromUser: false, text: " 元気だよ "))
expectEqual(spaced2, once)
expectEqual(History.normalizedForDedupe("やあ 。"), "やあ")
expectEqual(History.append(asked, replyEntry).count, 3)
expectEqual(userTwice.count, 2)

// Build 55 voice picker copy (yamato default, オーリア fixed)
expectEqual(AureaVoicePersona.defaultPersona, .yamato)
expect(AureaVoicePersona.yamato.isDefault)
expect(!AureaVoicePersona.mio.isDefault)
expect(AureaVoicePersona.yamato.detail.contains("既定"))
expect(AureaVoicePersona.mio.selectedMessage.contains("オーリア"))
expect(!AureaVoicePersona.mio.selectedMessage.contains("あうれあ"))
expectEqual(AureaVoicePersona.normalize(nil), .yamato)
expectEqual(AureaVoicePersona.normalize(" MIO "), .mio)

finish("AureaPhonePlusTests")
