// Tests for AureaVisibleOperation (2026-12-25). Same
// expect style as Tests/AureaChatUxTests.swift; run via
// Scripts/test.sh on a Mac.
import Foundation

// Speed: visible is the default, unknown values fall back
expectEqual(AureaOperationSpeed.normalize(nil), .visible)
expectEqual(AureaOperationSpeed.normalize(""), .visible)
expectEqual(AureaOperationSpeed.normalize("turbo"), .visible)
expectEqual(AureaOperationSpeed.normalize("fast"), .fast)
expectEqual(AureaOperationSpeed.normalize("visible"), .visible)
expectEqual(AureaOperationSpeed.visible.label, "見える操作")
expectEqual(AureaOperationSpeed.fast.label, "速い操作")
// Visible really is slower on every axis
expect(AureaOperationSpeed.visible.cursorMoveMs
       > AureaOperationSpeed.fast.cursorMoveMs)
expect(AureaOperationSpeed.visible.rippleMs
       > AureaOperationSpeed.fast.rippleMs)
expect(AureaOperationSpeed.visible.typeCharMs
       > AureaOperationSpeed.fast.typeCharMs)
expect(AureaOperationSpeed.visible.holdMs
       > AureaOperationSpeed.fast.holdMs)

// Engine kinds map, unknown kinds show nothing
expectEqual(AureaVisibleAction.kind(forEngineKind: "tap"), .tap)
expectEqual(AureaVisibleAction.kind(forEngineKind: "type"), .type)
expectEqual(AureaVisibleAction.kind(forEngineKind: "swipe"), .swipe)
expectEqual(AureaVisibleAction.kind(forEngineKind: "open"), .open)
expectEqual(AureaVisibleAction.kind(forEngineKind: "home"), .home)
expectEqual(AureaVisibleAction.kind(forEngineKind: "back"), .back)
expect(AureaVisibleAction.kind(forEngineKind: "done") == nil)
expect(AureaVisibleAction.kind(forEngineKind: "stop") == nil)
expect(AureaVisibleAction.kind(forEngineKind: "") == nil)

// Captions name the real target, never invent one
expectEqual(AureaVisibleAction(kind: .look).caption,
            "画面を見ています")
expectEqual(AureaVisibleAction(kind: .tap, label: "送信").caption,
            "「送信」をタップしています")
expectEqual(AureaVisibleAction(kind: .tap).caption,
            "タップしています")
expectEqual(
    AureaVisibleAction(kind: .type, label: "検索").caption,
    "「検索」に文字を打っています")
expectEqual(AureaVisibleAction(kind: .open, label: "メモ").caption,
            "「メモ」を開いています")
expectEqual(
    AureaVisibleAction(kind: .approval, label: "送信").caption,
    "「送信」の承認を待っています")
expectEqual(AureaVisibleAction(kind: .stopped).caption, "止めました")

// Labels/text are one line, capped, secret-redacted
let longLabel = AureaVisibleAction(
    kind: .tap, label: String(repeating: "あ", count: 40))
expectEqual(longLabel.label.count,
            AureaVisibleAction.labelCap + 1) // cap + …
let secret = AureaVisibleAction(
    kind: .type, text: "password=<redacted>")
expect(!secret.text.contains("hunter2secret"))
let multiline = AureaVisibleAction(kind: .type, text: "a\nb")
expect(!multiline.text.contains("\n"))

// Coordinates: fractions only, bad data rests at centre
expectEqual(AureaVisibleAction.fraction(points: 201, extent: 402),
            0.5)
expect(AureaVisibleAction.fraction(points: 0, extent: 402) == nil)
expect(AureaVisibleAction.fraction(points: 500, extent: 402) == nil)
expect(AureaVisibleAction.fraction(points: 10, extent: 0) == nil)
let centred = AureaVisibleAction(kind: .tap, x: 2, y: -1)
expectEqual(centred.cursorX, 0.5)
expectEqual(centred.cursorY, 0.5)
let placed = AureaVisibleAction(kind: .tap, x: 0.25, y: 0.75)
expectEqual(placed.cursorX, 0.25)
expectEqual(placed.cursorY, 0.75)
expect(placed.showsRipple)
expect(!AureaVisibleAction(kind: .look).showsRipple)
expect(AureaVisibleAction(kind: .type, text: "テスト").showsTyping)
expect(!AureaVisibleAction(kind: .type).showsTyping)

// Stage visibility: real run only, stop swaps the caption
expect(!AureaVisibleOperation.shouldShow(
    action: nil, running: true, emergencyStopped: false))
expect(AureaVisibleOperation.shouldShow(
    action: placed, running: true, emergencyStopped: false))
expect(!AureaVisibleOperation.shouldShow(
    action: placed, running: false, emergencyStopped: false))
expect(AureaVisibleOperation.shouldShow(
    action: AureaVisibleAction(kind: .approval),
    running: false, emergencyStopped: false))
expect(!AureaVisibleOperation.shouldShow(
    action: placed, running: true, emergencyStopped: true))
expect(AureaVisibleOperation.shouldShow(
    action: AureaVisibleAction(kind: .stopped),
    running: false, emergencyStopped: true))

// Typing reveal: per character, clamped to the line
expectEqual(AureaVisibleOperation.revealedCount(
    text: "テストです", elapsedMs: 0, speed: .visible), 0)
expectEqual(AureaVisibleOperation.revealedCount(
    text: "テストです", elapsedMs: 89, speed: .visible), 0)
expectEqual(AureaVisibleOperation.revealedCount(
    text: "テストです", elapsedMs: 90, speed: .visible), 1)
expectEqual(AureaVisibleOperation.revealedCount(
    text: "テストです", elapsedMs: 100000, speed: .visible), 5)
expectEqual(AureaVisibleOperation.revealedText(
    "テストです", elapsedMs: 180, speed: .visible), "テス")
expectEqual(AureaVisibleOperation.revealedText(
    "テストです", elapsedMs: 36, speed: .fast), "テス")
expectEqual(AureaVisibleOperation.revealedCount(
    text: "", elapsedMs: 1000, speed: .visible), 0)

// Cursor glide: endpoints exact, midpoint eased, clamped
let start = AureaVisibleOperation.cursorPoint(
    fromX: 0.1, fromY: 0.2, toX: 0.9, toY: 0.8, progress: 0)
expectEqual(start.x, 0.1)
expectEqual(start.y, 0.2)
let end = AureaVisibleOperation.cursorPoint(
    fromX: 0.1, fromY: 0.2, toX: 0.9, toY: 0.8, progress: 1)
expectEqual(end.x, 0.9)
expectEqual(end.y, 0.8)
let mid = AureaVisibleOperation.cursorPoint(
    fromX: 0, fromY: 0, toX: 1, toY: 1, progress: 0.5)
expectEqual(mid.x, 0.5)
let clamped = AureaVisibleOperation.cursorPoint(
    fromX: 0, fromY: 0, toX: 1, toY: 1, progress: 5)
expectEqual(clamped.x, 1)
let nanGuard = AureaVisibleOperation.cursorPoint(
    fromX: 0.3, fromY: 0.3, toX: 1, toY: 1, progress: .nan)
expectEqual(nanGuard.x, 0.3)

// Ripple grows and fades out
let rippleStart = AureaVisibleOperation.ripple(progress: 0)
let rippleEnd = AureaVisibleOperation.ripple(progress: 1)
expect(rippleEnd.scale > rippleStart.scale)
expectEqual(rippleEnd.opacity, 0)
expect(rippleStart.opacity > 0)

// Honest copy: iOS limit, board route, mirror wording
for word in ["公開APIがなく", "AssistiveTouch",
             "Bluetoothマウス・キーボード", "画面共有",
             "基板だけでは画面は見えません"] {
    expect(AureaVisibleOperation.iosLimitNote.contains(word))
}
expect(AureaVisibleOperation.stageNote.contains("操作ミラー"))
expect(AureaVisibleOperation.settingsFooter
    .contains("承認・緊急停止"))
expectEqual(AureaVisibleOperation.preparingLabel, "準備中")
