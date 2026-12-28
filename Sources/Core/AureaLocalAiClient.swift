// Local AI client for Dive (2026-12-27, preparing).
// Mirrors Android LocalAiClient. Talks only to a
// user-configured endpoint on this device (loopback)
// or the home LAN (private IPv4). It is the answer
// path for offline / confidential conversation; it
// never falls back to the cloud, and the cloud path
// never falls back to it.
//
// Rules that must never bend:
// - Host must be localhost, ::1, 127.0.0.0/8,
//   10.0.0.0/8, 172.16.0.0/12 or 192.168.0.0/16.
//   Any other host name or address is refused, so a
//   pasted public URL cannot turn confidential chat
//   into an external send. Host names other than
//   "localhost" are refused outright (no DNS games).
// - URLs carrying credentials (user:pass@), a query
//   string or a fragment are refused.
// - Redirects are never followed: a LAN endpoint
//   must not bounce the request outside.
// - Secret-looking text is not sent at all (not
//   even to the LAN); the caller holds it redacted.
// - Only the current message is sent, no history,
//   no attachments, no account data.
// - Public copy says only 「AUREA AIモデル」; the
//   probed model id is used in the request only and
//   is never shown.
import Foundation

enum AureaLocalAiClient {
    enum Endpoint: Equatable {
        /// Nothing configured: 未接続・準備中.
        case notConfigured
        case valid(base: String)
        /// Internal reason only; UI uses statusText.
        case rejected(String)
    }

    enum ChatResult: Equatable {
        case answered(String)
        case notConfigured
        case secretBlocked
        /// Internal reason only, never shown raw.
        case failed(String)
    }

    static let preparingLabel = "準備中"
    static let notConnectedText =
        "ローカルAI（自宅内）: 未接続・準備中。"
        + "接続先を入れると、機密・オフライン時に"
        + "自宅内のAUREA AIモデルで答えます。"
    static let connectedText =
        "ローカルAI（自宅内）: 接続先を設定済み。"
        + "機密・オフライン時の会話は自宅内の"
        + "AUREA AIモデルで答え、クラウドへは"
        + "送りません（実機確認は準備中）。"
    static let rejectedText =
        "ローカルAI（自宅内）: その接続先は使えません。"
        + "この端末自身か、自宅内のアドレス"
        + "（192.168.…など）だけが使えます。"
        + "外部のアドレスや、認証情報を含むURLは"
        + "受け付けません（準備中）。"
    static let failedText =
        "ローカルAI（自宅内）につながりませんでした。"
        + "クラウドへは送っていません。"
    static let secretText =
        "秘密らしい内容のため、ローカルAIにも"
        + "送りませんでした。外部へも送信して"
        + "いません。"

    static func statusText(_ rawURL: String) -> String {
        switch validate(rawURL) {
        case .notConfigured: return notConnectedText
        case .valid: return connectedText
        case .rejected: return rejectedText
        }
    }

    static func isConfigured(_ rawURL: String) -> Bool {
        if case .valid = validate(rawURL) { return true }
        return false
    }

    /// Validate and normalise a user-entered base
    /// URL. Accepts "", "/", "/v1" and "/v1/" paths
    /// and returns the base without a trailing slash
    /// or "/v1", so endpoints join as base + "/v1/…".
    static func validate(_ rawURL: String) -> Endpoint {
        let raw = rawURL.trimmingCharacters(
            in: .whitespacesAndNewlines)
        if raw.isEmpty { return .notConfigured }
        if raw.rangeOfCharacter(
            from: .whitespacesAndNewlines) != nil {
            return .rejected("whitespace")
        }
        guard let parts = URLComponents(string: raw)
        else {
            return .rejected("unparseable")
        }
        let scheme = parts.scheme?.lowercased()
        guard scheme == "http" || scheme == "https"
        else {
            return .rejected("scheme")
        }
        if parts.user != nil || parts.password != nil {
            return .rejected("credentials_in_url")
        }
        if parts.query != nil || parts.fragment != nil {
            return .rejected("query_or_fragment")
        }
        guard let host = parts.host, !host.isEmpty
        else {
            return .rejected("no_host")
        }
        guard isLocalHost(host) else {
            return .rejected("host_not_local")
        }
        if let port = parts.port,
           !(1...65535).contains(port) {
            return .rejected("port")
        }
        var path = parts.path
        while path.hasSuffix("/") { path.removeLast() }
        guard path.isEmpty || path == "/v1" else {
            return .rejected("path")
        }
        let bare = host.lowercased()
        let hostPart = bare.contains(":")
            ? "[\(bare)]" : bare
        let portPart = parts.port.map { ":\($0)" } ?? ""
        return .valid(
            base: "\(scheme!)://\(hostPart)\(portPart)")
    }

    /// Loopback or home-LAN private IPv4 only.
    static func isLocalHost(_ host: String) -> Bool {
        let h = host.lowercased()
        if h == "localhost" || h == "::1"
            || h == "0:0:0:0:0:0:0:1" {
            return true
        }
        guard let octets = parseIpv4(h) else {
            return false
        }
        let (a, b) = (octets[0], octets[1])
        return a == 127 || a == 10
            || (a == 172 && (16...31).contains(b))
            || (a == 192 && b == 168)
    }

    /// Strict dotted quad: no leading zeros, so an
    /// octal-looking "010.0.0.1" cannot sneak past.
    private static func parseIpv4(
        _ host: String
    ) -> [Int]? {
        let parts = host.split(
            separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 4 else { return nil }
        var out: [Int] = []
        for part in parts {
            guard !part.isEmpty, part.count <= 3,
                  part.allSatisfy({ $0.isNumber }),
                  !(part.count > 1 && part.first == "0"),
                  let value = Int(part), value <= 255
            else {
                return nil
            }
            out.append(value)
        }
        return out
    }

    private static let secretPatterns:
        [NSRegularExpression] = [
            #"(?i)\b(authorization|bearer)\s*[:=]?\s*\S{8,}"#,
            #"\beyJ[A-Za-z0-9_\-]{8,}\.[A-Za-z0-9_\-]{4,}\.[A-Za-z0-9_\-]{4,}\b"#,
            #"(?i)\b(api[_-]?key|access[_-]?token|refresh[_-]?token|auth[_-]?token|token|secret|password|passwd|private[_-]?key|otp|pin[_-]?code|credential)(\s*[:=]\s*)\S+"#,
            #"(パスワード|暗証番号|認証コード|確認コード|ワンタイムパスワード|秘密鍵|シークレット)(\s*[:=：は]\s*)\S+"#,
            #"(APIキー|アクセストークン|トークン)(\s*[:=：]\s*|\s*は\s*)([A-Za-z0-9_\-]{8,})"#,
            #"\bsk-[A-Za-z0-9_\-]{16,}\b"#,
            #"\bghp_[A-Za-z0-9]{20,}\b"#,
            #"\bgithub_pat_[A-Za-z0-9_]{20,}\b"#,
            #"\bxox[baprs]-[A-Za-z0-9\-]{10,}\b"#,
            #"\bAIza[A-Za-z0-9_\-]{20,}\b"#,
            #"\bAKIA[A-Z0-9]{16}\b"#,
            #"(?<!\d)(?:\d[ -]?){15}\d(?!\d)"#,
            #"-----BEGIN [A-Z ]*PRIVATE KEY-----"#,
        ].map { try! NSRegularExpression(pattern: $0) }

    /// Secret-looking text is never sent, LAN or not.
    static func looksSecret(_ text: String) -> Bool {
        let range = NSRange(text.startIndex..., in: text)
        return secretPatterns.contains {
            $0.firstMatch(in: text, range: range) != nil
        }
    }

    // MARK: - Wire format (pure, unit-tested)

    static let systemPrompt =
        "あなたはAUREA（緑の龍）です。日本語で、"
        + "分かりやすく答えてください。"
        + "外部への送信や端末の操作はできません。"
        + "会話・要約・文章やコードの下書きだけを"
        + "行います。分からないことは分からないと"
        + "正直に言ってください。"

    static func chatRequestBody(
        model: String, userText: String
    ) -> Data? {
        let payload: [String: Any] = [
            "model": model,
            "messages": [
                ["role": "system",
                 "content": systemPrompt],
                ["role": "user",
                 "content": userText],
            ],
            "stream": false,
        ]
        return try? JSONSerialization.data(
            withJSONObject: payload)
    }

    /// Model ids from /v1/models ({"data":[{"id":…}]})
    /// or /api/tags ({"models":[{"name":…}]}). The
    /// ids are request-internal and never displayed.
    static func parseModelIds(_ data: Data) -> [String] {
        guard let root = (try? JSONSerialization
            .jsonObject(with: data)) as? [String: Any]
        else {
            return []
        }
        if let rows = root["data"] as? [[String: Any]] {
            let ids = rows.compactMap {
                $0["id"] as? String
            }
            if !ids.isEmpty { return ids }
        }
        if let rows = root["models"]
            as? [[String: Any]] {
            return rows.compactMap {
                $0["name"] as? String
            }
        }
        return []
    }

    /// Answer text from /v1/chat/completions
    /// (choices[0].message.content, or legacy
    /// choices[0].text). Nil when absent/blank.
    static func parseChatReply(_ data: Data) -> String? {
        guard let root = (try? JSONSerialization
            .jsonObject(with: data)) as? [String: Any],
            let choices = root["choices"]
                as? [[String: Any]],
            let first = choices.first
        else {
            return nil
        }
        let message = first["message"]
            as? [String: Any]
        let raw = (message?["content"] as? String)
            ?? (first["text"] as? String)
        let trimmed = raw?.trimmingCharacters(
            in: .whitespacesAndNewlines)
        return (trimmed?.isEmpty ?? true)
            ? nil : trimmed
    }

    // MARK: - Network (LAN only, no redirects)

    private static let probeTimeout: TimeInterval = 3
    private static let chatTimeout: TimeInterval = 120
    private static let maxBodyBytes = 1_048_576

    /// Refuses every redirect, so a LAN endpoint
    /// cannot bounce a request to an outside host.
    private final class NoRedirectDelegate:
        NSObject, URLSessionTaskDelegate {
        func urlSession(
            _ session: URLSession,
            task: URLSessionTask,
            willPerformHTTPRedirection response:
                HTTPURLResponse,
            newRequest request: URLRequest,
            completionHandler: @escaping
                (URLRequest?) -> Void
        ) {
            completionHandler(nil)
        }
    }

    private static func session(
        timeout: TimeInterval
    ) -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = timeout
        config.timeoutIntervalForResource = timeout
        config.requestCachePolicy =
            .reloadIgnoringLocalCacheData
        return URLSession(
            configuration: config,
            delegate: NoRedirectDelegate(),
            delegateQueue: nil)
    }

    private static func fetch(
        _ request: URLRequest,
        timeout: TimeInterval
    ) async -> Data? {
        do {
            let (data, response) = try await session(
                timeout: timeout).data(for: request)
            guard let http = response
                as? HTTPURLResponse,
                (200...299).contains(http.statusCode),
                data.count <= maxBodyBytes
            else {
                return nil
            }
            return data
        } catch {
            return nil
        }
    }

    /// Probe /v1/models, then /api/tags. Returns the
    /// first model id (internal use only) or nil.
    static func probe(_ rawURL: String) async -> String? {
        guard case .valid(let base) = validate(rawURL)
        else {
            return nil
        }
        for path in ["/v1/models", "/api/tags"] {
            guard let url = URL(string: base + path)
            else {
                continue
            }
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.setValue(
                "application/json",
                forHTTPHeaderField: "Accept")
            if let data = await fetch(
                request, timeout: probeTimeout),
               let id = parseModelIds(data).first(
                   where: { !$0.isEmpty }) {
                return id
            }
        }
        return nil
    }

    /// One confidential/offline conversation turn.
    /// Any failure is `.failed`; the caller then
    /// holds the text locally. There is deliberately
    /// no cloud fallback anywhere in this file.
    static func chat(
        rawURL: String, userText: String
    ) async -> ChatResult {
        switch validate(rawURL) {
        case .notConfigured:
            return .notConfigured
        case .rejected:
            return .failed("endpoint_rejected")
        case .valid(let base):
            if looksSecret(userText) {
                return .secretBlocked
            }
            guard let model = await probe(rawURL)
            else {
                return .failed("probe_failed")
            }
            guard let url = URL(
                string: base + "/v1/chat/completions"),
                let body = chatRequestBody(
                    model: model, userText: userText)
            else {
                return .failed("chat_encode")
            }
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue(
                "application/json",
                forHTTPHeaderField: "Content-Type")
            request.setValue(
                "application/json",
                forHTTPHeaderField: "Accept")
            request.httpBody = body
            guard let data = await fetch(
                request, timeout: chatTimeout)
            else {
                return .failed("chat_http")
            }
            guard let reply = parseChatReply(data)
            else {
                return .failed("chat_empty")
            }
            return .answered(reply)
        }
    }
}
