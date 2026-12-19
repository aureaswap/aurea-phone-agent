// AUREA Phone Agent server client (added 2026-12-19, Apache-2.0 fork
// modification). Talks to https://aureaagent.com/api/phone-agent
// (pair / next / result), the same judgement API the Android client
// uses: the server decides the next action and the approval verdict;
// this app only reads the screen (OCR labels, no screenshot bytes)
// and executes. Billing: pair carries a client-generated idempotency
// key per run intent; a retried pair with the same key is charged at
// most once server-side (start fee 0.01 credits when signed in).
// The optional signed-in JWT lives in the Keychain and is never logged.
import Foundation
import Security

struct AureaScreenElement {
    let label: String
    let x: Int
    let y: Int
    let kind: String
}

enum AureaKeychain {
    private static let service = "com.aurea.phoneagent"
    private static let account = "jwt"

    static var jwt: String {
        get {
            let query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: account,
                kSecReturnData as String: true,
                kSecMatchLimit as String: kSecMatchLimitOne,
            ]
            var item: CFTypeRef?
            guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
                  let data = item as? Data,
                  let value = String(data: data, encoding: .utf8) else { return "" }
            return value
        }
        set {
            let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            let query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: account,
            ]
            SecItemDelete(query as CFDictionary)
            guard !trimmed.isEmpty, let data = trimmed.data(using: .utf8) else { return }
            var add = query
            add[kSecValueData as String] = data
            add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            SecItemAdd(add as CFDictionary, nil)
        }
    }

    static var signedIn: Bool { !jwt.isEmpty }
}

struct AureaServerClient {
    static let base = "https://aureaagent.com"

    /// Start a session. Retried once with the SAME idempotency key on a
    /// transport failure, so a lost response can never double-charge.
    func pair(idempotencyKey: String) async -> [String: Any] {
        let body: [String: Any] = ["idempotency_key": idempotencyKey]
        let first = await post("/api/phone-agent/pair", body)
        if first["error"] as? String == "network" {
            return await post("/api/phone-agent/pair", body)
        }
        return first
    }

    func next(sessionId: String, goal: String, elements: [AureaScreenElement],
              approvedLabels: Set<String>, completedLabels: Set<String>,
              parsed: AureaParsedGoal, completedTypes: Set<String>,
              completedActions: Set<String>, screenWidth: Int, screenHeight: Int,
              emergencyStop: Bool,
              history: [[String: Any]] = [],
              lastAction: [String: Any]? = nil,
              previousLabels: [String] = []) async -> [String: Any] {
        let safety = AureaSafety.shared
        let body: [String: Any] = [
            "session_id": sessionId,
            "goal": String(goal.prefix(500)),
            "elements": elements.prefix(200).map {
                ["label": String($0.label.prefix(120)), "x": $0.x, "y": $0.y,
                 "kind": String($0.kind.prefix(24))] as [String: Any]
            },
            "approved_labels": Array(approvedLabels),
            "completed_labels": Array(completedLabels),
            "parsed_app": parsed.appName ?? "",
            "parsed_tap_label": parsed.tapLabel ?? "",
            "parsed_type_text": parsed.typeText ?? "",
            "parsed_action": parsed.action ?? "",
            "completed_actions": Array(completedActions),
            "completed_types": Array(completedTypes),
            "screen_width": screenWidth,
            "screen_height": screenHeight,
            "approval_off_categories": safety.approvalOffCategories,
            "emergency_stop": emergencyStop,
            "uncensored": safety.uncensoredOn,
            "platform": "ios",
            "history": Array(history.suffix(30)),
            "last_action": lastAction ?? [:],
            "previous_labels": Array(previousLabels.prefix(200)),
            // Screen-share provenance (build 16): frames come from
            // ScreenCaptureKit and are OCR'd on-device; only labels
            // and coordinates leave the phone, never image bytes.
            "capture_source": "screencapturekit_ocr",
            "ocr_count": elements.count,
        ]
        return await post("/api/phone-agent/next", body)
    }

    func result(sessionId: String, steps: Int,
                outcome: [String: Any]? = nil) async {
        var body: [String: Any] = ["session_id": sessionId,
                                   "steps": steps]
        if let outcome { body["outcome"] = outcome }
        _ = await post("/api/phone-agent/result", body)
    }

    private func post(_ path: String, _ body: [String: Any]) async -> [String: Any] {
        guard let url = URL(string: Self.base + path),
              let data = try? JSONSerialization.data(withJSONObject: body) else {
            return ["ok": false, "error": "bad_request"]
        }
        var request = URLRequest(url: url, timeoutInterval: 30)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let jwt = AureaKeychain.jwt
        if !jwt.isEmpty {
            request.setValue("Bearer \(jwt)", forHTTPHeaderField: "Authorization")
        }
        request.httpBody = data
        do {
            let (responseData, response) = try await URLSession.shared.data(for: request)
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            var json = (try? JSONSerialization.jsonObject(with: responseData))
                as? [String: Any] ?? ["ok": false, "error": "bad_response_\(code)"]
            if json["http_status"] == nil { json["http_status"] = code }
            return json
        } catch {
            return ["ok": false, "error": "network"]
        }
    }
}
