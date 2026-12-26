// Tests for AureaAgentInbox (2026-12-26): session
// states / needs-human extraction and order, one-time
// expiring approval gate, QR pairing validation, relay
// disconnect revoking old approvals. Nothing executes.
import Foundation

expectEqual(AureaAgentInbox.sampleSessions.count, 3)
expect(AureaAgentInbox.sampleSessions.allSatisfy(\.sample))
expect(AureaAgentInbox.note.contains("0件"))
expect(AureaAgentInbox.sampleLabel.contains("サンプル"))
expect(AureaAgentInbox.cameraNote.contains("準備中"))
expect(AureaAgentInbox.sampleFingerprintLabel
    .contains("サンプル"))
expectEqual(AureaAgentInbox.labels.count, 16)
expect(AureaAgentInbox.labels.values.allSatisfy {
    $0.count == 6
})
expectEqual(AureaAgentInbox.Status.allCases.count, 5)
expectEqual(AureaAgentInbox.Status.running.label, "実行中")
expectEqual(AureaAgentInbox.Status.waitingInput.label,
            "入力待ち")
expectEqual(AureaAgentInbox.Status.waitingApproval.label,
            "承認待ち")
expectEqual(AureaAgentInbox.Status.done.label, "完了")
expectEqual(AureaAgentInbox.Status.failed.label, "失敗")

// Needs-human extraction and inbox order:
// approval, input, running, failed, done.
func inboxSession(
    _ id: String, _ status: AureaAgentInbox.Status,
    _ updatedAt: Double
) -> AureaAgentInbox.Session {
    AureaAgentInbox.Session(
        id: id, agentName: "テスト", taskTitle: "作業",
        status: status, prompt: "確認", updatedAt: updatedAt,
        sample: true)
}
let mixed = [
    inboxSession("done1", .done, 500),
    inboxSession("run1", .running, 400),
    inboxSession("in_new", .waitingInput, 300),
    inboxSession("fail1", .failed, 450),
    inboxSession("appr1", .waitingApproval, 200),
    inboxSession("in_old", .waitingInput, 100),
]
expectEqual(AureaAgentInbox.sorted(mixed).map(\.id),
            ["appr1", "in_old", "in_new",
             "run1", "fail1", "done1"])
expectEqual(AureaAgentInbox.needsHuman(mixed).map(\.id),
            ["appr1", "in_old", "in_new"])
expectEqual(AureaAgentInbox.needsHuman(
    AureaAgentInbox.sampleSessions).count, 2)
expect(AureaAgentInbox.needsHuman([]).isEmpty)

// Relay state: authority only while connected.
expect(!AureaAgentInbox.RelayState.notConnected.canAct)
expect(!AureaAgentInbox.RelayState.connecting.canAct)
expect(AureaAgentInbox.RelayState.connected.canAct)
expect(!AureaAgentInbox.RelayState.disconnected.canAct)
expectEqual(AureaAgentInbox.RelayState.notConnected.label,
            "未接続")
expectEqual(AureaAgentInbox.RelayState.connecting.label,
            "接続中")
expectEqual(AureaAgentInbox.RelayState.disconnected.label,
            "切断")

// Approval gate: emergency stop denies everything,
// disconnected relay cuts authority, expiry and reuse
// are denied, a ready decision is one-time only.
let req = AureaAgentInbox.ApprovalRequest(
    id: "r1", sessionId: "s1", actionSummary: "実行する",
    issuedAt: 1000, expiresAt: 1600,
    used: false, revoked: false)
func gate(
    _ request: AureaAgentInbox.ApprovalRequest,
    status: AureaAgentInbox.Status = .waitingApproval,
    stopped: Bool = false,
    relay: AureaAgentInbox.RelayState = .connected,
    now: Double = 1200
) -> AureaAgentInbox.ApprovalGate {
    AureaAgentInbox.approvalGate(
        request: request, sessionStatus: status,
        emergencyStopped: stopped, relay: relay, now: now)
}
expectEqual(gate(req, stopped: true),
            .blockedEmergencyStop)
expectEqual(gate(req, relay: .notConnected),
            .blockedRelayDisconnected)
expectEqual(gate(req, relay: .connecting),
            .blockedRelayDisconnected)
expectEqual(gate(req, relay: .disconnected),
            .blockedRelayDisconnected)
expectEqual(gate(req, now: 1600), .blockedExpired)
expectEqual(gate(req, now: 9999), .blockedExpired)
expectEqual(gate(req, status: .running),
            .blockedNotWaiting)
expectEqual(gate(req), .readyPreparing)

let decided = AureaAgentInbox.decide(
    request: req, approve: true,
    sessionStatus: .waitingApproval,
    emergencyStopped: false, relay: .connected, now: 1200)
expectEqual(decided.gate, .readyPreparing)
expect(decided.request.used)
expectEqual(gate(decided.request), .blockedAlreadyUsed)
let decidedAgain = AureaAgentInbox.decide(
    request: decided.request, approve: true,
    sessionStatus: .waitingApproval,
    emergencyStopped: false, relay: .connected, now: 1200)
expectEqual(decidedAgain.gate, .blockedAlreadyUsed)
// Denying also consumes the one-time request.
let denied = AureaAgentInbox.decide(
    request: req, approve: false,
    sessionStatus: .waitingApproval,
    emergencyStopped: false, relay: .connected, now: 1200)
expect(denied.request.used)
// A blocked decision leaves the request untouched.
let blockedDecide = AureaAgentInbox.decide(
    request: req, approve: true,
    sessionStatus: .waitingApproval,
    emergencyStopped: true, relay: .connected, now: 1200)
expectEqual(blockedDecide.gate, .blockedEmergencyStop)
expect(!blockedDecide.request.used)
expect(AureaAgentInbox.approvalNotice(
    .readyPreparing, approve: true).contains("準備中"))

// Disconnect revokes every old approval; even after
// reconnecting it stays revoked.
let revoked = AureaAgentInbox.revokeAllOnDisconnect(
    [req, decided.request])
expect(revoked.allSatisfy(\.revoked))
expectEqual(gate(revoked[0]), .blockedRevoked)

// QR pairing: format, expiry, one-time nonce.
let code = AureaAgentInbox.samplePairingCode(now: 1000)
let payload = AureaAgentInbox.parsePairing(code)!
expectEqual(payload.deviceId, "sample-device")
expectEqual(payload.expiresAt, 1300)
expectEqual(AureaAgentInbox.pairingGate(
    raw: code, usedNonces: [], emergencyStopped: false,
    now: 1200), .readyPreparing)
expectEqual(AureaAgentInbox.pairingGate(
    raw: code, usedNonces: [], emergencyStopped: true,
    now: 1200), .blockedEmergencyStop)
expectEqual(AureaAgentInbox.pairingGate(
    raw: code, usedNonces: [], emergencyStopped: false,
    now: 1300), .expired)
let consumed = AureaAgentInbox.consumePairing(
    raw: code, usedNonces: [], emergencyStopped: false,
    now: 1200)
expectEqual(consumed.gate, .readyPreparing)
expectEqual(AureaAgentInbox.pairingGate(
    raw: code, usedNonces: consumed.usedNonces,
    emergencyStopped: false, now: 1200), .alreadyUsed)
for invalid in [
    "",
    "https://example.com/pair?v=1&id=sample-device"
        + "&exp=1300&nonce=sample-nonce-0001",
    "aurea://pair?v=2&id=sample-device&exp=1300"
        + "&nonce=sample-nonce-0001",
    "aurea://pair?v=1&id=sample-device&exp=1300",
    "aurea://pair?v=1&id=short&exp=1300"
        + "&nonce=sample-nonce-0001",
    "aurea://pair?v=1&id=sample device&exp=1300"
        + "&nonce=sample-nonce-0001",
    "aurea://pair?v=1&id=sample-device&exp=abc"
        + "&nonce=sample-nonce-0001",
    "aurea://pair?v=1&id=sample-device&exp=1300"
        + "&nonce=sample-nonce-0001&extra=1",
    "aurea://pair?v=1&v=1&id=sample-device&exp=1300"
        + "&nonce=sample-nonce-0001",
    // Old Android-only form and short nonce / non-integer
    // exp are rejected on both OSes (canonical form only).
    "aurea-pair:v1:sample-device:1300000:sample-nonce-0001",
    "aurea://pair?v=1&id=sample-device&exp=1300"
        + "&nonce=short",
    "aurea://pair?v=1&id=sample-device&exp=1.3e3"
        + "&nonce=sample-nonce-0001",
] {
    expect(AureaAgentInbox.parsePairing(invalid) == nil,
           invalid)
    expectEqual(AureaAgentInbox.pairingGate(
        raw: invalid, usedNonces: [],
        emergencyStopped: false, now: 1200),
        .invalidFormat)
}
expect(AureaAgentInbox.pairingNotice(.readyPreparing)
    .contains("準備中"))
