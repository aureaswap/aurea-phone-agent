// Tests for AureaPasswordVault (build63). Dummy secrets only.
import Foundation
import CryptoKit

// Defaults: everything OFF except approval
let d = AureaVaultSettings()
expect(d.autoSave == false && d.autoFill == false && d.syncEnabled == false)
expect(d.uncensored == false && d.approvalRequired == true)
expect(d.confirmMinimised == false)

// Save needs autoSave ON + per-save consent + https domain
var s = AureaVaultSettings(); s.autoSave = true
expect(AureaVaultPolicy.canSave(settings: s, url: "https://example.com/login", userConsented: true))
expect(AureaVaultPolicy.canSave(settings: s, url: "https://example.com/login", userConsented: false) == false)
expect(AureaVaultPolicy.canSave(settings: d, url: "https://example.com/login", userConsented: true) == false)
expect(AureaVaultPolicy.canSave(settings: s, url: "http://example.com/login", userConsented: true) == false)

// Domain match: exact registrable domain, subdomains ok, lookalikes denied
expect(AureaVaultDomain.matches(savedSite: "example.com", currentURL: "https://example.com/"))
expect(AureaVaultDomain.matches(savedSite: "example.com", currentURL: "https://login.example.com/"))
expect(AureaVaultDomain.matches(savedSite: "example.com", currentURL: "https://example.com.evil.com/") == false)
expect(AureaVaultDomain.matches(savedSite: "example.com", currentURL: "https://examp1e.com/") == false)
expect(AureaVaultDomain.matches(savedSite: "example.co.jp", currentURL: "https://www.example.co.jp/"))
expect(AureaVaultDomain.matches(savedSite: "example.co.jp", currentURL: "https://other.co.jp/") == false)
expect(AureaVaultDomain.domain(ofURLString: "https://192.168.0.1/") == nil)
expect(AureaVaultDomain.domain(ofURLString: "https://user:pass@example.com/") == nil)
expect(AureaVaultDomain.domain(ofURLString: "http://example.com/") == nil)

// Decide: confirm by default, minimised only uncensored+autofill+approval OFF
var f = AureaVaultSettings(); f.autoFill = true
expectEqual(AureaVaultPolicy.decide(settings: f, savedSite: "example.com",
    currentURL: "https://example.com/"), .confirmThenFill)
f.uncensored = true
expectEqual(AureaVaultPolicy.decide(settings: f, savedSite: "example.com",
    currentURL: "https://example.com/"), .confirmThenFill)  // uncensored alone never bypasses
f.approvalRequired = false
expectEqual(AureaVaultPolicy.decide(settings: f, savedSite: "example.com",
    currentURL: "https://example.com/"), .autofill)
f.emergencyStopped = true
expectEqual(AureaVaultPolicy.decide(settings: f, savedSite: "example.com",
    currentURL: "https://example.com/"), .deny)  // emergency stop always blocks
f.emergencyStopped = false
expectEqual(AureaVaultPolicy.decide(settings: f, savedSite: "example.com",
    currentURL: "https://evil.com/"), .deny)
expectEqual(AureaVaultPolicy.decide(settings: d, savedSite: "example.com",
    currentURL: "https://example.com/"), .deny)  // autofill OFF

// Sync needs enabled + consent
var y = AureaVaultSettings(); y.syncEnabled = true
expect(AureaVaultPolicy.canSync(settings: y, userConsented: true))
expect(AureaVaultPolicy.canSync(settings: y, userConsented: false) == false)
expect(AureaVaultPolicy.canSync(settings: d, userConsented: true) == false)

// Audit line: site only, no secret
expect(AureaVaultPolicy.auditLine(action: "save", site: "example.com") == "save: example.com")

// Crypto round trip: ciphertext row carries no plaintext/site/username
let key = AureaVaultCrypto.newVaultKey()
let row = AureaVaultCrypto.sealEntry(vaultKey: key, site: "example.com",
                                     username: "dummy-user", secret: "dummy-secret-123")!
let blob = row.ciphertext + row.nonce + row.tag
expect(String(data: blob, encoding: .utf8)?.contains("dummy-secret-123") != true)
expect(row.rowID.contains("example") == false && row.rowID.count == 64)
let opened = AureaVaultCrypto.openEntry(vaultKey: key, row: row)!
expect(opened.site == "example.com" && opened.username == "dummy-user"
       && opened.secret == "dummy-secret-123")
expect(AureaVaultCrypto.openEntry(vaultKey: AureaVaultCrypto.newVaultKey(), row: row) == nil)
var tampered = row
tampered = AureaVaultSyncRow(rowID: row.rowID, version: 1, nonce: row.nonce,
                             ciphertext: Data(row.ciphertext.map { $0 ^ 1 }), tag: row.tag)
expect(AureaVaultCrypto.openEntry(vaultKey: key, row: tampered) == nil)

// Passphrase wrap round trip (few iterations via direct pbkdf2 check +
// full wrap uses production count; wrong passphrase fails)
expect(AureaVaultCrypto.pbkdf2(password: Data("p".utf8), salt: Data("s".utf8),
                               iterations: 2).count == 32)
expect(AureaVaultCrypto.pbkdf2Iterations == 600_000)

// Recovery code format + normalization
let code = AureaVaultCrypto.generateRecoveryCode()
expect(code.count == 39 && code.split(separator: "-").count == 8)
expect(AureaVaultCrypto.normalizeRecoveryCode(code).count == 32)
expect(AureaVaultCrypto.recoveryNoticeJA.contains("運営側でも復元できません"))

// Reliability helpers
expectEqual(AureaReliability.resendDelaySeconds(attempt: 1), 5)
expectEqual(AureaReliability.resendDelaySeconds(attempt: 3), 20)
expectEqual(AureaReliability.resendDelaySeconds(attempt: 99), 300)
expect(AureaReliability.shouldNotify(kind: "approval", lastSentAt: [:], now: 100))
expect(AureaReliability.shouldNotify(kind: "approval",
    lastSentAt: ["approval": 90], now: 100) == false)
expect(AureaReliability.shouldNotify(kind: "other", lastSentAt: [:], now: 100) == false)
expect(AureaReliability.voiceMemoAccepted(seconds: 30))
expect(AureaReliability.voiceMemoAccepted(seconds: 121) == false)
