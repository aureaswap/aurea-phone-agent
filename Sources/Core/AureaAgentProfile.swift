// Build 80: agent profile (display name + profile image),
// mirroring the web rules (default "AUREA", 20 characters,
// official/operator impersonation and forbidden characters
// rejected). Storage is on this device only (UserDefaults);
// account sync is not connected, and the settings copy says
// so instead of pretending otherwise.
import Combine
import Foundation

enum AureaAgentProfile {
    static let defaultName = "AUREA"
    static let maxNameLength = 20
    /// Downscaled JPEG cap for the stored profile image.
    static let maxImageBytes = 2_000_000

    enum NameError: Equatable {
        case empty
        case tooLong
        case forbiddenName
        case forbiddenCharacters

        var message: String {
            switch self {
            case .empty:
                return "名前を入力してください。"
            case .tooLong:
                return "名前は\(AureaAgentProfile.maxNameLength)文字までです。"
            case .forbiddenName:
                return "公式・運営を名乗る名前は使えません。"
            case .forbiddenCharacters:
                return "使えない文字が含まれています。文字・数字・空白・- _ . ・ ーだけ使えます。"
            }
        }
    }

    enum NameResult: Equatable {
        case ok(String)
        case rejected(NameError)
    }

    /// Names claiming to be official / the operator are
    /// rejected wherever they appear (case-insensitive for
    /// Latin). The plain default "AUREA" stays allowed.
    static let forbiddenTerms = [
        "公式", "運営", "事務局", "管理者", "サポート窓口",
        "official", "admin", "administrator", "staff",
        "support desk", "operator",
    ]

    private static let extraAllowed =
        CharacterSet(charactersIn: " -_.・ー")

    static func validateName(_ raw: String) -> NameResult {
        let name = raw.trimmingCharacters(
            in: .whitespacesAndNewlines)
        if name.isEmpty { return .rejected(.empty) }
        if name.count > maxNameLength {
            return .rejected(.tooLong)
        }
        let lowered = name.lowercased()
        if forbiddenTerms.contains(where: {
            lowered.contains($0)
        }) {
            return .rejected(.forbiddenName)
        }
        let allowed = CharacterSet.letters
            .union(.decimalDigits).union(extraAllowed)
        if name.unicodeScalars.contains(where: {
            !allowed.contains($0)
        }) {
            return .rejected(.forbiddenCharacters)
        }
        return .ok(name)
    }

    /// A stored name that no longer passes validation (or
    /// none stored) falls back to the default.
    static func displayName(stored: String?) -> String {
        guard let stored,
              case .ok(let name) = validateName(stored)
        else { return defaultName }
        return name
    }

    static func typingLabel(name: String) -> String {
        "\(displayName(stored: name))が入力中…"
    }

    static func isValidImageData(_ data: Data?) -> Bool {
        guard let data else { return false }
        return !data.isEmpty && data.count <= maxImageBytes
    }

    static let storageNotice =
        "名前とプロフィール画像はこのiPhoneの中だけに保存されます。アカウントへの同期は準備中で、まだ接続されていません。"
}

/// On-device profile store shared by settings and the chat
/// home (top heading + typing label + avatar).
final class AureaAgentProfileStore: ObservableObject {
    static let shared = AureaAgentProfileStore()

    @Published private(set) var name: String
    @Published private(set) var imageData: Data?

    private let defaults: UserDefaults
    static let nameKey = "aurea.agentProfileName"
    static let imageKey = "aurea.agentProfileImage"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        name = AureaAgentProfile.displayName(
            stored: defaults.string(forKey: Self.nameKey))
        let stored = defaults.data(forKey: Self.imageKey)
        imageData = AureaAgentProfile.isValidImageData(stored)
            ? stored : nil
    }

    var isDefaultName: Bool {
        name == AureaAgentProfile.defaultName
    }

    /// Returns the rejection, or nil after saving.
    @discardableResult
    func saveName(_ raw: String)
        -> AureaAgentProfile.NameError? {
        switch AureaAgentProfile.validateName(raw) {
        case .ok(let valid):
            name = valid
            defaults.set(valid, forKey: Self.nameKey)
            return nil
        case .rejected(let error):
            return error
        }
    }

    func resetName() {
        name = AureaAgentProfile.defaultName
        defaults.removeObject(forKey: Self.nameKey)
    }

    /// Returns false (keeping the old image) when the data
    /// is empty or over the cap.
    @discardableResult
    func saveImage(_ data: Data) -> Bool {
        guard AureaAgentProfile.isValidImageData(data)
        else { return false }
        imageData = data
        defaults.set(data, forKey: Self.imageKey)
        return true
    }

    func removeImage() {
        imageData = nil
        defaults.removeObject(forKey: Self.imageKey)
    }
}
