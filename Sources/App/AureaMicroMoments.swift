import SwiftUI

/// Press feedback for AUREA micro moments: brief shrink
/// on touch, opacity-only when Reduce Motion is on.
struct AureaMicroPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduce
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(reduce ? 1 : (configuration.isPressed ? 0.94 : 1))
            .opacity(configuration.isPressed ? 0.82 : 1)
            .animation(reduce ? .easeOut(duration: 0.12)
                              : .spring(response: 0.22, dampingFraction: 0.7),
                       value: configuration.isPressed)
    }
}

extension View {
    /// One-shot pop/rise when the view appears (stamp,
    /// message, panel). Reduce Motion: fade only.
    func aureaMicroAppear(_ kind: AureaMicro = .msgRise) -> some View {
        modifier(AureaMicroAppear(kind: kind))
    }
}

private struct AureaMicroAppear: ViewModifier {
    let kind: AureaMicro
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var shown = false
    func body(content: Content) -> some View {
        content
            .scaleEffect(reduce || shown ? 1 : 0.9)
            .offset(y: reduce || shown ? 0 : 8)
            .opacity(shown ? 1 : 0)
            .onAppear {
                withAnimation(reduce
                    ? .easeOut(duration: 0.15)
                    : .spring(response: kind.duration,
                              dampingFraction: 0.72)) {
                    shown = true
                }
            }
    }
}
