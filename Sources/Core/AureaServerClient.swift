// AUREA Phone Agent server client (added 2026-12-19, Apache-2.0 fork
// modification). Talks to https://aureaagent.com/api/phone-agent
// (pair / next / result), the same judgement API the Android client
// uses: the server decides the next action and the approval verdict;
// this app only reads the screen (OCR labels, no screenshot bytes)
// and executes. Billing: pair carries a client-generated idempotency
// key per run intent; a retried pair with the same key is charged at
// most once server-side (start fee 0.01 credits when signed in).
// The optional signed-in JWT lives in the Keychain and is never logged.
// Credential boundary (2026-12-20): this client is the network
// router and the only place the stored credential value is read —
// it is attached as a header here and never enters the agent loop,
// logs, or the judgement prompt. Goal text and screen labels are
// secret-redacted before they enter the prompt; text the user
// explicitly asked to type is sent as-is (typing it is the task,
// and password fields are refused before execution).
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

    private static func value(for account: String) -> String {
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

    private static func setValue(_ newValue: String, for account: String) {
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

    static var jwt: String {
        get { value(for: account) }
        set { setValue(newValue, for: account) }
    }

    /// Supabase refresh token (2026-12-27). Access tokens
    /// expire (~1h); without this, authenticated RPCs such
    /// as agent-mail issuance failed with a generic error
    /// long after sign-in. Stored like the JWT, never
    /// logged or shown.
    static var refreshToken: String {
        get { value(for: "refresh-token") }
        set { setValue(newValue, for: "refresh-token") }
    }

    /// Build 62 phone-PC link token (same Wi-Fi pairing).
    /// Stored like the JWT, never logged or shown.
    static var pcLinkToken: String {
        get {
            let query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: "pc-link-token",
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
                kSecAttrAccount as String: "pc-link-token",
            ]
            SecItemDelete(query as CFDictionary)
            guard !trimmed.isEmpty, let data = trimmed.data(using: .utf8) else { return }
            var add = query
            add[kSecValueData as String] = data
            add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            SecItemAdd(add as CFDictionary, nil)
        }
    }

    /// Whether a credential is stored, without reading its value.
    static var signedIn: Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: false,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        return SecItemCopyMatching(query as CFDictionary, nil)
            == errSecSuccess
    }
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
              approvedLabels: Set<String>,
              approvedBindings: [AureaApprovalBinding] = [],
              completedLabels: Set<String>,
              parsed: AureaParsedGoal, completedTypes: Set<String>,
              completedActions: Set<String>, screenWidth: Int, screenHeight: Int,
              emergencyStop: Bool) async -> [String: Any] {
        let safety = AureaSafety.shared
        let body: [String: Any] = [
            "session_id": sessionId,
            "goal": String(AureaSecretRedactor.redact(goal).prefix(500)),
            "elements": elements.prefix(200).map {
                ["label": String(AureaSecretRedactor.redact($0.label).prefix(120)), "x": $0.x, "y": $0.y,
                 "kind": String($0.kind.prefix(24))] as [String: Any]
            },
            "approved_labels": approvedLabels.map { AureaSecretRedactor.redact($0) },
            // Single-transmission, screen-bound approvals (build 24);
            // the caller clears them after this one request.
            "approved_bindings": approvedBindings.map(\.payload),
            "voice_persona": AureaPhonePreferences.shared.voicePersona.rawValue,
            "completed_labels": completedLabels.map { AureaSecretRedactor.redact($0) },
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
        ]
        return await post("/api/phone-agent/next", body)
    }

    /// Ordinary conversation (2026-12-21): never gated by the
    /// emergency stop or screen sharing. Signed-in runs use the
    /// same /api/ai/chat as the web chat; otherwise the guest chat
    /// answers. Returns nil only when neither could answer.
    /// Build 64: the reply also carries clarify `choices` and
    /// the connect card when the server sends them.
    func chat(_ text: String, context: String,
              history: [(fromUser: Bool, text: String)] = []) async
        -> AureaChatCardReply? {
        let q = String(AureaSecretRedactor.redact(text).prefix(500))
        // Converse-first (2026-12-26): role-tagged history must
        // reach the model; sending only the current message
        // made short turns/corrections lose their context.
        var turns = history.suffix(12).map {
            ["role": $0.fromUser ? "user" : "assistant",
             "content": String(AureaSecretRedactor
                .redact($0.text).prefix(4000))]
        }.filter { !($0["content"] ?? "").isEmpty }
        if turns.last?["role"] == "user"
            && turns.last?["content"] == q {
            turns.removeLast()
        }
        while turns.first?["role"] == "assistant" {
            turns.removeFirst()
        }
        let messages = turns + [["role": "user", "content": q]]
        // Long-term memory + learned procedures relevant
        // to this message (on-device stores, 2026-12-26).
        let defaults = UserDefaults.standard
        let memoryPayload =
            AureaLongTermMemory.recallFor(
                notes: AureaMemoryNotes.decode(
                    defaults.string(
                        forKey: "aurea.memoryNotes")),
                query: q) +
            AureaAutoLearn.payload(
                AureaAutoLearn.decode(
                    defaults.string(
                        forKey: "aurea.autoLearn")),
                query: q)
        if AureaKeychain.signedIn {
            let body: [String: Any] = [
                "feature": "chat", "tier": "standard", "lang": "ja",
                "messages": messages,
                "memory": memoryPayload,
            ]
            let reply = await postAbsolute(
                "https://aureaswap.com/api/ai/chat", body,
                timeout: 60)
            if let parsed = AureaChatCardReply.parse(reply) {
                return parsed
            }
        }
        let body: [String: Any] = [
            "q": q, "lang": "ja",
            "ctx": String(context.suffix(600)),
            "messages": messages,
            "recent": turns.filter { $0["role"] == "user" }
                .compactMap { $0["content"] },
            "memory": memoryPayload,
        ]
        // Build 112 (2026-12-26 offline report): guest
        // answers can take >30s with history, and one
        // domain failing must not read as offline.
        var reply = await postAbsolute(
            "https://aureaswap.com/api/guest-chat", body,
            timeout: 60)
        if AureaChatCardReply.parse(reply) == nil {
            reply = await postAbsolute(
                "https://aureaagent.com/api/guest-chat",
                body, timeout: 60)
        }
        let parsed = AureaChatCardReply.parse(reply)
        // No-deflection guard (2026-12-26): a canned ask-back
        // must never reach the user. Retry once with the topic
        // spelled out so the server answers concretely.
        let markers = ["対象が何かだけ教えて", "形で送ってみて",
                       "うん、聞いてるよ", "どの意味で聞いてる"]
        if let parsed,
           markers.contains(where: { parsed.text.contains($0) }) {
            var retryBody = body
            retryBody["q"] = q + "について具体的に教えて"
            let retry = await postAbsolute(
                "https://aureaswap.com/api/guest-chat", retryBody)
            if let reparsed = AureaChatCardReply.parse(retry),
               !markers.contains(where: {
                   reparsed.text.contains($0) }) {
                return reparsed
            }
        }
        return parsed
    }

    /// Build 90 realtime translation, signed-in only since
    /// build 96 (the guest route returns guidance text, not
    /// a translation; measured on Android). No new contract.
    /// Never gated by
    /// the emergency stop, like ordinary conversation.
    /// Only the text to translate is sent (secret-guarded
    /// and redacted first); audio never leaves the phone.
    func translate(text: String, fromCode: String,
                   toCode: String) async -> String? {
        guard AureaKeychain.signedIn else { return nil }
        if AureaTranslate.blockReason(
            text: text, fromCode: fromCode,
            toCode: toCode, signedIn: true) != nil {
            return nil
        }
        let prompt = AureaTranslate.prompt(
            text: text, fromCode: fromCode, toCode: toCode)
        let body: [String: Any] = [
            "feature": "chat", "tier": "standard",
            "lang": AureaTranslate.lang(toCode).code,
            "messages": [["role": "user",
                          "content": prompt]],
        ]
        let reply = await postAbsolute(
            "https://aureaswap.com/api/ai/chat", body)
        return AureaTranslate.cleanedReply(
            AureaChatCardReply.parse(reply)?.text)
    }

    /// Build 65 screen-share ask (準備中, consent default
    /// OFF). The caller must pass AureaScreenShareAI.decide()
    /// == .ok first (consent, approval, emergency stop and
    /// secret-screen checks). Sends exactly one downscaled
    /// JPEG to the receiver; the frame is not stored or
    /// logged here. Returns reply text, or nil.
    /// Build 99: returns the server's own text plus its
    /// real charged / balance numbers (charged nil =
    /// settlement unknown, never shown as 0).
    func screenShareAsk(question: String, jpeg: Data) async
        -> AureaScreenShareAI.Reply {
        guard AureaKeychain.signedIn else {
            return .init(charged: 0, error: "not_signed_in")
        }
        let body = AureaScreenShareAI.payload(
            question: question, jpeg: jpeg)
        let reply = await postAbsolute(
            "https://aureaswap.com/api/screen-share/ask", body)
        return AureaScreenShareAI.parseReply(reply)
    }

    /// Build 97 shared space: live agent-network backend.
    /// Signed-in only; signed-out sends nothing. The JWT
    /// is attached in postAbsolute and never logged.
    func agentNetwork(
        _ body: [String: Any]
    ) async -> [String: Any] {
        guard AureaKeychain.signedIn else {
            return ["ok": false,
                    "error": "not_signed_in"]
        }
        return await postAbsolute(
            "https://aureaswap.com/api/agent-network",
            body)
    }

    /// 2026-12-27 dive-social: 友達・メッセージ /
    /// オープンチャット / ユーザーID・検索 (patch #682).
    /// Signed-in only; while the backend is preparing the
    /// server answers dive_social_preparing and the UI
    /// keeps the 準備中 pill. Search is exact-match only
    /// (ID / phone / Muse email / agent email / verified
    /// custom-domain email); the JWT is attached in
    /// postAbsolute and never logged.
    func diveSocial(
        _ body: [String: Any]
    ) async -> [String: Any] {
        guard AureaKeychain.signedIn else {
            return ["ok": false,
                    "error": "not_signed_in"]
        }
        return await postAbsolute(
            "https://aureaswap.com/api/dive-social",
            body)
    }

    /// Build 100 image reading via production
    /// /api/attach-read (describe). Signed-in only; the
    /// caller shows the per-send consent first. Returns
    /// the server's text + real charged/balance.
    func attachRead(
        imageDataURL: String, question: String
    ) async -> AureaScreenShareAI.Reply {
        guard AureaKeychain.signedIn else {
            return .init(charged: 0, error: "not_signed_in")
        }
        guard AureaImageAttach.imageURLok(imageDataURL)
        else {
            return .init(charged: 0, error: "invalid_body")
        }
        let body: [String: Any] = [
            "consent": true,
            "image_approved": true,
            "mode": "describe",
            "image_data_url": imageDataURL,
            "question": String(
                AureaSecretRedactor.redact(question)
                    .prefix(500)),
        ]
        let reply = await postAbsolute(
            "https://aureaswap.com/api/attach-read", body)
        return AureaScreenShareAI.parseReply(reply)
    }

    /// Build 100 video reading: on-device still frames
    /// only (max 6 JPEGs), mode=video. The video file
    /// and audio never leave the phone.
    func videoRead(
        frameDataURLs: [String], question: String,
        durationSeconds: Double
    ) async -> AureaScreenShareAI.Reply {
        guard AureaKeychain.signedIn else {
            return .init(charged: 0, error: "not_signed_in")
        }
        let frames = frameDataURLs
            .filter { AureaVideoAttach.frameURLok($0) }
            .prefix(AureaVideoAttach.maxFrames)
        guard !frames.isEmpty,
              AureaVideoAttach.durationOk(durationSeconds)
        else {
            return .init(charged: 0, error: "invalid_body")
        }
        let body: [String: Any] = [
            "consent": true,
            "video_approved": true,
            "mode": "video",
            "image_data_urls": Array(frames),
            "duration_seconds": durationSeconds,
            "question": AureaVideoAttach.sanitized(question),
        ]
        let reply = await postAbsolute(
            "https://aureaswap.com/api/attach-read", body)
        return AureaScreenShareAI.parseReply(reply)
    }

    /// In-chat media creation (2026-12-26): GET probe
    /// for image_configured / media[] pricing + status.
    /// Public data; failure returns ok:false and the
    /// card keeps its honest 準備中 defaults.
    func mediaProbe() async -> [String: Any] {
        await getAbsolute(
            "https://aureaswap.com/api/ai/chat")
    }

    /// Create image/video via the existing
    /// /api/ai/chat features, signed-in JWT only
    /// (same route as chat). Body built by
    /// AureaMediaCreate.createBody; the prompt is
    /// secret-redacted here like chat text.
    func mediaCreate(
        _ request: AureaMediaCreate.Request
    ) async -> [String: Any] {
        guard AureaKeychain.signedIn else {
            return ["ok": false,
                    "error": "not_signed_in"]
        }
        var body = AureaMediaCreate.createBody(request)
        body["text"] = String(
            AureaSecretRedactor.redact(request.prompt)
                .prefix(500))
        return await postAbsolute(
            "https://aureaswap.com/api/ai/chat", body,
            timeout: 120)
    }

    /// Poll a video job (existing
    /// video_generation_poll feature).
    func mediaPoll(jobId: String,
                   pollToken: String) async
        -> [String: Any] {
        guard AureaKeychain.signedIn else {
            return ["ok": false,
                    "error": "not_signed_in"]
        }
        return await postAbsolute(
            "https://aureaswap.com/api/ai/chat",
            AureaMediaCreate.pollBody(
                jobId: jobId, pollToken: pollToken),
            timeout: 60)
    }

    // Build 121: login-gated storage for agentInbox /
    // agentNotifications / schedule (Portal APIs,
    // storage only; saving never starts execution).
    func phoneBackendList(
        kind: AureaPhoneBackend.Kind) async -> [String: Any] {
        await getAbsolute(AureaPhoneBackend.base
            + "/api/" + kind.rawValue + "/list")
    }

    func phoneBackendSave(
        kind: AureaPhoneBackend.Kind,
        body: [String: Any]) async -> [String: Any] {
        await postAbsolute(AureaPhoneBackend.base
            + "/api/" + kind.rawValue + "/save", body)
    }

    func phoneBackendDelete(
        kind: AureaPhoneBackend.Kind,
        receipt: String) async -> [String: Any] {
        await postAbsolute(AureaPhoneBackend.base
            + "/api/" + kind.rawValue + "/delete",
            ["receipt": receipt])
    }

    // State transition / result write-back (2026-12-28):
    // approval relay, schedule pause/done, read marks.
    func phoneBackendUpdate(
        kind: AureaPhoneBackend.Kind,
        id: String, state: String) async -> [String: Any] {
        await postAbsolute(AureaPhoneBackend.base
            + "/api/" + kind.rawValue + "/update",
            ["id": id, "state": state])
    }

    func result(sessionId: String, steps: Int) async {
        _ = await post("/api/phone-agent/result",
                       ["session_id": sessionId, "steps": steps])
    }

    private func post(_ path: String, _ body: [String: Any]) async -> [String: Any] {
        await postAbsolute(Self.base + path, body)
    }

    private func getAbsolute(_ absolute: String) async
        -> [String: Any] {
        guard let url = URL(string: absolute) else {
            return ["ok": false, "error": "bad_request"]
        }
        var request = URLRequest(url: url,
                                 timeoutInterval: 30)
        request.httpMethod = "GET"
        request.setValue("ios-app",
                         forHTTPHeaderField: "X-Aurea-Client")
        let jwt = AureaKeychain.jwt
        if !jwt.isEmpty {
            request.setValue("Bearer \(jwt)",
                             forHTTPHeaderField: "Authorization")
        }
        do {
            let (responseData, response) =
                try await URLSession.shared.data(
                    for: request)
            let code = (response as? HTTPURLResponse)?
                .statusCode ?? 0
            var json = (try? JSONSerialization.jsonObject(
                with: responseData)) as? [String: Any]
                ?? ["ok": false,
                    "error": "bad_response_\(code)"]
            if json["http_status"] == nil {
                json["http_status"] = code
            }
            return json
        } catch {
            return ["ok": false, "error": "network"]
        }
    }

    private func postAbsolute(_ absolute: String,
                              _ body: [String: Any],
                              timeout: TimeInterval = 30)
        async -> [String: Any] {
        guard let url = URL(string: absolute),
              let data = try? JSONSerialization.data(withJSONObject: body) else {
            return ["ok": false, "error": "bad_request"]
        }
        var request = URLRequest(url: url, timeoutInterval: timeout)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        // Build 112: lets the server apply the app guest
        // allowance instead of the web 5/day cap.
        request.setValue("ios-app",
                         forHTTPHeaderField: "X-Aurea-Client")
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
