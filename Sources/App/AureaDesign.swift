#if !LAB_PAD
import SwiftUI
import AVFoundation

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

/// 戻る導線の共通クローム (2026-12-27 ユーザー指摘
/// 「スマホAIで戻るのができない」): every sheet gets a
/// visible top-left 戻る button that dismisses via the
/// environment (works even if a close closure is stale),
/// a visible drag indicator for swipe-down, and
/// interactive dismiss explicitly enabled. Applied to
/// every sheet screen; approval sheet keeps its own
/// interactiveDismissDisabled(true) on purpose.
struct AureaSheetChrome: ViewModifier {
    @Environment(\.dismiss) private var dismiss
    func body(content: Content) -> some View {
        content
            .overlay(alignment: .topLeading) {
                Button {
                    dismiss()
                } label: {
                    HStack(spacing: 2) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 15,
                                          weight: .bold))
                        Text("戻る")
                            .font(.system(size: 15,
                                          weight: .bold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 44)
                    .background(Capsule().fill(
                        Aurea.card.opacity(0.92)))
                    .overlay(Capsule().strokeBorder(
                        Aurea.line, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .padding(.leading, 10)
                .padding(.top, 6)
                .accessibilityIdentifier("sheet-back")
                .accessibilityLabel("戻る")
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
            .interactiveDismissDisabled(false)
    }
}

extension View {
    func aureaSheetChrome() -> some View {
        modifier(AureaSheetChrome())
    }
}


/// Poster image card (2026-12-28): dedicated art, official
/// cast + chunky gold type + violet radial burst, 16:9.
struct AureaPosterCard: View {
    let imageName: String
    let label: String
    var height: CGFloat = 168
    var body: some View {
        Image(imageName)
            .resizable()
            .scaledToFill()
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .clipped()
            .clipShape(RoundedRectangle(
                cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(
                cornerRadius: 20, style: .continuous)
                .strokeBorder(Aurea.gold, lineWidth: 1))
            .shadow(color: Aurea.violet.opacity(0.35),
                    radius: 12)
            .accessibilityLabel(label)
    }
}

/// Neon section card: navy gradient + violet edge.
struct AureaNeonCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 20,
                                 style: .continuous)
                    .fill(LinearGradient(
                        colors: [Aurea.card, Aurea.navy],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing)))
            .overlay(RoundedRectangle(
                cornerRadius: 20, style: .continuous)
                .strokeBorder(Aurea.violet.opacity(0.65),
                              lineWidth: 1))
    }
}

extension View {
    func aureaNeonCard() -> some View {
        modifier(AureaNeonCard())
    }
}

/// Message sounds (2026-12-28): fully original short soft
/// tones generated in-house. Default ON, quiet; toggle in
/// the open-chat safety section. No third-party sound.
enum AureaMessageSounds {
    static let key = "aurea_message_sounds_enabled"
    static var enabled: Bool {
        UserDefaults.standard.object(forKey: key) as? Bool
            ?? true
    }
    private static var player: AVAudioPlayer?
    static func playSend() { play("aurea_send") }
    static func playReceive() { play("aurea_receive") }
    private static func play(_ name: String) {
        guard enabled,
              let url = Bundle.main.url(
                forResource: name, withExtension: "wav")
        else { return }
        player = try? AVAudioPlayer(contentsOf: url)
        player?.volume = 0.35
        player?.play()
    }
}

#endif
