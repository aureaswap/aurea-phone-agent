// Build 64: server clarify choices + connect cards.
// Pure logic only: no UI/device frameworks, unit-testable.
//
// Server contract (live on both Workers, 2026-12-23):
// - clarify: mode "clarify" / clarify:true, charged 0,
//   `choices` = 3-4 complete next utterances; tapping a
//   chip sends that exact string through the normal path.
// - connect: mode "connect" / connect:true, charged 0,
//   `connect_card` describes one service link. Preparing
//   cards never open a fake connection (button disabled,
//   action_url null); available cards open action_url.
// - partner cards carry a prefilled site_url; the ID /
//   password / consent form stays on the card, the
//   password never goes through chat, is never stored in
//   plain text, and saving is preparing (disabled).
// Emergency stop: operation-starting choices are hidden,
// pure conversation choices may remain. The composer is
// always usable; a chip pick is never forced.
import Foundation

enum AureaChatChoices {
    static let maxChips = 4
    static let maxChipChars = 80
    static let selfWriteLabel = "自分で書く"

    /// Clean server choices: trimmed, capped, deduped,
    /// secret-redacted. Non-string entries are dropped.
    static func parse(_ raw: Any?) -> [String] {
        guard let list = raw as? [Any] else { return [] }
        var seen = Set<String>()
        var out: [String] = []
        for item in list {
            guard let text = item as? String else { continue }
            let cleaned = String(
                AureaSecretRedactor.redact(text)
                    .trimmingCharacters(
                        in: .whitespacesAndNewlines)
                    .prefix(maxChipChars))
            guard !cleaned.isEmpty,
                  seen.insert(cleaned).inserted else { continue }
            out.append(cleaned)
            if out.count >= maxChips { break }
        }
        return out
    }

    /// Choices visible right now. While sending, chips stay
    /// visible but disabled (see isEnabled). During an
    /// emergency stop, choices that would start a device
    /// operation are hidden; conversation choices remain.
    static func visible(_ choices: [String],
                        emergencyStopped: Bool) -> [String] {
        guard emergencyStopped else { return choices }
        return choices.filter {
            AureaChatReply.intent($0) == .conversation
        }
    }

    static func isEnabled(sending: Bool,
                          emergencyStopped: Bool,
                          choice: String) -> Bool {
        if sending { return false }
        if emergencyStopped,
           AureaChatReply.intent(choice) == .operation {
            return false
        }
        return true
    }
}

/// One connect card from the server. All text is capped
/// here so a malformed payload cannot flood the screen.
struct AureaConnectCard: Equatable {
    let service: String
    let name: String
    let mark: String
    let desc: String
    let state: String          // "available" | "preparing"
    let stateLabel: String
    let actionLabel: String
    let actionURL: String?
    let altURL: String?
    let altLabel: String
    let steps: [String]
    let place: String
    let partner: Bool
    let siteURL: String

    var isPreparing: Bool { state != "available" }
    var isAvailable: Bool { state == "available" }

    /// The main button opens only for an available card
    /// with a resolvable URL. Preparing (and partner)
    /// cards keep it disabled: no fake connection.
    var canOpenAction: Bool {
        isAvailable && Self.resolveURL(actionURL) != nil
    }
    var resolvedActionURL: URL? { Self.resolveURL(actionURL) }
    var resolvedAltURL: URL? { Self.resolveURL(altURL) }

    /// Only same-site paths and https URLs on the AUREA
    /// domains resolve. Anything else (javascript:, http:,
    /// protocol-relative, other hosts) is refused.
    static func resolveURL(_ raw: String?) -> URL? {
        guard let raw else { return nil }
        let text = raw.trimmingCharacters(
            in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        if text.hasPrefix("/"), !text.hasPrefix("//") {
            return URL(string: "https://aureaswap.com" + text)
        }
        guard let url = URL(string: text),
              url.scheme == "https",
              let host = url.host?.lowercased(),
              host == "aureaswap.com"
                || host.hasSuffix(".aureaswap.com")
                || host == "aureaagent.com"
                || host.hasSuffix(".aureaagent.com")
        else { return nil }
        return url
    }

    static func parse(_ raw: [String: Any]?)
        -> AureaConnectCard? {
        guard let raw,
              let name = capped(raw["name"], 60),
              !name.isEmpty else { return nil }
        let state = (raw["state"] as? String) == "available"
            ? "available" : "preparing"
        let partner = (raw["partner"] as? NSNumber)?.boolValue
            ?? (raw["partner"] as? Bool) ?? false
        let steps = (raw["steps"] as? [Any] ?? [])
            .compactMap { capped($0, 120) }
            .filter { !$0.isEmpty }
        return AureaConnectCard(
            service: capped(raw["service"], 40) ?? "",
            name: name,
            mark: capped(raw["mark"], 4) ?? "⇄",
            desc: capped(raw["desc"], 160) ?? "",
            state: state,
            stateLabel: capped(raw["state_label"], 40)
                ?? (state == "available"
                    ? "利用可能" : "未接続・準備中"),
            actionLabel: capped(raw["action_label"], 40)
                ?? (state == "available"
                    ? "連携ページを開く" : "連携する（準備中）"),
            actionURL: state == "available"
                ? capped(raw["action_url"], 300) : nil,
            altURL: capped(raw["alt_url"], 300),
            altLabel: capped(raw["alt_label"], 40)
                ?? "今できる代替を開く",
            steps: Array(steps.prefix(4)),
            place: capped(raw["place"], 60) ?? "",
            partner: partner,
            siteURL: capped(raw["site_url"], 300) ?? "")
    }

    private static func capped(_ raw: Any?,
                               _ limit: Int) -> String? {
        guard let text = raw as? String else { return nil }
        return String(text.trimmingCharacters(
            in: .whitespacesAndNewlines).prefix(limit))
    }
}

/// Partner-card form rules (build 64, wired build109):
/// saving goes to the on-device Keychain vault only
/// (AureaKeychainVault, WhenUnlockedThisDeviceOnly) when
/// the user consents per save. Consent default OFF,
/// exact registrable-domain binding, no entry during an
/// emergency stop, password never through chat, never
/// sent to a server and never stored in plain text.
/// Autofill / sync stay preparing.
enum AureaPartnerCardForm {
    static let siteLabel = "サイトURL"
    static let idLabel = "ID（最初だけ）"
    static let passwordLabel = "パスワード（安全な入力欄）"
    static let consentLabel =
        "保管庫に記憶することに同意する（既定OFF・平文保存なし）"
    static let saveNote =
        "同意して「記憶する」を押すと、このiPhoneの"
        + "保管庫にだけ保存します（サーバーへ送りません）。"
        + "パスワードはチャットに打たないでください。"
        + "ドメインが完全一致した時だけ使います"
        + "（自動入力・同期は準備中）。"
    static let savedNote =
        "このiPhoneの保管庫に保存しました。"
        + "サーバーへは送っていません。"
    static let saveFailedNote =
        "保管できませんでした。もう一度お試しください。"
    static let emergencyNote =
        "緊急停止中は入力できません。"

    /// Entry is blocked while emergency-stopped.
    static func canEnter(emergencyStopped: Bool) -> Bool {
        !emergencyStopped
    }

    /// Save is allowed only with per-save consent, a
    /// valid https site with a registrable domain, a
    /// non-empty ID and password, and no emergency stop.
    static func canSave(siteURL: String, id: String,
                        password: String, consent: Bool,
                        emergencyStopped: Bool) -> Bool {
        consent && !emergencyStopped
            && vaultSite(siteURL: siteURL) != nil
            && !id.trimmingCharacters(
                in: .whitespacesAndNewlines).isEmpty
            && !password.isEmpty
    }

    /// Vault binding key: the registrable domain of the
    /// https site URL, so autofill can only ever match
    /// that exact domain. Nil for http / IP / junk.
    static func vaultSite(siteURL: String) -> String? {
        AureaVaultDomain.domain(ofURLString:
            siteURL.trimmingCharacters(
                in: .whitespacesAndNewlines))
    }

    /// The site field must be an https URL with a host;
    /// shorteners / look-alikes are the user's to check
    /// against the official domain (server warns too).
    static func isValidSiteURL(_ text: String) -> Bool {
        guard let url = URL(string: text.trimmingCharacters(
            in: .whitespacesAndNewlines)),
              url.scheme == "https",
              let host = url.host, host.contains(".")
        else { return false }
        return true
    }
}

/// Guide row + place switcher copy (build 64), same
/// wording as Web. Notifications stay approval-waiting +
/// finished only, details hidden.
enum AureaConnectGuide {
    static let guideLabel = "返事待ち・実行中・完了"
    static let workspaceURL =
        "https://aureaswap.com/ai-agent-workspace"
    static let serverLabel = "サーバー"
    static let pcLabel = "PC連携（準備中）"
    static let pcNote =
        "PC連携は準備中です。今はサーバーで実行します。"
    static let noticeNote =
        "通知は承認待ちと完了のときだけです（内容は伏せます）。"
}

/// Measured worked time, never fabricated: shown only
/// when a real duration was measured on this device.
enum AureaWorkedTime {
    static func label(durationMs: Int) -> String? {
        guard durationMs > 0 else { return nil }
        let seconds = max(1, Int(
            (Double(durationMs) / 1000).rounded()))
        return "作業時間 \(seconds)秒"
    }
}

/// One server chat reply: text plus the optional clarify
/// choices / connect card that ride along with it.
struct AureaChatCardReply: Equatable {
    let text: String
    let choices: [String]
    let connectCard: AureaConnectCard?

    init(text: String, choices: [String] = [],
         connectCard: AureaConnectCard? = nil) {
        self.text = text
        self.choices = choices
        self.connectCard = connectCard
    }

    /// Parse one chat response body. Returns nil when the
    /// body carries no usable reply text.
    static func parse(_ body: [String: Any])
        -> AureaChatCardReply? {
        var text = body["text"] as? String ?? ""
        if text.isEmpty,
           let hits = body["hits"] as? [[String: Any]],
           let answer = hits.first?["answer"] as? String {
            text = answer
        }
        guard !text.trimmingCharacters(
            in: .whitespacesAndNewlines).isEmpty
        else { return nil }
        return AureaChatCardReply(
            text: text,
            choices: AureaChatChoices.parse(body["choices"]),
            connectCard: AureaConnectCard.parse(
                body["connect_card"] as? [String: Any]))
    }
}
