#if !LAB_PAD
import SwiftUI

/// AUREA design language shared with the Windows AI dashboard:
/// deep navy, gold accent, violet glow, approval cards, status pills.
/// Patterns only (roster / needs-you queue / approval card) — no third-party
/// assets, logos, or artwork. No anime imagery on this surface.
enum Aurea {
    static let navy = Color(red: 0x0A / 255, green: 0x0F / 255, blue: 0x1E / 255)
    static let card = Color(red: 0x18 / 255, green: 0x20 / 255, blue: 0x40 / 255)
    static let line = Color(red: 0x39 / 255, green: 0x41 / 255, blue: 0x5F / 255)
    static let gold = Color(red: 1.0, green: 0xD7 / 255, blue: 0)
    static let goldDeep = Color(red: 0xB8 / 255, green: 0x86 / 255, blue: 0x0B / 255)
    static let violet = Color(red: 0x7C / 255, green: 0x3A / 255, blue: 0xED / 255)
    static let violetSoft = Color(red: 0xA7 / 255, green: 0x8B / 255, blue: 0xFA / 255)
    static let muted = Color(red: 0xA7 / 255, green: 0xAC / 255, blue: 0xC2 / 255)
    static let warn = Color(red: 0xF5 / 255, green: 0x9E / 255, blue: 0x0B / 255)
    static let radius: CGFloat = 16
}

/// Diamond mark drawn in code (aureaagent surface mark), never an image asset.
struct AureaDiamond: View {
    var size: CGFloat = 22
    var body: some View {
        DiamondShape()
            .fill(LinearGradient(colors: [Aurea.gold, Aurea.goldDeep],
                                 startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(width: size, height: size)
            .shadow(color: Aurea.gold.opacity(0.45), radius: 6)
            .accessibilityHidden(true)
    }
}

private struct DiamondShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY + rect.height * 0.12))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.midY + rect.height * 0.12))
        p.closeSubpath()
        return p
    }
}

/// Working / waiting / blocked at a glance, same semantics as the dashboard roster dots.
struct AureaStatusPill: View {
    enum State { case working, waiting, blocked, idle }
    let state: State
    let label: LocalizedStringKey

    private var color: Color {
        switch state {
        case .working: Theme.listen
        case .waiting: Aurea.warn
        case .blocked: Theme.stop
        case .idle: Theme.socket
        }
    }

    var body: some View {
        HStack(spacing: 7) {
            Circle().fill(color).frame(width: 8, height: 8)
                .shadow(color: color.opacity(0.8), radius: 4)
            Text(label).font(.footnote.weight(.bold))
        }
        .padding(.horizontal, 12).padding(.vertical, 6)
        .background(Theme.surface, in: Capsule())
        .overlay(Capsule().strokeBorder(Theme.hairline, lineWidth: 0.5))
        .accessibilityElement(children: .combine)
    }
}

/// Needs-you approval card: a risky action pauses here until the owner decides.
/// Password entry is never auto-filled, whatever the approval setting.
struct AureaApprovalCard: View {
    let category: LocalizedStringKey
    let summary: String
    let target: String
    var allow: () -> Void
    var deny: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(category)
                .font(.caption.weight(.heavy)).textCase(.uppercase)
                .foregroundStyle(Aurea.warn)
            Text(summary).font(.headline)
            Text(target).font(.subheadline).foregroundStyle(Theme.ink2)
            HStack(spacing: 10) {
                Button("Allow", action: allow)
                    .buttonStyle(InstrumentKey(fill: Aurea.gold))
                    .frame(maxWidth: .infinity)
                Button("Stop", action: deny)
                    .buttonStyle(InstrumentKey())
                    .frame(maxWidth: .infinity)
            }
            .font(.subheadline.bold())
            .padding(.top, 4)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Aurea.radius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Aurea.radius, style: .continuous)
            .strokeBorder(Aurea.warn, lineWidth: 1))
        .shadow(color: Aurea.warn.opacity(0.18), radius: 12)
    }
}

/// Emergency stop: always available, independent of approval settings.
struct AureaEmergencyStop: View {
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Text("Emergency stop")
                .font(Theme.Typography.button)
                .frame(maxWidth: .infinity, minHeight: Theme.Size.primary - 16)
        }
        .buttonStyle(InstrumentKey(fill: Theme.stop))
        .accessibilityIdentifier("emergency-stop")
    }
}

#Preview {
    VStack(spacing: 16) {
        HStack { AureaDiamond(); Text("AUREA").font(.headline) }
        AureaStatusPill(state: .working, label: "Working")
        AureaApprovalCard(category: "Send", summary: "Send this post?",
                          target: "Paused before sending", allow: {}, deny: {})
        AureaEmergencyStop {}
    }
    .padding()
}
#endif
