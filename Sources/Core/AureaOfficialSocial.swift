import Foundation

/// Build 78: official SNS links shown in the menu.
/// Fixed list of verified official accounts only.
/// No freelance / work accounts, no guessed handles.
/// The links themselves work today, so this section
/// carries no preparing label.
enum AureaOfficialSocial {
    static let sectionTitle = "公式SNS"

    enum Platform: String, Equatable {
        case x
        case telegram
        case instagram

        var displayName: String {
            switch self {
            case .x: return "X"
            case .telegram: return "Telegram"
            case .instagram: return "Instagram"
            }
        }
    }

    struct Link: Equatable {
        let platform: Platform
        let handle: String
        let note: String
        let urlString: String

        var title: String { "\(platform.displayName) \(handle)" }
        var url: URL? { URL(string: urlString) }
        var accessibilityIdentifier: String {
            "official-sns-\(platform.rawValue)-"
                + handle.dropFirst()
        }
    }

    static let links: [Link] = [
        Link(platform: .x, handle: "@aureaswap",
             note: "AUREA公式",
             urlString: "https://x.com/aureaswap"),
        Link(platform: .x, handle: "@AureaAgentAI",
             note: "AUREAエージェント公式",
             urlString: "https://x.com/AureaAgentAI"),
        Link(platform: .x, handle: "@aureanews",
             note: "AUREAニュース",
             urlString: "https://x.com/aureanews"),
        Link(platform: .telegram, handle: "@aureaswap",
             note: "AUREA公式",
             urlString: "https://t.me/aureaswap"),
        Link(platform: .telegram, handle: "@aureanews",
             note: "AUREAニュース",
             urlString: "https://t.me/aureanews"),
        Link(platform: .instagram, handle: "@aureaswap",
             note: "AUREA公式",
             urlString: "https://www.instagram.com/aureaswap/"),
    ]
}
