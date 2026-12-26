// Tests for AureaOfficialSocial. Same expect
// style as Tests/AureaChatUxTests.swift; run via
// Scripts/test.sh. User order 2026-12-25:
// agent X only (@AureaAgentAI).
import Foundation

expectEqual(AureaOfficialSocial.sectionTitle, "公式SNS")
expectEqual(AureaOfficialSocial.links.count, 1)

let expected: [(AureaOfficialSocial.Platform, String, String)] = [
    (.x, "@AureaAgentAI", "https://x.com/AureaAgentAI"),
]
for (link, want) in zip(AureaOfficialSocial.links, expected) {
    expectEqual(link.platform, want.0)
    expectEqual(link.handle, want.1)
    expectEqual(link.urlString, want.2)
    expect(link.url != nil)
    expect(link.url?.scheme == "https")
    expect(link.note.isEmpty == false)
    // Working links: no preparing label anywhere.
    expect(link.title.contains("準備中") == false)
    expect(link.note.contains("準備中") == false)
}

// Title carries the real platform name for the row label.
expectEqual(AureaOfficialSocial.links[0].title,
            "X @AureaAgentAI")

// Accessibility identifiers are unique and stable.
let ids = AureaOfficialSocial.links.map(
    \.accessibilityIdentifier)
expectEqual(Set(ids).count, ids.count)
expectEqual(ids[0], "official-sns-x-AureaAgentAI")

finish("AureaOfficialSocialTests")
