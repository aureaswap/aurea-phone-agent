// Tests for AureaPreparingHub (2026-12-25): in-app
// entrance + approval gate for preparing receivers.
import Foundation

expectEqual(AureaPreparingHub.items.count, 41)
expectEqual(Set(AureaPreparingHub.items.map(\.id)).count, 41)
expect(AureaPreparingHub.item("useful_tools") == nil)
expect(AureaPreparingHub.items.allSatisfy(\.preparing))
expect(AureaPreparingHub.items.allSatisfy {
    $0.statusEndpoint.hasPrefix("/api/")
})
expectEqual(AureaPreparingHub.gate(
    signedIn: true, consent: true,
    perActionApproved: true, emergencyStopped: true),
    .blockedEmergencyStop)
expectEqual(AureaPreparingHub.gate(
    signedIn: false, consent: true,
    perActionApproved: true, emergencyStopped: false),
    .blockedNotSignedIn)
expectEqual(AureaPreparingHub.gate(
    signedIn: true, consent: false,
    perActionApproved: true, emergencyStopped: false),
    .blockedNoConsent)
expectEqual(AureaPreparingHub.gate(
    signedIn: true, consent: true,
    perActionApproved: false, emergencyStopped: false),
    .blockedNoApproval)
expectEqual(AureaPreparingHub.gate(
    signedIn: true, consent: true,
    perActionApproved: true, emergencyStopped: false),
    .readyPreparing)
expect(AureaPreparingHub.gateNotice(.readyPreparing)
    .contains("準備中"))
let hubItem = AureaPreparingHub.item("screen_share")!
expect(AureaPreparingHub.statusLine(
    hubItem, receiverConnected: true)
    .contains("受け皿接続済み"))
expect(AureaPreparingHub.statusLine(
    hubItem, receiverConnected: nil)
    .contains("状態未確認"))
expect(AureaPreparingHub.approvalSummary(
    hubItem, detail: String(repeating: "あ", count: 300))
    .count < 160)
