import Foundation

// AI電話 (2026-12-25, 準備中): chat instruction ->
// confirm card (recipient / number / purpose) ->
// approval -> AI dials -> result reported in chat.
// Real line contract and real dialing are NOT done:
// approval only records the approved draft and reports
// honestly that dialing is still preparing. Nothing
// dials and nothing is charged from here. Prices are
// the existing phone-desk ones (setup $9.80, Japan 050
// $15.80/month, AI outbound 0.25 credits/min metered); no cost
// or multiple is shown.
enum AureaAiPhoneCall {
    static let preparingPill = "準備中"
    static let cardTitle = "AI電話の確認"
    static let approveLabel = "承認して発信（準備中）"
    static let cancelLabel = "やめる"
    static let priceLine =
        "AI発信 0.25クレジット/分・従量制（1分単位・切り上げ）"
        + "（専用番号は初期 $9.80・日本050 $15.80/月）"

    struct Draft: Equatable {
        var recipient: String?
        var number: String?
        var purpose: String

        var isComplete: Bool {
            !(recipient ?? "").isEmpty
                && !(number ?? "").isEmpty
                && !purpose.isEmpty
        }

        var missingLine: String {
            var missing: [String] = []
            if (recipient ?? "").isEmpty {
                missing.append("相手")
            }
            if (number ?? "").isEmpty {
                missing.append("電話番号")
            }
            if purpose.isEmpty { missing.append("用件") }
            if missing.isEmpty { return "" }
            return "あと"
                + missing.joined(separator: "・")
                + "をチャットで送ってください。"
        }
    }

    private static let intentMarkers = [
        "電話して", "電話をかけて", "電話かけて",
        "電話で予約", "電話予約して",
    ]

    /// True only for an actual call instruction, never
    /// for questions about phones or numbers.
    static func isCallInstruction(_ text: String) -> Bool {
        let t = text.trimmingCharacters(
            in: .whitespacesAndNewlines)
        if t.contains("電話番号") && !t.contains("電話して") {
            return false
        }
        return intentMarkers.contains { t.contains($0) }
    }

    /// Phone-number-like run (digits, +, -, spaces,
    /// parentheses), at least 9 digits.
    static func extractNumber(_ text: String) -> String? {
        let pattern =
            "\\+?[0-9][0-9\\-\\s()]{7,}[0-9]"
        guard let regex = try? NSRegularExpression(
            pattern: pattern) else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        for match in regex.matches(in: text, range: range) {
            guard let r = Range(match.range, in: text)
            else { continue }
            let candidate = String(text[r])
                .trimmingCharacters(in: .whitespaces)
            let digits = candidate.filter { $0.isNumber }
            if digits.count >= 9 && digits.count <= 15 {
                return candidate
            }
        }
        return nil
    }

    /// Parse 「○○に電話して予約して」 style input.
    static func parse(_ text: String) -> Draft? {
        guard isCallInstruction(text) else { return nil }
        var rest = text.trimmingCharacters(
            in: .whitespacesAndNewlines)
        let number = extractNumber(rest)
        if let number {
            rest = rest.replacingOccurrences(
                of: number, with: " ")
        }
        var recipient: String?
        var purpose = ""
        // Split at the intent marker: left is recipient
        // (「○○に」), right is the purpose.
        for marker in intentMarkers {
            if let range = rest.range(of: marker) {
                var left = String(rest[..<range.lowerBound])
                purpose = String(rest[range.upperBound...])
                if left.hasSuffix("に") {
                    left = String(left.dropLast())
                }
                left = left.trimmingCharacters(
                    in: .whitespacesAndNewlines)
                if !left.isEmpty { recipient = left }
                break
            }
        }
        purpose = purpose.trimmingCharacters(
            in: CharacterSet.whitespacesAndNewlines
                .union(CharacterSet(charactersIn: "。、")))
        if purpose.isEmpty { purpose = "用件を確認する" }
        return Draft(recipient: recipient,
                     number: number, purpose: purpose)
    }

    /// Fill a missing number from a follow-up message.
    static func fillNumber(
        _ draft: Draft, from text: String
    ) -> Draft? {
        guard draft.number == nil,
              let number = extractNumber(text)
        else { return nil }
        var next = draft
        next.number = number
        return next
    }

    static func confirmCardText(_ draft: Draft) -> String {
        var lines = [
            "📞 " + cardTitle + "（" + preparingPill + "）",
            "相手: " + (draft.recipient ?? "未入力"),
            "番号: " + (draft.number ?? "未入力"),
            "用件: " + draft.purpose,
            priceLine,
            "承認した時だけ発信します。"
                + "実回線の契約・実発信は準備中です。",
        ]
        if !draft.missingLine.isEmpty {
            lines.append(draft.missingLine)
        }
        return lines.joined(separator: "\n")
    }

    /// After approval: honest preparing report. No dial,
    /// no charge, until the real line is contracted and
    /// a real call E2E passes.
    static func approvedReport(_ draft: Draft) -> String {
        "承認を受け付けました（準備中）。\n"
            + "相手: " + (draft.recipient ?? "未入力")
            + "（" + (draft.number ?? "未入力") + "）\n"
            + "用件: " + draft.purpose + "\n"
            + "実回線の契約と実発信の確認が終わるまで、"
            + "まだ電話はかけていません。"
            + "課金もされていません。"
            + "かけられるようになったら、結果をこの"
            + "チャットへ報告します。"
    }

    static let cancelledText =
        "AI電話をやめました。発信も課金もしていません。"

    static let emergencyStoppedText =
        "緊急停止中のため、AI電話は承認できません。"
        + "解除してからもう一度どうぞ。"
}
