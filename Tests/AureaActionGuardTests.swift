import Foundation

// AUREA action-safety layer: approval binding, preflight match,
// unknown-outcome ledger, evidence-gated completion, redaction.
// Mirrors the Android ActionGuardTest cases.

typealias Guard = AureaActionGuard

func el(_ label: String, _ x: Int, _ y: Int, _ kind: String = "button")
    -> Guard.Element {
    Guard.Element(label: label, x: x, y: y, kind: kind)
}

let screenA = [el("送信", 500, 1800), el("メモ", 200, 400)]
let screenB = [el("送信", 500, 1800), el("設定", 200, 400)]
let hashA = Guard.screenHash(screenA)

// 1. Approval binding
let spec = Guard.Spec(kind: "tap", label: "送信", x: 500, y: 1800)
let grant = Guard.Grant(spec: spec, screenHash: hashA, issuedAtMs: 1_000)
expect(grant.isValid(for: spec, currentScreenHash: hashA, nowMs: 2_000))
expect(!grant.isValid(
    for: Guard.Spec(kind: "tap", label: "削除", x: 500, y: 1800),
    currentScreenHash: hashA, nowMs: 2_000), "different target")
expect(!grant.isValid(
    for: Guard.Spec(kind: "tap", label: "送信", x: 100, y: 100),
    currentScreenHash: hashA, nowMs: 2_000), "different coordinates")
expect(!grant.isValid(
    for: Guard.Spec(kind: "type", label: "送信", x: 500, y: 1800,
                    text: "hi"),
    currentScreenHash: hashA, nowMs: 2_000), "different kind/text")
expect(!grant.isValid(for: spec,
                      currentScreenHash: Guard.screenHash(screenB),
                      nowMs: 2_000), "screen changed expires approval")
expect(grant.consume(for: spec, currentScreenHash: hashA, nowMs: 2_000))
expect(!grant.consume(for: spec, currentScreenHash: hashA, nowMs: 2_000),
       "single use")
let stale = Guard.Grant(spec: spec, screenHash: hashA, issuedAtMs: 0)
expect(!stale.isValid(for: spec, currentScreenHash: hashA,
                      nowMs: Guard.defaultTTLms + 1), "expired")

// Spec hash covers text without storing it in the hash.
let typedA = Guard.Spec(kind: "type", label: "メモ", x: 1, y: 2, text: "hello")
let typedB = Guard.Spec(kind: "type", label: "メモ", x: 1, y: 2, text: "hello!")
expect(typedA.hash != typedB.hash)
expectEqual(typedA.hash.count, 64)

// Screen hash ignores volatile labels only.
let withClock = screenA + [el("12:34", 100, 50, "text"),
                           el("85%", 900, 50, "text")]
expectEqual(Guard.screenHash(screenA), Guard.screenHash(withClock))
expect(Guard.screenHash(screenA) != Guard.screenHash(screenB))
expect(Guard.screenHash(screenA)
    != Guard.screenHash([el("送信", 500, 900), el("メモ", 200, 400)]),
    "moved target changes screen")

// 2. Preflight
expectEqual(Guard.preflight(spec: spec, observedScreenHash: hashA,
                            fresh: screenA), .ok)
expectEqual(Guard.preflight(spec: spec, observedScreenHash: hashA,
                            fresh: [el("メモ", 200, 400)]), .targetMissing)
expectEqual(Guard.preflight(spec: spec, observedScreenHash: hashA,
                            fresh: [el("送信", 500, 600)]), .targetMoved)
expectEqual(Guard.preflight(
    spec: Guard.Spec(kind: "tap", label: "送信"),
    observedScreenHash: hashA,
    fresh: [el("送信", 100, 100), el("送信", 500, 1800)]), .ambiguous)
let coordOnly = Guard.Spec(kind: "tap", label: "", x: 500, y: 1800)
expectEqual(Guard.preflight(spec: coordOnly, observedScreenHash: hashA,
                            fresh: screenA), .ok)
expectEqual(Guard.preflight(spec: coordOnly, observedScreenHash: hashA,
                            fresh: screenB), .screenChanged)
expectEqual(Guard.preflight(
    spec: Guard.Spec(kind: "swipe", label: ""),
    observedScreenHash: "any", fresh: []), .ok)

// 3. Ledger: unknown outcomes never auto-retry.
let ledger = Guard.Ledger()
expect(ledger.begin("k1"))
expect(!ledger.begin("k1"), "in flight")
ledger.markUnknown("k1")
expect(!ledger.canRetry("k1"))
expect(!ledger.begin("k1"), "no blind retry after unknown")
expectEqual(ledger.reconcile("k1", effectObserved: false), .unknown)
expect(!ledger.begin("k1"))
expectEqual(ledger.reconcile("k1", effectObserved: nil), .unknown)
expectEqual(ledger.reconcile("k1", effectObserved: true), .succeeded)
expect(!ledger.begin("k1"), "succeeded never repeats")

let ledger2 = Guard.Ledger()
expect(ledger2.begin("k2"))
ledger2.markFailedKnown("k2")
expect(ledger2.canRetry("k2"))
expect(ledger2.begin("k2"))
expectEqual(ledger2.attempts("k2"), 2)
ledger2.markSucceeded("k2")
expect(!ledger2.begin("k2"))

expectEqual(Guard.idempotencyKey(intent: "run1", stepIndex: 3, spec: spec),
            Guard.idempotencyKey(intent: "run1", stepIndex: 3, spec: spec))
expect(Guard.idempotencyKey(intent: "run1", stepIndex: 3, spec: spec)
    != Guard.idempotencyKey(intent: "run1", stepIndex: 4, spec: spec))
expect(Guard.idempotencyKey(intent: "run1", stepIndex: 3, spec: spec)
    != Guard.idempotencyKey(intent: "run2", stepIndex: 3, spec: spec))

// Approval registry: single-use token bound to spec + screen.
let registry = AureaApprovalRegistry()
let token = registry.issue(
    Guard.Grant(spec: spec, screenHash: hashA, issuedAtMs: 1_000))
expect(!registry.consume(
    token: token,
    spec: Guard.Spec(kind: "tap", label: "削除", x: 500, y: 1800),
    currentScreenHash: hashA, nowMs: 2_000), "token bound to action")
expect(!registry.consume(token: token, spec: spec,
                         currentScreenHash: Guard.screenHash(screenB),
                         nowMs: 2_000), "token bound to screen")
expect(registry.consume(token: token, spec: spec,
                        currentScreenHash: hashA, nowMs: 2_000))
expect(!registry.consume(token: token, spec: spec,
                         currentScreenHash: hashA, nowMs: 2_000),
       "token single use")
expect(!registry.consume(token: "nope", spec: spec,
                         currentScreenHash: hashA, nowMs: 2_000))

// 4. Evidence-gated completion.
let evidence = Guard.EvidenceLog()
expect(!evidence.canComplete(requiredVerified: 0))
expect(!evidence.canComplete(requiredVerified: 1))
evidence.recordObservation(screenHash: hashA, atMs: 1)
expect(evidence.canComplete(requiredVerified: 0))
expect(!evidence.canComplete(requiredVerified: 1))
evidence.recordVerified(actionHash: spec.hash, beforeScreenHash: hashA,
                        afterScreenHash: Guard.screenHash(screenB), atMs: 2)
expect(evidence.canComplete(requiredVerified: 1))
expect(evidence.hasVerified(spec.hash))
expectEqual(evidence.size, 2)

// 5. Secret redaction.
let jwt = "eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxIn0.signaturepart"
let secretLine = "Authorization: Bearer \(jwt) api_key=abc123secret "
    + "password=hunter2 sk-1234567890abcdefghij"
let redacted = AureaSecretRedactor.redact(secretLine)
expect(!redacted.contains(jwt), "jwt scrubbed")
expect(!redacted.contains("abc123secret"))
expect(!redacted.contains("hunter2"))
expect(!redacted.contains("sk-1234567890abcdefghij"))
expect(AureaSecretRedactor.containsSecret(secretLine))
let normal = "step 3: verdict=ok kind=tap label=送信 sig=ab12cd34"
expectEqual(AureaSecretRedactor.redact(normal), normal)
expect(!AureaSecretRedactor.containsSecret(normal))

finish("AureaActionGuardTests")
