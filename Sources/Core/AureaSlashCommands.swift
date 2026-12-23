// Slash commands in the chat composer (build 83).
// Typing "/" lists seven commands with descriptions.
// /swarm, /teamwork and /boost are sent through the
// existing chat path as an instruction (the composer
// text the user typed stays in history; the engine
// receives the instruction). /fork and /rewind branch
// and rewind the on-device history. /voice opens the
// existing voice input. /browser is preparing: it is
// labelled as such and nothing is executed or sent.
// Pure logic only: no UI, no network.
import Foundation

enum AureaSlashCommand: String, CaseIterable, Equatable {
    case swarm
    case teamwork
    case boost
    case fork
    case rewind
    case browser
    case voice

    var name: String { "/" + rawValue }

    var title: String {
        switch self {
        case .swarm: return "複数AI並行"
        case .teamwork: return "レビュー付き"
        case .boost: return "弱点探し"
        case .fork: return "会話分岐"
        case .rewind: return "巻き戻し"
        case .browser: return "ブラウザ操作"
        case .voice: return "音声入力"
        }
    }

    var detail: String {
        switch self {
        case .swarm:
            return "複数の担当に分けて並行に考え、最後に1つにまとめます。例: /swarm 新商品の案を考えて"
        case .teamwork:
            return "作る担当とレビューする担当に分けて、直してから出します。例: /teamwork この文章を直して"
        case .boost:
            return "弱点・抜け・失敗しそうな所を探して、直し方まで出します。例: /boost この計画の弱点は？"
        case .fork:
            return "ここまでの会話を分岐として端末内に保存し、別の進み方を試せます。戻る時は /rewind"
        case .rewind:
            return "直前の分岐点まで戻ります。分岐がなければ最後のやり取りを取り消します"
        case .browser:
            return "ブラウザ操作は準備中です。まだ実行されません"
        case .voice:
            return "音声入力を開きます。話しかけて指示できます"
        }
    }

    /// Commands that take free text after the name.
    var needsArgument: Bool {
        switch self {
        case .swarm, .teamwork, .boost, .browser:
            return true
        case .fork, .rewind, .voice:
            return false
        }
    }

    /// Not connected yet; labelled 準備中 wherever shown.
    var isPreparing: Bool { self == .browser }

    var preparingLabel: String? {
        isPreparing ? "準備中" : nil
    }

    /// Text put into the composer when a suggestion is
    /// tapped. Argument commands get a trailing space so
    /// the user can keep typing.
    var composerText: String {
        needsArgument ? name + " " : name
    }

    var usageHint: String {
        needsArgument
            ? "使い方: \(name) の後に内容を書いてください。例: \(name) 調べたいこと"
            : "使い方: \(name) とだけ送ってください"
    }
}

enum AureaSlashCommands {
    struct Parsed: Equatable {
        let command: AureaSlashCommand
        let argument: String
    }

    /// Full-width slash is accepted too, so a Japanese
    /// keyboard does not break the commands.
    static func normalized(_ text: String) -> String {
        text.replacingOccurrences(of: "／", with: "/")
    }

    /// Suggestions while the composer holds only a slash
    /// prefix ("/", "/s", "/sw"...). Once a space or a
    /// newline appears the user is writing the argument,
    /// so the list closes. Non-slash text shows nothing.
    static func suggestions(
        for draft: String) -> [AureaSlashCommand] {
        let text = normalized(draft)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.hasPrefix("/") else { return [] }
        guard !text.contains(" "), !text.contains("\n"),
              !text.contains("\t") else { return [] }
        let prefix = String(text.dropFirst()).lowercased()
        return AureaSlashCommand.allCases.filter {
            prefix.isEmpty || $0.rawValue.hasPrefix(prefix)
        }
    }

    /// Parse a sent message. Unknown slash words are not
    /// commands and return nil (sent as normal chat).
    static func parse(_ text: String) -> Parsed? {
        let trimmed = normalized(text)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("/") else { return nil }
        let parts = trimmed.split(
            maxSplits: 1,
            whereSeparator: { $0.isWhitespace })
        guard let head = parts.first else { return nil }
        let word = String(head.dropFirst()).lowercased()
        guard let command = AureaSlashCommand(rawValue: word)
        else { return nil }
        let argument = parts.count > 1
            ? String(parts[1]).trimmingCharacters(
                in: .whitespacesAndNewlines)
            : ""
        return Parsed(command: command, argument: argument)
    }

    /// Instruction sent through the existing chat path
    /// for /swarm, /teamwork and /boost. Nil when the
    /// argument is empty or the command is not one of
    /// these three.
    static func instruction(
        for parsed: Parsed) -> String? {
        let argument = parsed.argument
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !argument.isEmpty else { return nil }
        switch parsed.command {
        case .swarm:
            return "次の依頼を、複数の担当に分けて並行に検討してください。"
                + "担当ごとに視点を変えて案を出し、最後に一番良い形に1つにまとめて答えてください。"
                + "依頼: \(argument)"
        case .teamwork:
            return "次の依頼を、作る担当とレビューする担当に分けて進めてください。"
                + "まず案を作り、レビューで弱い所を指摘して直し、直した最終版だけを答えてください。"
                + "依頼: \(argument)"
        case .boost:
            return "次の内容の弱点・抜け・失敗しそうな所を探してください。"
                + "見つけた弱点ごとに、なぜ弱いかと具体的な直し方を付けて答えてください。"
                + "内容: \(argument)"
        case .fork, .rewind, .browser, .voice:
            return nil
        }
    }

    static let browserPreparingNotice =
        "ブラウザ操作は準備中です。まだ実行されず、送信もされていません。"
        + "使えるようになったらここから頼めます。"

    static let runningNotice =
        "今の作業が終わってから使ってください。実行中は会話の分岐・巻き戻しはできません。"
}

// MARK: - Fork / rewind on the on-device history

enum AureaChatBranch {
    /// Branch snapshots kept on-device (oldest dropped).
    static let maxBranches = 5

    enum RewindResult: Equatable {
        /// Restored the newest branch snapshot.
        case restoredBranch(remainingBranches: Int)
        /// No branch: removed the last exchange.
        case removedExchange(removed: Int)
        /// Nothing to rewind.
        case nothing
    }

    /// /fork: keep the current history as a branch
    /// snapshot and continue from here. The snapshot is
    /// stored before the fork notice is appended, so
    /// /rewind returns to exactly this point.
    static func fork(
        history: [AureaChatHistory.Entry],
        branches: [[AureaChatHistory.Entry]]
    ) -> [[AureaChatHistory.Entry]] {
        let snapshot = AureaChatHistory.sanitize(history)
        var next = branches.map {
            AureaChatHistory.sanitize($0)
        }.filter { !$0.isEmpty }
        next.append(snapshot)
        return Array(next.suffix(maxBranches))
    }

    static func forkNotice(branchCount: Int) -> String {
        "会話を分岐しました（分岐\(branchCount)件をこのiPhoneの中に保存）。"
            + "このまま別の進み方を試せます。元に戻る時は /rewind と送ってください。"
    }

    /// /rewind: restore the newest branch snapshot when
    /// one exists; otherwise drop the last exchange
    /// (assistant reply + the user message before it, or
    /// a lone trailing entry).
    static func rewind(
        history: [AureaChatHistory.Entry],
        branches: [[AureaChatHistory.Entry]]
    ) -> (history: [AureaChatHistory.Entry],
          branches: [[AureaChatHistory.Entry]],
          result: RewindResult) {
        let cleanBranches = branches.map {
            AureaChatHistory.sanitize($0)
        }.filter { !$0.isEmpty }
        if let snapshot = cleanBranches.last {
            let remaining = Array(cleanBranches.dropLast())
            return (snapshot, remaining,
                    .restoredBranch(
                        remainingBranches: remaining.count))
        }
        var entries = AureaChatHistory.sanitize(history)
        guard !entries.isEmpty else {
            return (entries, cleanBranches, .nothing)
        }
        var removed = 0
        if entries.last?.fromUser == false {
            entries.removeLast()
            removed += 1
            if entries.last?.fromUser == true {
                entries.removeLast()
                removed += 1
            }
        } else {
            entries.removeLast()
            removed += 1
        }
        return (entries, cleanBranches,
                .removedExchange(removed: removed))
    }

    static func rewindNotice(_ result: RewindResult) -> String {
        switch result {
        case .restoredBranch(let remaining):
            return remaining > 0
                ? "分岐点まで巻き戻しました（残りの分岐は\(remaining)件）。"
                : "分岐点まで巻き戻しました。"
        case .removedExchange:
            return "最後のやり取りを取り消して巻き戻しました。"
        case .nothing:
            return "巻き戻せる会話がまだありません。"
        }
    }

    // Snapshots persist as history-encoded blocks joined
    // by a separator line. Entry text is escaped by
    // AureaChatHistory.encode, so the separator can
    // never appear inside an entry.
    static let separator = "\u{1}branch"

    static func encodeBranches(
        _ branches: [[AureaChatHistory.Entry]]) -> String {
        branches.map {
            AureaChatHistory.encode($0)
        }.filter { !$0.isEmpty }
            .joined(separator: "\n" + separator + "\n")
    }

    static func decodeBranches(
        _ raw: String?) -> [[AureaChatHistory.Entry]] {
        guard let raw, !raw.isEmpty else { return [] }
        let blocks = raw.components(
            separatedBy: "\n" + separator + "\n")
        let decoded = blocks.map {
            AureaChatHistory.decode($0)
        }.filter { !$0.isEmpty }
        return Array(decoded.suffix(maxBranches))
    }
}
