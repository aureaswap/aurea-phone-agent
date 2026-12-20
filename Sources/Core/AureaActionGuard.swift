// AUREA Phone Agent deterministic action-safety layer (added
// 2026-12-20). Pure logic, mirrors the Android ActionGuard so both
// clients share one vocabulary:
//
// 1. An approval is bound to one concrete action (kind + target +
//    coordinates + argument hash) and to the screen it was granted
//    on; a changed screen or a different action expires it. Grants
//    are single-use and time-boxed, and the tap executor only
//    accepts a single-use token from the registry — never a bare
//    "approved" flag a caller could set.
// 2. Before a tap/type executes, the fresh screen must still match
//    the observation the decision was made from (target present at
//    the same place; coordinate-only targets require the whole
//    screen hash to match). Mismatch refuses execution.
// 3. An action whose outcome is unknown is never auto-retried.
//    The ledger records begun / succeeded / failed-known / unknown
//    per idempotency key; only a known failure may retry, and an
//    unknown outcome must be reconciled against a fresh
//    observation first.
// 4. Completion requires recorded evidence (observation hash,
//    verified effect, log hash). No evidence, no "done".
// 5. Secrets never enter logs or prompts: AureaSecretRedactor
//    scrubs credential-shaped text at every log sink, and the
//    credential itself is only read by the network router
//    (AureaServerClient) from the Keychain.
import CryptoKit
import Foundation

enum AureaActionGuard {
    static func sha256(_ text: String) -> String {
        SHA256.hash(data: Data(text.utf8))
            .map { String(format: "%02x", $0) }.joined()
    }

    /// One concrete action. `text` is only ever hashed, never logged.
    struct Spec: Equatable {
        let kind: String
        let label: String
        var x: Int = 0
        var y: Int = 0
        var text: String? = nil

        var hash: String {
            AureaActionGuard.sha256([
                kind.trimmingCharacters(in: .whitespaces).lowercased(),
                label.trimmingCharacters(in: .whitespaces),
                String(x), String(y),
                (text?.isEmpty == false) ? AureaActionGuard.sha256(text!) : "",
            ].joined(separator: "\u{1}"))
        }

        /// Short form safe for logs.
        var shortHash: String { String(hash.prefix(12)) }
    }

    struct Element: Equatable {
        let label: String
        let x: Int
        let y: Int
        var kind: String = "text"
    }

    private static let volatilePatterns = [
        try! NSRegularExpression(pattern: #"^\d{1,2}:\d{2}(:\d{2})?$"#),
        try! NSRegularExpression(pattern: #"^\d{1,3}%$"#),
    ]

    /// Identity of one observed screen: sorted label/kind/coarse
    /// position of every element, clock/battery style volatile
    /// labels excluded. Any real change changes the hash.
    static func screenHash(_ elements: [Element]) -> String {
        let parts = elements.compactMap { e -> String? in
            let label = e.label.trimmingCharacters(in: .whitespaces)
            guard !label.isEmpty else { return nil }
            let range = NSRange(label.startIndex..., in: label)
            guard !volatilePatterns.contains(where: {
                $0.firstMatch(in: label, range: range) != nil
            }) else { return nil }
            return "\(label)|\(e.kind)|\(e.x / 16),\(e.y / 16)"
        }.sorted()
        return sha256(parts.joined(separator: "\u{1}"))
    }

    static func shortScreenHash(_ elements: [Element]) -> String {
        String(screenHash(elements).prefix(12))
    }

    // MARK: 1. Approval bound to a concrete action + screen

    static let defaultTTLms: Int64 = 120_000

    final class Grant {
        let actionHash: String
        let screenHash: String
        let issuedAtMs: Int64
        let ttlMs: Int64
        private(set) var consumed = false

        init(spec: Spec, screenHash: String, issuedAtMs: Int64,
             ttlMs: Int64 = AureaActionGuard.defaultTTLms) {
            actionHash = spec.hash
            self.screenHash = screenHash
            self.issuedAtMs = issuedAtMs
            self.ttlMs = ttlMs
        }

        func isValid(for spec: Spec, currentScreenHash: String,
                     nowMs: Int64) -> Bool {
            !consumed
                && actionHash == spec.hash
                && screenHash == currentScreenHash
                && (0...ttlMs).contains(nowMs - issuedAtMs)
        }

        /// Single use: true only for the first valid use.
        func consume(for spec: Spec, currentScreenHash: String,
                     nowMs: Int64) -> Bool {
            guard isValid(for: spec, currentScreenHash: currentScreenHash,
                          nowMs: nowMs) else { return false }
            consumed = true
            return true
        }
    }

    // MARK: 2. Pre-execution observation match

    enum Preflight: Equatable {
        case ok, screenChanged, targetMissing, targetMoved, ambiguous
    }

    /// Re-check the fresh screen right before executing.
    /// Coordinate-only targets require the whole screen unchanged;
    /// labelled targets must still exist, unambiguously, at the
    /// observed point when coordinates are known.
    static func preflight(spec: Spec, observedScreenHash: String,
                          fresh: [Element],
                          tolerancePx: Int = 48) -> Preflight {
        guard spec.kind == "tap" || spec.kind == "type" else { return .ok }
        let label = spec.label.trimmingCharacters(in: .whitespaces)
        if label.isEmpty {
            return screenHash(fresh) == observedScreenHash
                ? .ok : .screenChanged
        }
        let matches = fresh.filter {
            $0.label.trimmingCharacters(in: .whitespaces) == label
        }
        if matches.isEmpty { return .targetMissing }
        if spec.x <= 0 && spec.y <= 0 {
            return matches.count == 1 ? .ok : .ambiguous
        }
        let near = matches.contains { e in
            let dx = e.x - spec.x
            let dy = e.y - spec.y
            return dx * dx + dy * dy <= tolerancePx * tolerancePx
        }
        return near ? .ok : .targetMoved
    }

    // MARK: 3. Idempotency ledger: unknown outcomes never retry

    enum Outcome: Equatable {
        case begun, succeeded, failedKnown, unknown
    }

    final class Ledger {
        private var states: [String: Outcome] = [:]
        private var attemptCounts: [String: Int] = [:]

        func state(_ key: String) -> Outcome? { states[key] }
        func attempts(_ key: String) -> Int { attemptCounts[key] ?? 0 }

        /// Claim one execution attempt. Refused when the same
        /// action already succeeded, is in flight, or ended with
        /// an unknown outcome. A known failure may be claimed again.
        func begin(_ key: String) -> Bool {
            switch states[key] {
            case nil, .failedKnown:
                states[key] = .begun
                attemptCounts[key] = attempts(key) + 1
                return true
            case .begun, .succeeded, .unknown:
                return false
            }
        }

        func markSucceeded(_ key: String) { states[key] = .succeeded }

        /// Execution provably did not happen: a retry is allowed.
        func markFailedKnown(_ key: String) { states[key] = .failedKnown }

        /// Execution may have happened but the effect could not be
        /// confirmed: automatic retry is forbidden.
        func markUnknown(_ key: String) { states[key] = .unknown }

        func canRetry(_ key: String) -> Bool {
            states[key] == .failedKnown
        }

        /// Reconcile an unknown outcome against a fresh
        /// observation: effect observed -> succeeded; otherwise it
        /// stays unknown (a human or a new explicit instruction
        /// decides, not a retry loop).
        @discardableResult
        func reconcile(_ key: String, effectObserved: Bool?) -> Outcome {
            if states[key] == .unknown, effectObserved == true {
                states[key] = .succeeded
            }
            return states[key] ?? .unknown
        }
    }

    /// Stable key for one intended action inside one run intent.
    static func idempotencyKey(intent: String, stepIndex: Int,
                               spec: Spec) -> String {
        sha256("\(intent)\u{1}\(stepIndex)\u{1}\(spec.hash)")
    }

    // MARK: 4. Completion requires recorded evidence

    enum EvidenceKind: Equatable {
        case observation, verifiedEffect, log
    }

    struct Evidence: Equatable {
        let kind: EvidenceKind
        let hash: String
        let atMs: Int64
    }

    final class EvidenceLog {
        private var records: [Evidence] = []
        private var verifiedActions: Set<String> = []

        func recordObservation(screenHash: String, atMs: Int64) {
            guard !screenHash.isEmpty else { return }
            records.append(Evidence(kind: .observation,
                                    hash: screenHash, atMs: atMs))
        }

        func recordVerified(actionHash: String, beforeScreenHash: String,
                            afterScreenHash: String, atMs: Int64) {
            verifiedActions.insert(actionHash)
            records.append(Evidence(
                kind: .verifiedEffect,
                hash: AureaActionGuard.sha256(
                    "\(actionHash):\(beforeScreenHash):\(afterScreenHash)"),
                atMs: atMs))
        }

        func recordLog(line: String, atMs: Int64) {
            records.append(Evidence(kind: .log,
                                    hash: AureaActionGuard.sha256(line),
                                    atMs: atMs))
        }

        var size: Int { records.count }
        var verifiedCount: Int { verifiedActions.count }
        func hasVerified(_ actionHash: String) -> Bool {
            verifiedActions.contains(actionHash)
        }
        func hasObservation() -> Bool {
            records.contains { $0.kind == .observation }
        }

        /// "Done" is only claimable with evidence: at least
        /// `requiredVerified` actions with a verified effect, or —
        /// when nothing had to be executed — a recorded observation
        /// of the final screen. Evidence-free completion is refused.
        func canComplete(requiredVerified: Int) -> Bool {
            requiredVerified > 0
                ? verifiedCount >= requiredVerified
                : hasObservation()
        }
    }
}

/// Single-use approval tokens for the tap executor. The engine
/// issues a token only after the user approved that concrete
/// action on that screen; the executor consumes it and refuses a
/// tap whose spec does not match, whose token was already used,
/// or whose approval has expired. A bare boolean flag is never
/// accepted.
final class AureaApprovalRegistry {
    static let shared = AureaApprovalRegistry()
    private var grants: [String: AureaActionGuard.Grant] = [:]
    private let lock = NSLock()

    func issue(_ grant: AureaActionGuard.Grant) -> String {
        let token = UUID().uuidString
        lock.lock(); defer { lock.unlock() }
        grants[token] = grant
        return token
    }

    /// Consume `token` for exactly `spec` on exactly this screen.
    func consume(token: String, spec: AureaActionGuard.Spec,
                 currentScreenHash: String, nowMs: Int64) -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard let grant = grants[token] else { return false }
        let ok = grant.consume(for: spec,
                               currentScreenHash: currentScreenHash,
                               nowMs: nowMs)
        if ok || grant.consumed { grants[token] = nil }
        return ok
    }

    func revokeAll() {
        lock.lock(); defer { lock.unlock() }
        grants.removeAll()
    }
}

/// Scrubs credential-shaped text before it can reach a log, an
/// approval prompt, or a model prompt. The credential itself lives
/// in the Keychain and is only attached by the network router;
/// this is the second line of defence for secrets a user or a
/// screen might paste into text.
enum AureaSecretRedactor {
    private static let patterns: [(NSRegularExpression, String)] = [
        (#"(?i)(authorization\s*[:=]\s*)\S+(\s+\S+)?"#, "$1[redacted]"),
        (#"(?i)\bbearer\s+[A-Za-z0-9._\-+/=]{8,}"#, "Bearer [redacted]"),
        (#"\beyJ[A-Za-z0-9_\-]{8,}\.[A-Za-z0-9_\-]{4,}\.[A-Za-z0-9_\-]{4,}\b"#,
         "[redacted-jwt]"),
        (#"(?i)\b(api[_-]?key|access[_-]?token|refresh[_-]?token|auth[_-]?token|secret|password|passwd|private[_-]?key)(\s*[:=]\s*)\S+"#,
         "$1$2[redacted]"),
        (#"\bsk-[A-Za-z0-9_\-]{16,}\b"#, "[redacted-key]"),
        (#"\bghp_[A-Za-z0-9]{20,}\b"#, "[redacted-key]"),
        (#"\bAKIA[A-Z0-9]{16}\b"#, "[redacted-key]"),
    ].map { (try! NSRegularExpression(pattern: $0.0), $0.1) }

    static func redact(_ text: String) -> String {
        var out = text
        for (pattern, replacement) in patterns {
            out = pattern.stringByReplacingMatches(
                in: out,
                range: NSRange(out.startIndex..., in: out),
                withTemplate: replacement)
        }
        return out
    }

    static func containsSecret(_ text: String) -> Bool {
        patterns.contains {
            $0.0.firstMatch(in: text,
                            range: NSRange(text.startIndex..., in: text)) != nil
        }
    }
}
