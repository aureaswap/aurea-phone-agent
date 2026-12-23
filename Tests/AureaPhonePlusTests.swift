import Foundation

// AUREA Dive build 23 phone-plus logic: voice persona, conversation
// loop, chat history codec, approval countdown, share recovery.
// Mirrors the Android v26 PhonePlusTest cases.

typealias Persona = AureaVoicePersona
typealias Loop = AureaConversationLoop
typealias History = AureaChatHistory

// Build 64 voice: natural default, bright/calm selectable,
// own preparing; legacy yamato/mio migrate; unknown falls back.
expectEqual(Persona.normalize(nil), .natural)
expectEqual(Persona.normalize(""), .natural)
expectEqual(Persona.normalize("unknown"), .natural)
expectEqual(Persona.normalize("yamato"), .natural)
expectEqual(Persona.normalize(" MIO "), .bright)
expectEqual(Persona.normalize("calm"), .calm)
expectEqual(Persona.normalize("own"), .natural)
expectEqual(Persona.natural.next, .bright)
expectEqual(Persona.bright.next, .calm)
expectEqual(Persona.calm.next, .natural)
expectEqual(Persona.allCases.map(\.detail),
            ["自然で人間らしい声（既定）", "明るい声",
             "落ち着いた声", "自分の声（準備中）"])
expect(!Persona.own.isSelectable)
expectEqual(Persona.selectable, [.natural, .bright, .calm])
for persona in Persona.allCases {
    expect(!persona.detail.contains("yamato"))
    expect(!persona.detail.contains("mio"))
    expectEqual(persona.selectedMessage,
        "こんにちは。オーリアです。今日は、どんなことをしましょうか。")
    expect(!persona.selectedMessage.contains("あうれあ"))
}
// Profile numbers from the 2026-12-23 spec.
expectEqual(Persona.natural.profile.speed, 1.04)
expectEqual(Persona.natural.profile.pitchShift, -0.06)
expectEqual(Persona.natural.profile.pitchRange, 0.92)
expectEqual(Persona.natural.profile.sentenceGapMs, 190)
expectEqual(Persona.bright.profile.speed, 1.03)
expectEqual(Persona.bright.profile.pitchShift, -0.08)
expectEqual(Persona.bright.profile.sentenceGapMs, 175)
expectEqual(Persona.calm.profile.speed, 0.99)
expectEqual(Persona.calm.profile.pitchShift, -0.12)
expectEqual(Persona.calm.profile.pitchRange, 0.86)
expectEqual(Persona.calm.profile.sentenceGapMs, 240)
for persona in Persona.selectable {
    expectEqual(persona.profile.peakLimit, 0.92)
    expect(persona.pitchMultiplier <= 1.0)
    expect(persona.rateMultiplier > 0.9
           && persona.rateMultiplier < 1.1)
}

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
expectEqual(prefs.voicePersona, .natural)
expect(!prefs.conversationMode)
expectEqual(prefs.history, [])
prefs.cycleVoicePersona()
prefs.setVoicePersona(.own)
expectEqual(prefs.voicePersona, .bright)
prefs.setConversationMode(true)
prefs.appendHistory(fromUser: true, text: "Bearer abcdefgh12345678 を送って")
let reloaded = AureaPhonePreferences(defaults: defaults)
expectEqual(reloaded.voicePersona, .bright)
expect(reloaded.conversationMode)
expectEqual(reloaded.history.count, 1)
expect(!(reloaded.history.first?.text.contains("abcdefgh12345678") ?? true),
       "history stored redacted")
reloaded.clearHistory()
expectEqual(AureaPhonePreferences(defaults: defaults).history, [])
defaults.removePersistentDomain(forName: suite)

// Build 64 migration: legacy saved ids are rewritten in
// place on load (yamato -> natural, mio -> bright).
for (legacy, migrated) in [("yamato", Persona.natural),
                           ("mio", Persona.bright)] {
    let migSuite = "aurea-voice-mig-\(UUID().uuidString)"
    let migDefaults = UserDefaults(suiteName: migSuite)!
    migDefaults.set(legacy, forKey: "aurea.voicePersona")
    let migPrefs = AureaPhonePreferences(defaults: migDefaults)
    expectEqual(migPrefs.voicePersona, migrated)
    expectEqual(migDefaults.string(forKey: "aurea.voicePersona"),
                migrated.rawValue)
    migDefaults.removePersistentDomain(forName: migSuite)
}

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

// Build 64 voice copy (natural default, オーリア fixed,
// internal ids never in display names)
expectEqual(AureaVoicePersona.defaultPersona, .natural)
expect(AureaVoicePersona.natural.isDefault)
expect(!AureaVoicePersona.bright.isDefault)
expectEqual(AureaVoicePersona.natural.detail,
            "自然で人間らしい声（既定）")
expectEqual(AureaVoicePersona.own.detail, "自分の声（準備中）")
expect(AureaVoicePersona.bright.selectedMessage
    .contains("オーリア"))
expect(!AureaVoicePersona.bright.selectedMessage
    .contains("あうれあ"))
expectEqual(AureaVoicePersona.normalize(nil), .natural)
expectEqual(AureaVoicePersona.normalize(" MIO "), .bright)

finish("AureaPhonePlusTests")
