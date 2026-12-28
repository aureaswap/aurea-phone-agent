// AUREA Dive: in-app sign-in + own affiliate code /
// agent email (2026-12-23, 準備中, next build after 65).
// Email+password (and email code) sign-in against the
// same account backend as the web replaces manual token
// paste as the primary route. The person's OWN invite
// code (ai_ref_code_me) and OWN agent email
// (ai_email_mine) are fetched with that session; nothing
// is fabricated — not signed in / not issued / preparing
// are explicit states. Tokens live only in the Keychain
// (AureaKeychain.jwt); passwords are never stored,
// logged or shown. The anon key is the public client
// key already shipped on the web; row-level security
// is the boundary.
import Foundation

enum AureaAccountLogic {
    static func normalizeCode(_ raw: String) -> String? {
        let code = raw.trimmingCharacters(
            in: .whitespacesAndNewlines).uppercased()
        let allowed = CharacterSet(
            charactersIn: "ABCDEFGHJKMNPQRSTUVWXYZ23456789")
        guard code.count == 6,
              code.unicodeScalars.allSatisfy({
                  allowed.contains($0)
              }) else { return nil }
        return code
    }

    static func inviteLink(code: String) -> String {
        "https://aureaswap.com/ai?ref=\(code)"
    }

    enum BindResult: Equatable {
        case bound, alreadyBound, selfReferral, notFound, invalid
        var message: String {
            switch self {
            case .bound: return "コードを紐づけました。"
            case .alreadyBound:
                return "このアカウントには既にコードが紐づいています。"
            case .selfReferral: return "自分のコードは使えません。"
            case .notFound:
                return "そのコードは見つかりませんでした。"
            case .invalid: return "6桁のコードを入力してください。"
            }
        }
    }

    static func classifyBind(reason: String?, bound: Bool)
        -> BindResult {
        if bound { return .bound }
        switch reason {
        case "already_bound": return .alreadyBound
        case "self_referral": return .selfReferral
        default: return .notFound
        }
    }

    enum AffiliateState: Equatable {
        case issued(code: String, link: String)
        case signInRequired
        case walletLinkRequired
        case preparing
    }

    static func classifyAffiliate(
        enabled: Bool?, code: String?, reason: String?,
        signedIn: Bool) -> AffiliateState {
        if enabled == true, let code,
           let normalized = normalizeCode(code) {
            return .issued(code: normalized,
                           link: inviteLink(code: normalized))
        }
        if !signedIn || reason == "not_signed_in" {
            return .signInRequired
        }
        // Pre-#680 servers gate issuance on a linked
        // wallet; show that real state, not preparing.
        if reason == "wallet_not_linked" {
            return .walletLinkRequired
        }
        return .preparing
    }

    enum MailState: Equatable {
        case issued(String)
        case notIssued
        case signInRequired
        case preparing
    }

    static func classifyMail(
        address: String?, enabled: Bool?, signedIn: Bool)
        -> MailState {
        if let address,
           address.lowercased().hasSuffix("@aureamail.com"),
           address.count > "@aureamail.com".count {
            return .issued(address)
        }
        if !signedIn { return .signInRequired }
        if enabled == false { return .preparing }
        return .notIssued
    }

    /// In-app agent-mail registration (2026-12-25):
    /// name input -> ai_email_reserve -> verify owner,
    /// all inside the app. Local-part rules mirror the
    /// server (3-30 chars, a-z0-9._-, no leading/trailing
    /// separator, no ".."); reserved words and taken
    /// names are decided by the server reply only.
    static func normalizeMailName(_ raw: String) -> String? {
        var name = raw.trimmingCharacters(
            in: .whitespacesAndNewlines).lowercased()
        if name.hasSuffix("@aureamail.com") {
            name = String(name.dropLast(
                "@aureamail.com".count))
        }
        let allowed = CharacterSet(
            charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789._-")
        let ends = CharacterSet(
            charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789")
        guard (3...30).contains(name.count),
              !name.contains(".."),
              name.unicodeScalars.allSatisfy({
                  allowed.contains($0) }),
              let first = name.unicodeScalars.first,
              let last = name.unicodeScalars.last,
              ends.contains(first), ends.contains(last)
        else { return nil }
        return name
    }

    enum ReserveResult: Equatable {
        case issued(address: String, verified: Bool)
        case taken, alreadyReserved(address: String?)
        case reservedWord, badName, disabled
        case signInRequired, invalid, failed
        var message: String {
            switch self {
            case .issued(let address, let verified):
                return "アドレスを発行しました: " + address
                    + (verified ? "（確認済み）"
                       : "（確認は数分以内に自動で有効化されます）")
            case .taken:
                return "その名前は既に使われています。"
                    + "別の名前を入力してください。"
            case .alreadyReserved(let address):
                return "既にアドレスが発行されています"
                    + (address.map { ": " + $0 } ?? "。")
            case .reservedWord:
                return "その名前は使えません。"
                    + "別の名前を入力してください。"
            case .badName, .invalid:
                return "名前は3〜30文字の英小文字・数字・"
                    + "「.」「_」「-」で入力してください"
                    + "（先頭と末尾は英数字）。"
            case .disabled:
                return "エージェントメールは準備中です。"
            case .signInRequired:
                return "サインインの有効期限が切れています。"
                    + "再度サインインしてから発行してください。"
            case .failed:
                return "発行できませんでした。"
                    + "通信を確認してもう一度どうぞ。"
            }
        }
    }

    static func classifyReserve(
        reserved: Bool, reason: String?,
        address: String?, verified: Bool,
        httpStatus: Int = 0) -> ReserveResult {
        // Expired access token with no usable refresh
        // token (pre-2026-12-27 builds discarded it):
        // say so instead of a generic network error.
        if httpStatus == 401 { return .signInRequired }
        if reserved, let address,
           address.lowercased().hasSuffix("@aureamail.com") {
            return .issued(address: address,
                           verified: verified)
        }
        switch reason {
        case "taken": return .taken
        case "already_reserved":
            return .alreadyReserved(address: address)
        case "reserved_word": return .reservedWord
        case "bad_name": return .badName
        case "disabled": return .disabled
        case "not_signed_in": return .signInRequired
        default: return .failed
        }
    }

    /// Google OAuth (準備中): authorize URL + callback
    /// fragment parsing. The redirect aurea://auth-callback
    /// must be in the backend Auth redirect allowlist;
    /// until then the flow lands on the web site URL and
    /// email sign-in remains the working route.
    static let googleRedirect = "aurea://auth-callback"

    static func googleAuthorizeURL(supabaseURL: String)
        -> String {
        let back = googleRedirect.addingPercentEncoding(
            withAllowedCharacters: .alphanumerics) ?? ""
        return "\(supabaseURL)/auth/v1/authorize"
            + "?provider=google&redirect_to=\(back)"
    }

    /// Access token from an OAuth callback URL fragment
    /// (#access_token=...), nil when absent/error. The
    /// token is never logged or shown.
    static func oauthAccessToken(callback: String)
        -> String? {
        oauthToken(callback: callback, key: "access_token")
    }

    static func oauthRefreshToken(callback: String)
        -> String? {
        oauthToken(callback: callback, key: "refresh_token")
    }

    private static func oauthToken(
        callback: String, key: String) -> String? {
        guard let hash = callback.firstIndex(of: "#")
        else { return nil }
        for pair in callback[callback.index(after: hash)...]
            .split(separator: "&") {
            let parts = pair.split(separator: "=",
                                   maxSplits: 1)
            guard parts.count == 2,
                  String(parts[0]) == key else { continue }
            let token = String(parts[1])
                .removingPercentEncoding ?? String(parts[1])
            return token.isEmpty ? nil : token
        }
        return nil
    }

    static func validEmail(_ raw: String) -> Bool {
        let email = raw.trimmingCharacters(
            in: .whitespacesAndNewlines)
        guard email.count >= 3, email.count <= 254,
              !email.contains(" "),
              let at = email.firstIndex(of: "@") else {
            return false
        }
        return email[email.index(after: at)...].contains(".")
    }

    /// Human label for a sign-in failure; never echoes
    /// secrets or raw server text.
    static func signInErrorLabel(status: Int) -> String {
        switch status {
        case 400, 401:
            return "メールアドレスかパスワードが違うようです。"
                + "Webで登録したものか確認してください。"
        case 429:
            return "試行が多すぎます。少し待ってからもう一度どうぞ。"
        case 500...599:
            return "サインインのサーバーが応答しませんでした。"
                + "少し待ってからもう一度どうぞ。"
        default:
            return "サインインできませんでした。"
                + "通信を確認してもう一度どうぞ。"
        }
    }
}

struct AureaAccountClient {
    static let supabaseURL =
        "https://asoyspruphsgqnanqzqf.supabase.co"
    // Public client key (same as web supabase-config.js).
    static let anonKey = "sb_publishable_VyPPyCqooDyb8NXQ-MtmhQ_p-l9PfIp"

    var signedIn: Bool { AureaKeychain.signedIn }

    /// Email+password sign-in. On success only the access
    /// token is kept (Keychain); the password is dropped.
    /// Returns nil on success, a human label on failure.
    func signInWithPassword(email: String, password: String)
        async -> String? {
        guard AureaAccountLogic.validEmail(email),
              !password.isEmpty else {
            return "メールアドレスとパスワードを入力してください。"
        }
        let reply = await post(
            "\(Self.supabaseURL)/auth/v1/token?grant_type=password",
            ["email": email.trimmingCharacters(
                in: .whitespacesAndNewlines),
             "password": password],
            bearer: nil)
        guard let token = reply["access_token"] as? String,
              !token.isEmpty else {
            return AureaAccountLogic.signInErrorLabel(
                status: reply["http_status"] as? Int ?? 0)
        }
        storeSession(reply)
        return nil
    }

    /// Keep BOTH tokens: the access token expires in
    /// about an hour, the refresh token renews it.
    private func storeSession(_ reply: [String: Any]) {
        if let token = reply["access_token"] as? String,
           !token.isEmpty {
            AureaKeychain.jwt = token
        }
        if let refresh = reply["refresh_token"] as? String,
           !refresh.isEmpty {
            AureaKeychain.refreshToken = refresh
        }
    }

    /// Ask the backend to email a sign-in code/link
    /// (準備中: code entry works when the mail carries
    /// a code).
    func requestEmailCode(email: String) async -> String? {
        guard AureaAccountLogic.validEmail(email) else {
            return "メールアドレスを入力してください。"
        }
        let reply = await post(
            "\(Self.supabaseURL)/auth/v1/otp",
            ["email": email.trimmingCharacters(
                in: .whitespacesAndNewlines),
             "create_user": true],
            bearer: nil)
        let status = reply["http_status"] as? Int ?? 0
        return (200...299).contains(status) ? nil
            : AureaAccountLogic.signInErrorLabel(status: status)
    }

    func verifyEmailCode(email: String, code: String)
        async -> String? {
        let token = code.trimmingCharacters(
            in: .whitespacesAndNewlines)
        guard AureaAccountLogic.validEmail(email),
              (6...10).contains(token.count) else {
            return "メールに届いたコードを入力してください。"
        }
        let reply = await post(
            "\(Self.supabaseURL)/auth/v1/verify",
            ["type": "email",
             "email": email.trimmingCharacters(
                in: .whitespacesAndNewlines),
             "token": token],
            bearer: nil)
        guard let access = reply["access_token"] as? String,
              !access.isEmpty else {
            return AureaAccountLogic.signInErrorLabel(
                status: reply["http_status"] as? Int ?? 0)
        }
        storeSession(reply)
        return nil
    }

    func signOut() {
        AureaKeychain.jwt = ""
        AureaKeychain.refreshToken = ""
    }

    var googleAuthorizeURL: URL? {
        URL(string: AureaAccountLogic.googleAuthorizeURL(
            supabaseURL: Self.supabaseURL))
    }

    /// Store the session from a Google OAuth callback.
    /// Returns nil on success, a human label otherwise.
    func completeGoogleSignIn(callback: URL) -> String? {
        guard let token = AureaAccountLogic
            .oauthAccessToken(callback: callback.absoluteString)
        else {
            return "Googleサインインが完了しませんでした。"
                + "メールでのサインインも使えます。"
        }
        AureaKeychain.jwt = token
        if let refresh = AureaAccountLogic
            .oauthRefreshToken(
                callback: callback.absoluteString) {
            AureaKeychain.refreshToken = refresh
        }
        return nil
    }

    func affiliateState() async
        -> AureaAccountLogic.AffiliateState {
        guard signedIn else {
            return AureaAccountLogic.classifyAffiliate(
                enabled: nil, code: nil, reason: nil,
                signedIn: false)
        }
        let json = await rpc("ai_ref_code_me", [:])
        return AureaAccountLogic.classifyAffiliate(
            enabled: json["enabled"] as? Bool,
            code: json["code"] as? String,
            reason: json["reason"] as? String,
            signedIn: true)
    }

    func bindCode(_ raw: String) async
        -> AureaAccountLogic.BindResult {
        guard let code = AureaAccountLogic.normalizeCode(raw)
        else { return .invalid }
        if case .issued(let own, _) = await affiliateState(),
           own == code {
            return .selfReferral
        }
        let json = await rpc("ai_ref_code_bind",
                             ["p_code": code])
        return AureaAccountLogic.classifyBind(
            reason: json["reason"] as? String,
            bound: json["bound"] as? Bool ?? false)
    }

    func mailState() async -> AureaAccountLogic.MailState {
        guard signedIn else {
            return AureaAccountLogic.classifyMail(
                address: nil, enabled: nil, signedIn: false)
        }
        let mine = await rpc("ai_email_mine", [:])
        let state = await rpc("ai_email_state", [:])
        let signedInFlag = (mine["signed_in"] as? Bool ?? true)
            && (mine["reason"] as? String) != "not_signed_in"
            && (mine["http_status"] as? Int ?? 0) != 401
        return AureaAccountLogic.classifyMail(
            address: mine["address"] as? String,
            enabled: state["enabled"] as? Bool,
            signedIn: signedInFlag)
    }

    /// Reserve + verify the agent-mail name in-app.
    /// Login required; the server decides taken /
    /// reserved words. No external page is opened.
    func reserveMail(_ raw: String) async
        -> AureaAccountLogic.ReserveResult {
        guard signedIn else { return .signInRequired }
        guard let name = AureaAccountLogic
            .normalizeMailName(raw) else { return .invalid }
        let json = await rpc("ai_email_reserve",
                             ["p_local": name])
        let reserved = json["reserved"] as? Bool ?? false
        var verified = false
        if reserved {
            let v = await rpc("ai_email_verify_owner", [:])
            verified = v["verified"] as? Bool ?? false
        }
        return AureaAccountLogic.classifyReserve(
            reserved: reserved,
            reason: json["reason"] as? String,
            address: json["address"] as? String,
            verified: verified,
            httpStatus: json["http_status"] as? Int ?? 0)
    }

    /// Build 74: real credit balance for the signed-in
    /// account (credit_balance RPC, same as the web).
    /// Not signed in / not linked / unreadable replies
    /// stay explicit non-amount states; no value is
    /// invented and no purchase happens here.
    func creditBalanceState()
        async -> AureaCreditsPlan.BalanceState {
        guard signedIn else {
            return AureaCreditsPlan.classifyBalance(
                signedIn: false, registered: nil,
                balance: nil)
        }
        let json = await rpc("credit_balance", [:])
        let balance = (json["balance"] as? NSNumber)?
            .doubleValue
        return AureaCreditsPlan.classifyBalance(
            signedIn: true,
            registered: json["registered"] as? Bool,
            balance: balance)
    }

    /// Build 79: this week's free allowance state
    /// (credit_weekly_free_state RPC). Percent only
    /// from a real reply; unapplied RPC / not linked /
    /// not signed in stays guidance, never invented.
    func weeklyFreeState()
        async -> AureaCreditsPlan.WeeklyFreeState {
        guard signedIn else {
            return AureaCreditsPlan.classifyWeeklyFree(
                signedIn: false, live: nil,
                registered: nil, usedPct: nil,
                remainingPct: nil, resetAt: nil)
        }
        let json = await rpc(
            "credit_weekly_free_state", [:])
        func pct(_ key: String) -> Int? {
            (json[key] as? NSNumber).map {
                Int($0.doubleValue.rounded())
            }
        }
        return AureaCreditsPlan.classifyWeeklyFree(
            signedIn: true,
            live: json["live"] as? Bool,
            registered: json["registered"] as? Bool,
            usedPct: pct("used_pct"),
            remainingPct: pct("remaining_pct"),
            resetAt: json["reset_at"] as? String)
    }

    /// Plan card state (2026-12-25): ai_plan_card_state
    /// (#681) when live; otherwise an honest fallback
    /// from the weekly-free, balance and kit-referral
    /// RPCs. Invite progress is successful invites out
    /// of 20 plus the real credit total when the server
    /// provides it; nothing is invented.
    func planCardState() async -> AureaPlanCard.State {
        guard signedIn else {
            return AureaPlanCard.fallback(
                signedIn: false,
                weekly: await weeklyFreeState(),
                balance: await creditBalanceState(),
                inviteCount: nil,
                perInviteCredits: nil)
        }
        let json = await rpc("ai_plan_card_state", [:])
        func num(_ key: String) -> Double? {
            (json[key] as? NSNumber)?.doubleValue
        }
        func pct(_ key: String) -> Int? {
            num(key).map { Int($0.rounded()) }
        }
        let weekly = json["weekly"] as? [String: Any]
        if let state = AureaPlanCard.classify(
            signedIn: true,
            live: json["live"] as? Bool,
            registered: json["registered"] as? Bool,
            weeklyUsedPct: (weekly?["used_pct"]
                as? NSNumber).map {
                    Int($0.doubleValue.rounded())
                },
            weeklyResetAt: weekly?["reset_at"] as? String,
            balance: num("balance"),
            additionalUsedPct: pct("additional_used_pct"),
            inviteCount: pct("my_successful_invites"),
            inviteCreditsTotal:
                num("my_invite_credits_total"),
            perInviteCredits:
                num("my_next_referrer_amount")) {
            return state
        }
        let referral = await rpc("kit_referral_state", [:])
        return AureaPlanCard.fallback(
            signedIn: true,
            weekly: await weeklyFreeState(),
            balance: await creditBalanceState(),
            inviteCount: (referral["my_successful_invites"]
                as? NSNumber).map { Int($0.doubleValue) },
            perInviteCredits:
                (referral["my_next_referrer_amount"]
                    as? NSNumber)?.doubleValue)
    }

    private func rpc(_ name: String, _ body: [String: Any])
        async -> [String: Any] {
        let first = await post(
            "\(Self.supabaseURL)/rest/v1/rpc/\(name)", body,
            bearer: AureaKeychain.jwt.isEmpty
                ? nil : AureaKeychain.jwt)
        // Expired access token: renew once with the
        // refresh token and retry the same RPC once.
        guard (first["http_status"] as? Int ?? 0) == 401,
              !AureaKeychain.refreshToken.isEmpty
        else { return first }
        let renewed = await post(
            "\(Self.supabaseURL)/auth/v1/token"
                + "?grant_type=refresh_token",
            ["refresh_token": AureaKeychain.refreshToken],
            bearer: nil)
        guard let token = renewed["access_token"] as? String,
              !token.isEmpty else { return first }
        storeSession(renewed)
        return await post(
            "\(Self.supabaseURL)/rest/v1/rpc/\(name)", body,
            bearer: token)
    }

    private func post(_ absolute: String,
                      _ body: [String: Any],
                      bearer: String?) async -> [String: Any] {
        guard let url = URL(string: absolute),
              let data = try? JSONSerialization.data(
                withJSONObject: body) else {
            return ["ok": false, "error": "bad_request"]
        }
        var request = URLRequest(url: url, timeoutInterval: 30)
        request.httpMethod = "POST"
        request.setValue("application/json",
                         forHTTPHeaderField: "Content-Type")
        request.setValue(Self.anonKey,
                         forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(bearer ?? Self.anonKey)",
                         forHTTPHeaderField: "Authorization")
        request.httpBody = data
        do {
            let (responseData, response) =
                try await URLSession.shared.data(for: request)
            let code = (response as? HTTPURLResponse)?
                .statusCode ?? 0
            var json = (try? JSONSerialization.jsonObject(
                with: responseData)) as? [String: Any]
                ?? ["ok": false, "error": "bad_response_\(code)"]
            if json["http_status"] == nil {
                json["http_status"] = code
            }
            return json
        } catch {
            return ["ok": false, "error": "network"]
        }
    }
}
