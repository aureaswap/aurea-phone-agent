// Tests for AureaOfficialSocial (build 78). Same expect
// style as Tests/AureaChatUxTests.swift; run via
// Scripts/test.sh. The list is fixed: verified official
// accounts only, no freelance / guessed links.
import Foundation

expectEqual(AureaOfficialSocial.sectionTitle, "公式SNS")
expectEqual(AureaOfficialSocial.links.count, 6)

let expected: [(AureaOfficialSocial.Platform, String, String)] = [
    (.x, "@aureaswap", "https://x.com/aureaswap"),
    (.x, "@AureaAgentAI", "https://x.com/AureaAgentAI"),
    (.x, "@aureanews", "https://x.com/aureanews"),
    (.telegram, "@aureaswap", "https://t.me/aureaswap"),
    (.telegram, "@aureanews", "https://t.me/aureanews"),
    (.instagram, "@aureaswap",
     "https://www.instagram.com/aureaswap/"),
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

// Titles carry the real platform name for the row label.
expectEqual(AureaOfficialSocial.links[0].title, "X @aureaswap")
expectEqual(AureaOfficialSocial.links[3].title,
            "Telegram @aureaswap")
expectEqual(AureaOfficialSocial.links[5].title,
            "Instagram @aureaswap")

// Accessibility identifiers are unique and stable.
let ids = AureaOfficialSocial.links.map(
    \.accessibilityIdentifier)
expectEqual(Set(ids).count, ids.count)
expectEqual(ids[0], "official-sns-x-aureaswap")
expectEqual(ids[5], "official-sns-instagram-aureaswap")

finish("AureaOfficialSocialTests")
