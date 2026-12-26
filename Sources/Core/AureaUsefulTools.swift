import Foundation

/// Everyday useful tools (preparing; next build).
/// Local only: scam check never opens links, lists and the emergency
/// card stay on device, nothing is sent automatically.
enum AureaUsefulTools {
    struct ListItem: Equatable {
        var name: String
        var amount: Int
        var done: Bool = false
    }

    private static let rules: [(String, String)] = [
        (#"https?://[^\s]*(\d{1,3}\.){3}\d{1,3}"#, "IP address link"),
        (#"bit\.ly|tinyurl|goo\.gl|rb\.gy|shorturl"#, "shortened link"),
        (#"password|パスワード|暗証番号|認証コード|otp|seed phrase|秘密鍵"#,
         "asks for password / code / secret"),
        (#"今すぐ|至急|urgent|immediately|24時間以内"#, "urgency pressure"),
        (#"当選|winner|prize|gift card|ギフトカード"#, "prize / gift lure"),
        (#"送金|振込|wire transfer|bank transfer"#, "asks to send money"),
        (#"open the attachment|\.zip|\.exe|\.scr"#, "attachment lure"),
        (#"アカウント.*停止|account.*suspended|利用制限"#, "account threat"),
    ]

    /// Warning signs only; a guide, never a guarantee of safety.
    static func scamWarningSigns(_ message: String) -> [String] {
        var hits: [String] = []
        for (pattern, label) in rules {
            if message.range(of: pattern,
                              options: [.regularExpression, .caseInsensitive]) != nil {
                hits.append(label)
            }
        }
        if message.lowercased().contains("xn--") {
            hits.append("look-alike domain")
        }
        return hits
    }

    static func remainingTotal(_ items: [ListItem]) -> Int {
        items.filter { !$0.done }.reduce(0) { $0 + max(0, $1.amount) }
    }

    static func scheduleText(_ options: [String]) -> String {
        options.map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .enumerated()
            .map { "\($0.offset + 1). \($0.element)" }
            .joined(separator: "\n")
    }
}
