// Tests for AureaDiveNotify (2026-12-28): five kinds,
// generic bodies only, per-kind/sound defaults ON,
// foreground-poll growth detection.
import Foundation

typealias DiveNotify = AureaDiveNotify

expectEqual(DiveNotify.Kind.allCases.count, 5)
expectEqual(
    Set(DiveNotify.Kind.allCases.map(\.identifier)).count, 5)
expectEqual(
    Set(DiveNotify.Kind.allCases.map(\.prefKey)).count, 5)
for kind in DiveNotify.Kind.allCases {
    expect(kind.body.contains("アプリで確認"))
    expect(!kind.body.contains("@"))
    expect(!kind.body.contains("http"))
    expect(kind.title.hasPrefix("AUREA"))
}
expectEqual(DiveNotify.soundName, "aurea_receive.wav")

let defaults = UserDefaults(
    suiteName: "aurea-dive-notify-test")!
defaults.removePersistentDomain(
    forName: "aurea-dive-notify-test")
expect(DiveNotify.kindEnabled(.message, defaults: defaults))
expect(DiveNotify.soundEnabled(defaults: defaults))
DiveNotify.setKindEnabled(.message, false, defaults: defaults)
expect(!DiveNotify.kindEnabled(.message, defaults: defaults))
expect(DiveNotify.kindEnabled(.approval, defaults: defaults))
DiveNotify.setSoundEnabled(false, defaults: defaults)
expect(!DiveNotify.soundEnabled(defaults: defaults))

expect(!DiveNotify.grew(seen: -1, now: 3))
expect(!DiveNotify.grew(seen: 3, now: 3))
expect(!DiveNotify.grew(seen: 3, now: 2))
expect(DiveNotify.grew(seen: 3, now: 4))
expectEqual(DiveNotify.seenCount("message",
                                 defaults: defaults), -1)
DiveNotify.setSeenCount("message", 4, defaults: defaults)
expectEqual(DiveNotify.seenCount("message",
                                 defaults: defaults), 4)
