// Tests for AureaSlashCommands (build 83). Same
// expect style as Tests/AureaChatUxTests.swift; run
// via Scripts/test.sh.
import Foundation

// The seven commands, in composer order
expectEqual(AureaSlashCommand.allCases.count, 7)
expectEqual(AureaSlashCommand.allCases.map(\.name),
            ["/swarm", "/teamwork", "/boost", "/fork",
             "/rewind", "/browser", "/voice"])
expect(AureaSlashCommand.allCases.allSatisfy {
    !$0.title.isEmpty && !$0.detail.isEmpty
})

// Typing "/" lists everything with descriptions
expectEqual(AureaSlashCommands.suggestions(for: "/").count, 7)
expectEqual(AureaSlashCommands.suggestions(for: "／").count, 7)
expectEqual(
    AureaSlashCommands.suggestions(for: "/s").map(\.name),
    ["/swarm"])
expectEqual(
    AureaSlashCommands.suggestions(for: "/b").map(\.name),
    ["/boost", "/browser"])
expectEqual(
    AureaSlashCommands.suggestions(for: "/v").map(\.name),
    ["/voice"])
expect(AureaSlashCommands.suggestions(for: "/x").isEmpty)
expect(AureaSlashCommands.suggestions(for: "こんにちは").isEmpty)
expect(AureaSlashCommands.suggestions(for: "").isEmpty)
// Writing the argument closes the list
expect(AureaSlashCommands
    .suggestions(for: "/swarm 調べて").isEmpty)
expect(AureaSlashCommands
    .suggestions(for: "/swarm ").isEmpty)

// /browser is preparing wherever it is shown
expect(AureaSlashCommand.browser.isPreparing)
expectEqual(AureaSlashCommand.browser.preparingLabel, "準備中")
expect(AureaSlashCommand.browser.detail.contains("準備中"))
expect(AureaSlashCommands.browserPreparingNotice
    .contains("準備中"))
expect(AureaSlashCommand.allCases
    .filter { $0 != .browser }
    .allSatisfy { !$0.isPreparing })

// Parsing
expectEqual(AureaSlashCommands.parse("/swarm 案を考えて"),
            AureaSlashCommands.Parsed(
                command: .swarm, argument: "案を考えて"))
expectEqual(AureaSlashCommands.parse("/fork")?.command, .fork)
expectEqual(AureaSlashCommands.parse("/fork")?.argument, "")
expectEqual(
    AureaSlashCommands.parse("／rewind")?.command, .rewind)
expectEqual(
    AureaSlashCommands.parse("/VOICE")?.command, .voice)
expect(AureaSlashCommands.parse("/unknown やって") == nil)
expect(AureaSlashCommands.parse("普通の文") == nil)
expect(AureaSlashCommands.parse("/") == nil)

// Argument commands fill the composer with a space
expectEqual(AureaSlashCommand.swarm.composerText, "/swarm ")
expectEqual(AureaSlashCommand.fork.composerText, "/fork")
expect(AureaSlashCommand.swarm.usageHint.contains("/swarm"))

// swarm / teamwork / boost become chat instructions
let swarm = AureaSlashCommands.instruction(
    for: .init(command: .swarm, argument: "案を考えて"))
expect(swarm?.contains("案を考えて") == true)
expect(swarm?.contains("並行") == true)
let teamwork = AureaSlashCommands.instruction(
    for: .init(command: .teamwork, argument: "文章を直して"))
expect(teamwork?.contains("文章を直して") == true)
expect(teamwork?.contains("レビュー") == true)
let boost = AureaSlashCommands.instruction(
    for: .init(command: .boost, argument: "この計画"))
expect(boost?.contains("この計画") == true)
expect(boost?.contains("弱点") == true)
// Empty argument and non-chat commands send nothing
expect(AureaSlashCommands.instruction(
    for: .init(command: .swarm, argument: "  ")) == nil)
expect(AureaSlashCommands.instruction(
    for: .init(command: .browser, argument: "開いて")) == nil)
expect(AureaSlashCommands.instruction(
    for: .init(command: .voice, argument: "")) == nil)

// Fork snapshots, rewind restores the snapshot
let entry = { (user: Bool, text: String) in
    AureaChatHistory.Entry(fromUser: user, text: text)
}
let base = [entry(true, "質問1"), entry(false, "答え1")]
let branches = AureaChatBranch.fork(
    history: base, branches: [])
expectEqual(branches.count, 1)
expectEqual(branches.first, base)
let diverged = base + [entry(true, "/fork"),
                       entry(false, "分岐しました"),
                       entry(true, "別の質問"),
                       entry(false, "別の答え")]
let rewound = AureaChatBranch.rewind(
    history: diverged, branches: branches)
expectEqual(rewound.history, base)
expectEqual(rewound.branches.count, 0)
expectEqual(rewound.result,
            .restoredBranch(remainingBranches: 0))
expect(AureaChatBranch.rewindNotice(rewound.result)
    .contains("巻き戻し"))

// Branch cap keeps the newest snapshots
var many: [[AureaChatHistory.Entry]] = []
for i in 1...7 {
    many = AureaChatBranch.fork(
        history: [entry(true, "質問\(i)")], branches: many)
}
expectEqual(many.count, AureaChatBranch.maxBranches)
expectEqual(many.last?.first?.text, "質問7")

// Rewind without a branch drops the last exchange
let dropped = AureaChatBranch.rewind(
    history: base + [entry(true, "質問2"),
                     entry(false, "答え2")],
    branches: [])
expectEqual(dropped.history, base)
expectEqual(dropped.result, .removedExchange(removed: 2))
let loneUser = AureaChatBranch.rewind(
    history: base + [entry(true, "質問2")], branches: [])
expectEqual(loneUser.history, base)
expectEqual(loneUser.result, .removedExchange(removed: 1))
let empty = AureaChatBranch.rewind(history: [], branches: [])
expectEqual(empty.result, .nothing)
expect(AureaChatBranch.rewindNotice(.nothing)
    .contains("まだありません"))

// Branch snapshots survive an encode/decode round trip
let twoBranches = AureaChatBranch.fork(
    history: diverged, branches: branches)
let restored = AureaChatBranch.decodeBranches(
    AureaChatBranch.encodeBranches(twoBranches))
expectEqual(restored, twoBranches)
expect(AureaChatBranch.decodeBranches(nil).isEmpty)
expect(AureaChatBranch.decodeBranches("").isEmpty)

// Fork notice tells the user how to come back
expect(AureaChatBranch.forkNotice(branchCount: 1)
    .contains("/rewind"))
