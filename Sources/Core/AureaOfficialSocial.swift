import Foundation

/// Official SNS links shown in the menu.
/// User order 2026-12-25: agent X only
/// (@AureaAgentAI). No other accounts here.
/// The link works today, so this section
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
        Link(platform: .x, handle: "@AureaAgentAI",
             note: "AUREAエージェント公式",
             urlString: "https://x.com/AureaAgentAI"),
    ]
}
