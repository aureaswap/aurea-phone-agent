// Tests for AureaScreenGuide: numbered pins from
// on-device OCR elements, fail-closed grounding,
// approval / secret / emergency-stop gates, reply
// highlight. Dummy data only; guidance never taps.
import Foundation

func element(_ label: String, _ x: Double, _ y: Double)
    -> AureaScreenGuide.Element {
    .init(label: label, x: x, y: y,
          width: 0.3, height: 0.05)
}

let screen = [
    element("設定", 0.1, 0.1),
    element("Wi-Fi", 0.1, 0.2),
    element("送信する", 0.6, 0.8),
    element("パスワード", 0.1, 0.4),
    element("", 0.1, 0.5),
    element("設定", 0.1, 0.1),
]
let pins = AureaScreenGuide.pins(from: screen)
// Secret-labelled, empty and duplicate elements get
// no pin; reading order is top to bottom.
expectEqual(pins.map { $0.element.label },
            ["設定", "Wi-Fi", "送信する"])
expectEqual(pins.map { $0.number }, [1, 2, 3])
expect(pins[2].needsApproval)
expect(!pins[0].needsApproval)

// Grounding: exact, unique partial, ambiguous and
// missing all fail closed without guessing.
expectEqual(AureaScreenGuide.ground(
    target: "設定", pins: pins).pin?.number, 1)
expectEqual(AureaScreenGuide.ground(
    target: "Wi", pins: pins).pin?.number, 2)
expect(AureaScreenGuide.ground(
    target: "無い場所", pins: pins).pin == nil)
let duplicated = AureaScreenGuide.pins(from: [
    element("次へ", 0.1, 0.1),
    element("次へ", 0.1, 0.8),
])
let ambiguous = AureaScreenGuide.guide(
    target: "次へ", pins: duplicated,
    secretScreen: false, emergencyStopped: false)
expectEqual(ambiguous.kind, .ambiguous)
expect(ambiguous.pin == nil)
expectEqual(ambiguous.choices.count, 2)

// Guidance kinds: safe pin, approval, secret,
// emergency stop, not found.
let safe = AureaScreenGuide.guide(
    target: "設定", pins: pins,
    secretScreen: false, emergencyStopped: false)
expectEqual(safe.kind, .pin)
expect(safe.message.contains("あなたが押してください"))
expect(!safe.choices.isEmpty)
let approval = AureaScreenGuide.guide(
    target: "送信する", pins: pins,
    secretScreen: false, emergencyStopped: false)
expectEqual(approval.kind, .approvalNeeded)
expect(approval.message.contains("声では承認できません"))
let secret = AureaScreenGuide.guide(
    target: "設定", pins: pins,
    secretScreen: true, emergencyStopped: false)
expectEqual(secret.kind, .secretBlocked)
expect(secret.pin == nil && secret.choices.isEmpty)
let stopped = AureaScreenGuide.guide(
    target: "設定", pins: pins,
    secretScreen: false, emergencyStopped: true)
expectEqual(stopped.kind, .emergencyBlocked)
expect(stopped.pin == nil)
expectEqual(AureaScreenGuide.guide(
    target: "無い場所", pins: pins,
    secretScreen: false,
    emergencyStopped: false).kind, .notFound)

// Classify mirrors operation_core: credentials
// blocked, irreversible actions need approval.
expectEqual(AureaScreenGuide.classify("パスワード"),
            .blocked)
expectEqual(AureaScreenGuide.classify("購入する"),
            .approval)
expectEqual(AureaScreenGuide.classify("Delete"),
            .approval)
expectEqual(AureaScreenGuide.classify("設定"), .safe)

// Reply highlight circles only a place the reply
// names in quotes and that grounds uniquely.
expectEqual(AureaScreenGuide.highlight(
    reply: "まず「設定」を押してください",
    pins: pins)?.number, 1)
expect(AureaScreenGuide.highlight(
    reply: "設定を押してください", pins: pins) == nil)
expect(AureaScreenGuide.highlight(
    reply: "「無い場所」を押してください",
    pins: pins) == nil)

// Pin count is bounded.
let many = (0..<50).map {
    element("項目\($0)", 0.1, Double($0) / 100.0)
}
expect(AureaScreenGuide.pins(from: many).count
    <= AureaScreenGuide.maxPins)

finish("AureaScreenGuideTests")
