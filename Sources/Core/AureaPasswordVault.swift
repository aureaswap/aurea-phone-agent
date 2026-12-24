// Password vault for AUREA Dive (build63, preparing, default OFF).
// Secrets live only in the iOS Keychain (WhenUnlockedThisDeviceOnly,
// no iCloud sync) and transiently in memory. Sync uploads ciphertext
// only: the vault key never leaves the device unwrapped, site names and
// usernames are inside the ciphertext, and the server row id is opaque.
// Autofill requires an exact registrable-domain match over https;
// emergency stop blocks it unconditionally. Confirmation is minimised
// only when uncensored + autofill ON + approval OFF (user request
// 2026-12-23); uncensored alone never bypasses approval.
import Foundation
import Security
import CryptoKit

enum AureaVaultDecision: Equatable { case autofill, confirmThenFill, deny }

struct AureaVaultSettings: Equatable {
    var autoSave = false        // default OFF; save needs per-save consent
    var autoFill = false        // default OFF
    var syncEnabled = false     // default OFF; enabling needs consent
    var uncensored = false
    var approvalRequired = true // default ON
    var emergencyStopped = false
    var confirmMinimised: Bool { uncensored && autoFill && !approvalRequired }
}

enum AureaVaultDomain {
    static let twoLevel: Set<String> = ["co.jp","or.jp","ne.jp","ac.jp","go.jp",
        "co.uk","org.uk","com.au","com.br","co.kr","com.tw","com.cn"]
    static func registrableDomain(_ host: String) -> String? {
        let h = host.trimmingCharacters(in: .whitespaces).lowercased()
            .trimmingCharacters(in: CharacterSet(charactersIn: "."))
        guard !h.isEmpty, !h.contains("_"), !h.contains(" "), !h.contains(":") else { return nil }
        let labels = h.split(separator: ".").map(String.init)
        guard labels.count >= 2 else { return nil }
        // Reject IP literals: autofill binding is domain-only.
        if labels.count == 4, labels.allSatisfy({ $0.allSatisfy(\.isNumber) }) { return nil }
        for l in labels {
            guard l.allSatisfy({ $0.isASCII && ($0.isLowercase || $0.isNumber || $0 == "-") }),
                  !l.hasPrefix("-"), !l.hasSuffix("-") else { return nil }
        }
        let suffix2 = labels.suffix(2).joined(separator: ".")
        if twoLevel.contains(suffix2) {
            guard labels.count >= 3 else { return nil }
            return labels.suffix(3).joined(separator: ".")
        }
        return suffix2
    }
    static func domain(ofURLString url: String) -> String? {
        guard let c = URLComponents(string: url), c.scheme == "https",
              c.user == nil, c.password == nil, let host = c.host else { return nil }
        return registrableDomain(host)
    }
    static func matches(savedSite: String, currentURL: String) -> Bool {
        guard let saved = registrableDomain(savedSite),
              let current = domain(ofURLString: currentURL) else { return false }
        return saved == current
    }
}

enum AureaVaultPolicy {
    static func canSave(settings: AureaVaultSettings, url: String,
                        userConsented: Bool) -> Bool {
        settings.autoSave && userConsented
            && AureaVaultDomain.domain(ofURLString: url) != nil
    }
    static func decide(settings: AureaVaultSettings, savedSite: String,
                       currentURL: String) -> AureaVaultDecision {
        guard settings.autoFill, !settings.emergencyStopped,
              AureaVaultDomain.matches(savedSite: savedSite, currentURL: currentURL)
        else { return .deny }
        return settings.confirmMinimised ? .autofill : .confirmThenFill
    }
    static func canSync(settings: AureaVaultSettings, userConsented: Bool) -> Bool {
        settings.syncEnabled && userConsented
    }
    /// Audit/list lines carry the site name only, never the secret.
    static func auditLine(action: String, site: String) -> String {
        "\(action): \(AureaVaultDomain.registrableDomain(site) ?? "unknown")"
    }
}

struct AureaVaultEntryMeta: Equatable {
    let site: String
    var username: String = ""
}  // never the secret

final class AureaKeychainVault {
    private let service = "com.aurea.dive.vault"
    private func query(site: String, username: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: "\(site)\u{1}\(username)"]
    }
    @discardableResult
    func put(site: String, username: String, secret: String) -> Bool {
        var q = query(site: site, username: username)
        SecItemDelete(q as CFDictionary)
        q[kSecValueData as String] = Data(secret.utf8)
        q[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        return SecItemAdd(q as CFDictionary, nil) == errSecSuccess
    }
    func get(site: String, username: String) -> String? {
        var q = query(site: site, username: username)
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }
    @discardableResult
    func delete(site: String, username: String) -> Bool {
        SecItemDelete(query(site: site, username: username) as CFDictionary) == errSecSuccess
    }
    /// Site names only — secret values are never read for listing.
    func listSites() -> [AureaVaultEntryMeta] {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecReturnAttributes as String: true,
            kSecMatchLimit as String: kSecMatchLimitAll]
        var items: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &items) == errSecSuccess,
              let rows = items as? [[String: Any]] else { return [] }
        return rows.compactMap { row in
            guard let account = row[kSecAttrAccount as String] as? String,
                  let site = account.split(separator: "\u{1}").first else { return nil }
            let parts = account.split(
                separator: "\u{1}", maxSplits: 1)
            return AureaVaultEntryMeta(
                site: String(site),
                username: parts.count > 1
                    ? String(parts[1]) : "")
        }
    }
}

/// Ciphertext-only sync row. No site/username/secret fields exist here,
/// matching the server tables (vault_sync_rows / vault_sync_key).
struct AureaVaultSyncRow: Equatable {
    let rowID: String   // opaque HMAC id
    let version: Int
    let nonce: Data
    let ciphertext: Data
    let tag: Data
}

enum AureaVaultCrypto {
    static let pbkdf2Iterations = 600_000
    static let recoveryNoticeJA =
        "回復コードは1回だけ表示されます。パスフレーズと回復コードの両方を失うと復号できず、運営側でも復元できません。大切に保管してください。"

    static func newVaultKey() -> SymmetricKey { SymmetricKey(size: .bits256) }

    /// PBKDF2-HMAC-SHA256 (CryptoKit has no PBKDF2; HMAC loop).
    static func pbkdf2(password: Data, salt: Data, iterations: Int,
                       keyLength: Int = 32) -> Data {
        var derived = Data()
        var block: UInt32 = 1
        while derived.count < keyLength {
            var msg = salt
            withUnsafeBytes(of: block.bigEndian) { msg.append(contentsOf: $0) }
            var u = Data(HMAC<SHA256>.authenticationCode(
                for: msg, using: SymmetricKey(data: password)))
            var t = u
            for _ in 1..<iterations {
                u = Data(HMAC<SHA256>.authenticationCode(
                    for: u, using: SymmetricKey(data: password)))
                for i in t.indices { t[i] ^= u[i] }
            }
            derived.append(t)
            block += 1
        }
        return derived.prefix(keyLength)
    }

    static func opaqueRowID(vaultKey: SymmetricKey, site: String,
                            username: String) -> String {
        let mac = HMAC<SHA256>.authenticationCode(
            for: Data("\(site)\u{1}\(username)".utf8), using: vaultKey)
        return Data(mac).map { String(format: "%02x", $0) }.joined()
    }

    /// Encrypt one entry; site and username stay inside the ciphertext.
    static func sealEntry(vaultKey: SymmetricKey, site: String,
                          username: String, secret: String) -> AureaVaultSyncRow? {
        let plain = Data("\(site)\u{1}\(username)\u{1}\(secret)".utf8)
        guard let box = try? ChaChaPoly.seal(plain, using: vaultKey) else { return nil }
        return AureaVaultSyncRow(
            rowID: opaqueRowID(vaultKey: vaultKey, site: site, username: username),
            version: 1, nonce: Data(box.nonce), ciphertext: box.ciphertext, tag: box.tag)
    }

    static func openEntry(vaultKey: SymmetricKey, row: AureaVaultSyncRow)
        -> (site: String, username: String, secret: String)? {
        guard let nonce = try? ChaChaPoly.Nonce(data: row.nonce),
              let box = try? ChaChaPoly.SealedBox(
                nonce: nonce, ciphertext: row.ciphertext, tag: row.tag),
              let plain = try? ChaChaPoly.open(box, using: vaultKey),
              let text = String(data: plain, encoding: .utf8) else { return nil }
        let parts = text.split(separator: "\u{1}", maxSplits: 2).map(String.init)
        guard parts.count == 3 else { return nil }
        return (parts[0], parts[1], parts[2])
    }

    /// Wrap the vault key with a passphrase-derived key. Only salt +
    /// wrapped bytes go to the server; the passphrase never does.
    static func wrapVaultKey(_ vaultKey: SymmetricKey, passphrase: String,
                             salt: Data) -> Data? {
        let kek = SymmetricKey(data: pbkdf2(password: Data(passphrase.utf8),
                                            salt: salt, iterations: pbkdf2Iterations))
        let raw = vaultKey.withUnsafeBytes { Data($0) }
        return try? ChaChaPoly.seal(raw, using: kek).combined
    }
    static func unwrapVaultKey(_ wrapped: Data, passphrase: String,
                               salt: Data) -> SymmetricKey? {
        let kek = SymmetricKey(data: pbkdf2(password: Data(passphrase.utf8),
                                            salt: salt, iterations: pbkdf2Iterations))
        guard let box = try? ChaChaPoly.SealedBox(combined: wrapped),
              let raw = try? ChaChaPoly.open(box, using: kek) else { return nil }
        return SymmetricKey(data: raw)
    }

    /// 160-bit recovery code, shown once, never stored or sent as-is.
    static func generateRecoveryCode() -> String {
        let alphabet = Array("ABCDEFGHJKMNPQRSTUVWXYZ23456789")
        var rng = SystemRandomNumberGenerator()
        let chars = (0..<32).map { _ in alphabet[Int(rng.next() % UInt32(alphabet.count))] }
        return stride(from: 0, to: 32, by: 4)
            .map { String(chars[$0..<$0 + 4]) }.joined(separator: "-")
    }
    static func normalizeRecoveryCode(_ code: String) -> String {
        code.uppercased().filter { $0.isLetter || $0.isNumber }
    }
    static func wrapVaultKeyRecovery(_ vaultKey: SymmetricKey,
                                     recoveryCode: String, salt: Data) -> Data? {
        wrapVaultKey(vaultKey, passphrase: normalizeRecoveryCode(recoveryCode), salt: salt)
    }
    static func unwrapVaultKeyRecovery(_ wrapped: Data,
                                       recoveryCode: String, salt: Data) -> SymmetricKey? {
        unwrapVaultKey(wrapped, passphrase: normalizeRecoveryCode(recoveryCode), salt: salt)
    }
}

/// Small reliability helpers (build63): offline resend backoff and
/// notification throttling. Pure logic, unit-tested.
enum AureaReliability {
    /// Seconds to wait before resend attempt n (1-based), capped.
    static func resendDelaySeconds(attempt: Int) -> Int {
        guard attempt >= 1 else { return 0 }
        return min(300, 5 * (1 << min(attempt - 1, 6)))
    }
    /// At most one notification per kind per window (approval/done only).
    static func shouldNotify(kind: String, lastSentAt: [String: Double],
                             now: Double, window: Double = 60) -> Bool {
        guard kind == "approval" || kind == "done" else { return false }
        guard let last = lastSentAt[kind] else { return true }
        return now - last >= window
    }
    /// Voice memo cap: 120s, device-only.
    static func voiceMemoAccepted(seconds: Double) -> Bool {
        seconds > 0 && seconds <= 120
    }
}
