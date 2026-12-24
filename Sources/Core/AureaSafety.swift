// AUREA Phone Agent safety layer (added 2026-12-18, Apache-2.0 fork modification).
// Approval gate with per-category ON/OFF, uncensored-mode toggle (local only),
// emergency stop, password-screen refusal, screenshot hash-and-discard.
// Defaults: approval ON for all categories, uncensored OFF,
// emergency stop OFF (待機中) on a fresh install. Toggles
// change only by explicit user action; nothing remote can
// flip them. A stop the user engaged stays engaged across
// relaunch until the user clears it (build 98).
import Combine
import CryptoKit
import Foundation

enum AureaApprovalCategory: String, CaseIterable {
    case send, purchasePayment, delete, sign

    var japaneseLabel: String {
        switch self {
        case .send: return "送信"
        case .purchasePayment: return "購入・支払い"
        case .delete: return "削除"
        case .sign: return "署名"
        }
    }
}

enum AureaGateDecision: Equatable {
    case ok
    case needsApproval(AureaApprovalCategory)
    case blockedPassword
    case emergencyStopped
}

final class AureaSafety: ObservableObject {
    static let shared = AureaSafety()

    @Published private(set) var emergencyStopped: Bool
    @Published private(set) var uncensoredOn: Bool
    @Published private(set) var approvalOn: [AureaApprovalCategory: Bool]

    private let defaults: UserDefaults
    private static let uncensoredKey = "aurea.uncensoredOn"
    private static let emergencyStopKey =
        "aurea.emergencyStopped"
    private static func approvalKey(_ c: AureaApprovalCategory) -> String { "aurea.approvalOn.\(c.rawValue)" }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        // Fresh install / first launch: 待機中 (stop OFF).
        // Only an explicitly stored true (the user pressed
        // 緊急停止) starts stopped; it is never cleared
        // automatically.
        emergencyStopped = defaults.object(
            forKey: Self.emergencyStopKey) as? Bool == true
        // Stored true only if the user explicitly turned it on; missing/corrupt = OFF.
        uncensoredOn = defaults.object(forKey: Self.uncensoredKey) as? Bool == true
        var map: [AureaApprovalCategory: Bool] = [:]
        for c in AureaApprovalCategory.allCases {
            // Approval defaults ON; only an explicit stored false turns it off.
            map[c] = (defaults.object(forKey: Self.approvalKey(c)) as? Bool) != false
        }
        approvalOn = map
    }

    // MARK: User-only toggles (call from settings UI after confirmation dialog)

    func setUncensored(_ on: Bool, userConfirmed: Bool) {
        guard !on || userConfirmed else { return }
        uncensoredOn = on
        defaults.set(on, forKey: Self.uncensoredKey)
    }

    func setApproval(_ category: AureaApprovalCategory, on: Bool, userConfirmed: Bool) {
        guard on || userConfirmed else { return } // turning OFF needs confirmation; ON is instant
        approvalOn[category] = on
        defaults.set(on, forKey: Self.approvalKey(category))
    }

    var anyApprovalOff: Bool { approvalOn.values.contains(false) }

    /// Categories the user turned approval OFF for, in the server API's
    /// vocabulary (sent as approval_off_categories; default empty = all ON).
    var approvalOffCategories: [String] {
        AureaApprovalCategory.allCases.filter { approvalOn[$0] == false }.map(\.rawValue)
    }

    // MARK: Emergency stop (always available, regardless of toggles)

    func emergencyStop() {
        emergencyStopped = true
        defaults.set(true, forKey: Self.emergencyStopKey)
        // Build 104: mirror to the App Group so the
        // ReplayKit Broadcast extension also stops
        // writing frames while stopped.
        AureaScreenShareAI.mirrorEmergencyStop(true)
    }
    func clearEmergencyStop() {
        emergencyStopped = false
        defaults.set(false, forKey: Self.emergencyStopKey)
        AureaScreenShareAI.mirrorEmergencyStop(false)
    }

    // MARK: Gate

    private static let dangerous: [(AureaApprovalCategory, [String])] = [
        (.send, ["送信", "送る", "send"]),
        (.purchasePayment, ["支払", "購入", "振込", "解約", "pay", "buy", "purchase"]),
        (.delete, ["削除", "delete"]),
        (.sign, ["署名", "sign"]),
    ]
    private static let passwordHints = ["パスワード", "password", "暗証番号"]

    /// actionKind: "tap" / "type" / other. Password typing is refused even
    /// when approval is OFF and uncensored is ON.
    func check(actionKind: String, targetLabel: String, screenLabels: [String]) -> AureaGateDecision {
        if emergencyStopped { return .emergencyStopped }
        let screen = screenLabels.joined(separator: " ").lowercased()
        if actionKind == "type", Self.passwordHints.contains(where: { screen.contains($0) }) {
            return .blockedPassword
        }
        guard actionKind == "tap" || actionKind == "type" else { return .ok }
        let label = targetLabel.lowercased()
        for (category, words) in Self.dangerous where words.contains(where: { label.contains($0) }) {
            return approvalOn[category] == true ? .needsApproval(category) : .ok
        }
        return .ok
    }

    // MARK: Screenshot handling

    /// Returns a short hash for the log and drops the image bytes immediately.
    /// Callers must not persist the bytes; only the hash may be recorded.
    static func hashAndDiscard(_ imageBytes: inout Data) -> String {
        let digest = SHA256.hash(data: imageBytes)
        imageBytes = Data()
        return digest.prefix(6).map { String(format: "%02x", $0) }.joined()
    }
}
