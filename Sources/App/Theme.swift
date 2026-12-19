#if !LAB_PAD
import SwiftUI

/// App-only tokens. Avatar and Live Activity colours live with AgentFacePainter: the widget cannot read this file.
enum Theme {
    static let paper = adaptive(0xEEF0FA, 0x0A0F1E)
    static let surface = adaptive(0xF7F7FC, 0x182040)
    static let key = adaptive(0xFFFFFF, 0x232C52)
    static let ink = adaptive(0x11142B, 0xF4F2FF)
    static let ink2 = adaptive(0x4B4F6E, 0xA7ACC2)
    static let hairline = adaptive(0xC9CBE8, 0x39415F)
    static let hero = rgb(0xFFD700)
    static let stop = rgb(0xF03A2E)
    static let caution = ink
    static let socket = rgb(0x757575)
    static let signal = rgb(0x21854D)
    static let listen = rgb(0x31C66B)
    static let night = Color(cgColor: AgentFacePainter.Palette.night)
    static let mono = Font.system(.caption, design: .monospaced, weight: .medium)

    enum Space {
        static let xs: CGFloat = 4, s: CGFloat = 8, m: CGFloat = 12, l: CGFloat = 16, xl: CGFloat = 24, xxl: CGFloat = 32
        static let side: CGFloat = 24
    }
    enum Size {
        static let setupFace: CGFloat = 80
        static let primary: CGFloat = 56, tap: CGFloat = 44
    }
    /// The share sheet is closed by a click at 0.9 of the height (ShareStartup.backdrop, UI tests at 0.93) and the
    /// return swipe runs along the bottom edge: nothing tappable below 0.84 on home and the talk screen.
    static let bottomReserve: CGFloat = 0.16
    static let fade = Animation.easeOut(duration: 0.25)

    enum Typography {
        static let homePhase = Font.title2.weight(.bold)
        static let homeNote = Font.subheadline
        static let small = Font.footnote
        static let button = Font.headline
        static let talkTitle = Font.largeTitle.bold()
        static let talkDetail = Font.body
        static let talkReply = Font.title3
        static let raw = Font.system(.caption, design: .monospaced)
    }

    private static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(rgb(dark)) : UIColor(rgb(light)) })
    }

    private static func rgb(_ hex: UInt32) -> Color {
        Color(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
    }
}

struct InstrumentKey: ButtonStyle {
    var fill: Color?
    @Environment(\.colorScheme) private var scheme
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        configuration.label
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16).padding(.vertical, 8).frame(minHeight: 44)
            .foregroundStyle(fill == nil ? Theme.ink : .black)
            .background(fill ?? Theme.key, in: shape)
            .overlay(shape.strokeBorder(fill == nil ? Theme.hairline : .black.opacity(0.12), lineWidth: 0.5))
            .overlay(shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.16), .clear], startPoint: .top,
                                                       endPoint: .center), lineWidth: 1))
            .background {
                if !configuration.isPressed {
                    shape.fill(.black.opacity(scheme == .dark ? 0.9 : 0.24)).offset(y: 3)
                    if scheme == .dark { shape.fill(.white.opacity(0.24)).offset(y: 1.5) }
                }
            }
            .offset(y: configuration.isPressed ? 1 : 0)
            .opacity(enabled ? 1 : 0.5)
            .sensoryFeedback(.impact(weight: .light), trigger: configuration.isPressed) { _, down in down }
    }
}

struct LED: View {
    let color: Color
    var lit = true
    var body: some View {
        Circle().fill(lit ? color : Theme.socket).frame(width: 8, height: 8)
            .overlay(Circle().fill(.black.opacity(lit ? 0 : 0.65)).padding(2))
            .shadow(color: lit ? color.opacity(0.65) : .clear, radius: 4)
    }
}

struct ActionRow: View {
    let title: LocalizedStringKey
    init(_ title: LocalizedStringKey) { self.title = title }
    var body: some View {
        HStack {
            Text(title).multilineTextAlignment(.leading)
            Spacer()
            Image(systemName: "arrow.up.right").font(Theme.mono)
                .padding(6).background(Theme.key, in: RoundedRectangle(cornerRadius: 6))
                .accessibilityHidden(true)
        }
    }
}

/// A list section's heading: a fixed mono code ("01  status") and its title in the reader's language.
struct SectionHeading: View {
    let code: String
    let title: LocalizedStringKey
    var body: some View {
        HStack(spacing: 0) {
            Text(verbatim: code + "   ")
            Text(title)
        }.font(Theme.mono).foregroundStyle(Theme.ink2).textCase(nil)
    }
}

extension View {
    func scrollBoundary(_ color: Color) -> some View {
        overlay(alignment: .top) {
            LinearGradient(colors: [color.opacity(0), color], startPoint: .top, endPoint: .bottom)
                .frame(height: 16).offset(y: -16).allowsHitTesting(false)
        }
    }

    func module() -> some View {
        padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
#endif
