// Tests for AureaAccountLogic (2026-12-23): code
// normalization, affiliate/mail classification (never
// fabricated), bind results, email validation and
// sign-in error labels. Dummy data only.
import Foundation

expectEqual(AureaAccountLogic.normalizeCode(" abc234 "),
            "ABC234")
expect(AureaAccountLogic.normalizeCode("ABC23") == nil)
expect(AureaAccountLogic.normalizeCode("ABC23O") == nil)
expect(AureaAccountLogic.normalizeCode("ABC231") == nil)
expectEqual(AureaAccountLogic.inviteLink(code: "ABC234"),
            "https://aureaswap.com/ai?ref=ABC234")

expectEqual(
    AureaAccountLogic.classifyAffiliate(
        enabled: true, code: "ABC234", reason: nil,
        signedIn: true),
    .issued(code: "ABC234",
            link: "https://aureaswap.com/ai?ref=ABC234"))
expectEqual(
    AureaAccountLogic.classifyAffiliate(
        enabled: true, code: nil, reason: "not_signed_in",
        signedIn: true),
    .signInRequired)
expectEqual(
    AureaAccountLogic.classifyAffiliate(
        enabled: nil, code: nil, reason: nil,
        signedIn: false),
    .signInRequired)
expectEqual(
    AureaAccountLogic.classifyAffiliate(
        enabled: false, code: nil, reason: nil,
        signedIn: true),
    .preparing)
expectEqual(
    AureaAccountLogic.classifyAffiliate(
        enabled: true, code: nil,
        reason: "wallet_not_linked", signedIn: true),
    .walletLinkRequired)
// A malformed code from the server is never shown.
expectEqual(
    AureaAccountLogic.classifyAffiliate(
        enabled: true, code: "bad!", reason: nil,
        signedIn: true),
    .preparing)

expectEqual(
    AureaAccountLogic.classifyMail(
        address: "taro@aureamail.com", enabled: true,
        signedIn: true),
    .issued("taro@aureamail.com"))
expectEqual(
    AureaAccountLogic.classifyMail(
        address: nil, enabled: true, signedIn: true),
    .notIssued)
expectEqual(
    AureaAccountLogic.classifyMail(
        address: nil, enabled: true, signedIn: false),
    .signInRequired)
expectEqual(
    AureaAccountLogic.classifyMail(
        address: nil, enabled: false, signedIn: true),
    .preparing)
expectEqual(
    AureaAccountLogic.classifyMail(
        address: "x@example.com", enabled: true,
        signedIn: true),
    .notIssued)

expectEqual(AureaAccountLogic.classifyBind(
    reason: nil, bound: true), .bound)
expectEqual(AureaAccountLogic.classifyBind(
    reason: "already_bound", bound: false), .alreadyBound)
expectEqual(AureaAccountLogic.classifyBind(
    reason: "self_referral", bound: false), .selfReferral)
expectEqual(AureaAccountLogic.classifyBind(
    reason: "code_not_found", bound: false), .notFound)
expect(AureaAccountLogic.BindResult.invalid.message
    .contains("6桁"))

expect(AureaAccountLogic.validEmail("a@example.com"))
expect(!AureaAccountLogic.validEmail("a@example"))
expect(!AureaAccountLogic.validEmail("a b@example.com"))
expect(AureaAccountLogic.signInErrorLabel(status: 400)
    .contains("違う"))
expect(AureaAccountLogic.signInErrorLabel(status: 503)
    .contains("応答しません"))
expect(AureaAccountLogic.googleAuthorizeURL(
    supabaseURL: "https://example.supabase.co")
    .contains("provider=google"))
expect(AureaAccountLogic.googleAuthorizeURL(
    supabaseURL: "https://example.supabase.co")
    .contains("aurea%3A%2F%2Fauth-callback"))
expectEqual(AureaAccountLogic.oauthAccessToken(
    callback: "aurea://auth-callback#access_token=tok123"
        + "&token_type=bearer"), "tok123")
expect(AureaAccountLogic.oauthAccessToken(
    callback: "aurea://auth-callback#error=access_denied")
    == nil)
expect(AureaAccountLogic.oauthAccessToken(
    callback: "aurea://auth-callback") == nil)
expect(AureaAccountLogic.oauthAccessToken(
    callback: "aurea://auth-callback#access_token=") == nil)

// In-app agent-mail registration (2026-12-25)
expectEqual(AureaAccountLogic.normalizeMailName(
    " Your-Name "), "your-name")
expectEqual(AureaAccountLogic.normalizeMailName(
    "your.name@aureamail.com"), "your.name")
expect(AureaAccountLogic.normalizeMailName("ab") == nil)
expect(AureaAccountLogic.normalizeMailName("-abc") == nil)
expect(AureaAccountLogic.normalizeMailName("a..b") == nil)
expect(AureaAccountLogic.normalizeMailName("名前abc") == nil)
expectEqual(AureaAccountLogic.classifyReserve(
    reserved: true, reason: nil,
    address: "your-name@aureamail.com", verified: true),
    .issued(address: "your-name@aureamail.com",
            verified: true))
expectEqual(AureaAccountLogic.classifyReserve(
    reserved: false, reason: "taken",
    address: nil, verified: false), .taken)
expectEqual(AureaAccountLogic.classifyReserve(
    reserved: false, reason: "reserved_word",
    address: nil, verified: false), .reservedWord)
expectEqual(AureaAccountLogic.classifyReserve(
    reserved: false, reason: "not_signed_in",
    address: nil, verified: false), .signInRequired)
expect(AureaAccountLogic.ReserveResult.invalid.message
    .contains("3〜30文字"))

// 2026-12-27: expired session must read as re-sign-in,
// not a generic network failure; refresh token is
// parsed from the OAuth callback alongside access.
expectEqual(AureaAccountLogic.classifyReserve(
    reserved: false, reason: nil,
    address: nil, verified: false, httpStatus: 401),
    .signInRequired)
expect(AureaAccountLogic.ReserveResult.signInRequired
    .message.contains("再度サインイン"))
expectEqual(AureaAccountLogic.oauthRefreshToken(
    callback: "aurea://auth-callback#access_token=tok123"
        + "&refresh_token=ref456&token_type=bearer"),
    "ref456")
expect(AureaAccountLogic.oauthRefreshToken(
    callback: "aurea://auth-callback#access_token=tok123")
    == nil)
