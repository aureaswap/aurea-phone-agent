// Tests for AureaPlatformTeam (build 106:
// プラットフォームチーム, preparing, BYOK).
import Foundation

expectEqual(AureaPlatformTeam.title,
            "プラットフォームチーム")
expectEqual(AureaPlatformTeam.pill, "準備中")
expectEqual(AureaPlatformTeam.platforms.count, 5)
expectEqual(AureaPlatformTeam.platform(nil).id,
            "openai")
expectEqual(AureaPlatformTeam.platform("bogus").id,
            "openai")
expectEqual(AureaPlatformTeam.vaultSite("anthropic"),
            "platform-team:anthropic")
expect(AureaPlatformTeam.isPlatformSite(
    "platform-team:google"))
expect(!AureaPlatformTeam.isPlatformSite(
    "example.com"))

// Approval gate defaults ON and round-trips.
let offDefault = AureaPlatformTeam.approvalOff("")
expect(offDefault.isEmpty)
for a in AureaPlatformTeam.Approval.allCases {
    expect(AureaPlatformTeam.approvalOn(offDefault, a))
}
let encoded = AureaPlatformTeam.encodeApprovalOff(
    ["billing", "bogus", "delete"])
expectEqual(encoded, "billing,delete")
expectEqual(AureaPlatformTeam.approvalOff(encoded),
            ["billing", "delete"])
expect(AureaPlatformTeam.approvalLine([])
    .contains("承認ON"))

// Key validation never echoes the key.
let sample = "sk-sample-not-a-real-key"
expect(AureaPlatformTeam.keyError(
    key: sample, emergencyStopped: false) == nil)
expect(AureaPlatformTeam.keyError(
    key: sample, emergencyStopped: true)?
    .contains("緊急停止") == true)
expect(AureaPlatformTeam.keyError(
    key: "", emergencyStopped: false) != nil)
expect(AureaPlatformTeam.keyError(
    key: "has space in it",
    emergencyStopped: false) != nil)
for msg in [
    AureaPlatformTeam.keyError(
        key: sample, emergencyStopped: true) ?? "",
    AureaPlatformTeam.keyStateLine(hasKey: true),
    AureaPlatformTeam.statusLine(
        selectedId: "openai", hasKey: true,
        emergencyStopped: false),
] {
    expect(!msg.contains(sample))
}

// Team execution stays preparing.
expect(!AureaPlatformTeam.canRunTeam(
    emergencyStopped: false))
expect(!AureaPlatformTeam.canRunTeam(
    emergencyStopped: true))
expect(AureaPlatformTeam.runBlockedText(
    emergencyStopped: false).contains("準備中"))
expect(AureaPlatformTeam.statusLine(
    selectedId: "xai", hasKey: false,
    emergencyStopped: true).contains("緊急停止中"))
expect(AureaPlatformTeam.prohibitedNote
    .contains("再販"))
