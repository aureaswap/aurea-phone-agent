// AUREA Dive build 99/104: ask about the shared screen from
// another app (Shortcut / Siri / Action button), without
// switching back to AUREA Dive first. Same gates as the
// share sheet: consent default OFF, sharing active,
// emergency stop off, per-send approval when the 送信
// category is ON, on-device OCR secret check (frame
// deleted, nothing sent), throttle, dedupe, size cap,
// signed in. 準備中: the reply dialog says so, and the
// server's own charged / balance numbers are shown
// exactly (unknown is never shown as 0).
#if !LAB_PAD
import AppIntents
import Foundation

struct AskAureaScreenIntent: AppIntent {
    static let title: LocalizedStringResource =
        "Ask AUREA about this screen"
    static let description = IntentDescription("Asks AUREA AI about the screen being shared, without leaving the app you are looking at. Preparing: consent is OFF by default and password or code screens are never sent.")
    // Background only: the point is staying in the other
    // app while asking about its screen.
    static let supportedModes: IntentModes = [.background]

    @MainActor
    func perform() async throws
        -> some IntentResult & ProvidesDialog {
        let container = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier:
                AureaBroadcastCopy.appGroup)
        guard let container,
              let raw = try? Data(contentsOf: container
                .appendingPathComponent("latest-frame.jpg"))
        else {
            return .result(dialog: IntentDialog(
                stringLiteral: AureaScreenShareAI
                    .Decision.notSharing.label))
        }
        let stateText = try? String(
            contentsOf: container.appendingPathComponent(
                "state.txt"), encoding: .utf8)
        let modified = (try? FileManager.default
            .attributesOfItem(atPath: container
                .appendingPathComponent("latest-frame.jpg")
                .path))?[.modificationDate] as? Date
        let phase = AureaBroadcastCopy.phase(
            stateText: stateText,
            frameAgeSeconds: modified.map {
                Date().timeIntervalSince($0)
            })
        let safety = AureaSafety.shared
        let defaults = UserDefaults.standard
        // Build 104 early gate: do not even OCR the frame
        // when consent is OFF, emergency stop is on or
        // sharing is not active. Emergency stop also
        // deletes the stored frame.
        if safety.emergencyStopped {
            try? FileManager.default.removeItem(
                at: container.appendingPathComponent(
                    "latest-frame.jpg"))
            return .result(dialog: IntentDialog(
                stringLiteral: AureaScreenShareAI.Decision
                    .emergencyStopped.label
                    + "。共有そのものは画面上部の赤い表示から"
                    + "止めてください"))
        }
        if !AureaScreenShareAI.consentOn() {
            return .result(dialog: IntentDialog(
                stringLiteral: AureaScreenShareAI.Decision
                    .consentOff.label))
        }
        if phase != .sharing {
            return .result(dialog: IntentDialog(
                stringLiteral: AureaScreenShareAI.Decision
                    .notSharing.label))
        }
        let ocr = await AureaBroadcastShareView.ocrText(raw)
        let secret = AureaScreenShareAI
            .isSecretScreen(ocrText: ocr)
        if secret {
            try? FileManager.default.removeItem(
                at: container.appendingPathComponent(
                    "latest-frame.jpg"))
        }
        let jpeg = AureaBroadcastShareView.shrunkJPEG(raw)
            ?? raw
        let hash = AureaScreenShareAI.frameHash(jpeg)
        let lastAt = defaults.object(
            forKey: AureaScreenShareAI.lastSentAtKey) == nil
            ? nil : defaults.double(
                forKey: AureaScreenShareAI.lastSentAtKey)
        func decide(approved: Bool)
            -> AureaScreenShareAI.Decision {
            AureaScreenShareAI.decide(.init(
                consentOn: AureaScreenShareAI.consentOn(),
                sharing: phase == .sharing,
                emergencyStopped: safety.emergencyStopped,
                approvalRequired:
                    safety.approvalOn[.send] == true,
                approved: approved,
                secretScreen: secret,
                frameAgeSeconds: modified.map {
                    Date().timeIntervalSince($0)
                },
                secondsSinceLastSend: lastAt.map {
                    Date().timeIntervalSince1970 - $0
                },
                frameHash: hash,
                lastSentHash: defaults.string(
                    forKey: AureaScreenShareAI
                        .lastSentHashKey),
                frameBytes: jpeg.count,
                signedIn: AureaKeychain.signedIn))
        }
        var decision = decide(approved: false)
        if decision == .needsApproval {
            // The user's own confirmation tap, in place.
            try await requestConfirmation(
                actionName: .send,
                dialog: IntentDialog(stringLiteral:
                    "縮小した今の画面1枚だけをAIへ送ります。"
                    + "パスワードや認証コードの画面では"
                    + "送りません。"
                    + AureaScreenShareAI.billingNote))
            decision = decide(approved: true)
        }
        guard decision == .ok else {
            return .result(dialog: IntentDialog(
                stringLiteral: decision.label))
        }
        let reply = await AureaServerClient()
            .screenShareAsk(question: "", jpeg: jpeg)
        if reply.stopSuggested {
            try? FileManager.default.removeItem(
                at: container.appendingPathComponent(
                    "latest-frame.jpg"))
            defaults.set(false, forKey:
                AureaScreenShareAI.consentKey)
            return .result(dialog: IntentDialog(
                stringLiteral: AureaScreenShareAI
                    .stopSuggestedLabel + "（"
                    + reply.billingLabel + "）"))
        }
        guard reply.ok else {
            return .result(dialog: IntentDialog(
                stringLiteral: reply.errorLabel + "（"
                    + reply.billingLabel + "）"))
        }
        defaults.set(Date().timeIntervalSince1970,
                     forKey: AureaScreenShareAI.lastSentAtKey)
        defaults.set(hash,
                     forKey: AureaScreenShareAI
                        .lastSentHashKey)
        return .result(dialog: IntentDialog(
            stringLiteral: reply.text + "\n（準備中・"
                + reply.billingLabel
                + "・画面は保存されません）"))
    }
}
#endif
