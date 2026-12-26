// Tests for AureaMicro (2026-12-26): 18 named finite
// motions, short durations, bounded cycle counts.
import Foundation

expectEqual(AureaMicro.allCases.count, 18)
for kind in AureaMicro.allCases {
    expect(kind.duration > 0 && kind.duration < 1.2)
    expect(kind.cycles >= 1 && kind.cycles <= 6)
}
finish("AureaMicroMomentsTests")
