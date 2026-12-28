// Side-button launch (preparing, 2026-12-28): iOS 26.2+
// in Japan lets a voice-based conversational app take
// the side-button long press instead of Siri, via the
// com.apple.developer.side-button-access.allow
// entitlement plus an intent conforming to the
// assistant.activate schema. This routes into the one
// existing talk path (TalkToPilotIntent), so the
// emergency stop, approval gates and Live Activity
// behaviour are identical to every other entry.
// Outside Japan, or before the user assigns AUREA in
// Settings, the side button stays Siri; the Action
// button / Back Tap / control / widget routes remain.
#if !LAB_PAD
import AppIntents
import Foundation

@available(iOS 26.2, *)
@AppIntent(schema: .assistant.activate)
struct AureaSideButtonIntent {
    static let supportedModes: IntentModes = .foreground

    @MainActor
    func perform() async throws -> some IntentResult {
        IntentTrace.note("side-button activate")
        _ = try await TalkToPilotIntent().perform()
        return .result()
    }
}
#endif
