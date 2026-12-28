import SwiftUI

/// Moving plush 3D official characters (2026-12-27).
/// Goma / Vert / Piyo / Gin plush renders bounce and sway in a row;
/// tap a character and it jumps. Honors Reduce Motion.
/// Shown above the affiliate code (gift sheet):
///   Plush3DView()          // full stage
///   Plush3DView(compact: true)
struct Plush3DView: View {
    var compact: Bool = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var jumpIndex: Int? = nil

    private let cast: [(image: String, name: String)] = [
        ("PlushGoma", "Goma"),
        ("PlushVert", "Vert"),
        ("PlushPiyo", "Piyo"),
        ("PlushGin", "Gin"),
    ]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: reduceMotion)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(Array(cast.enumerated()), id: \.offset) { index, member in
                    let phase = t * 2.4 + Double(index) * 1.1
                    let bounce = reduceMotion ? 0 : -abs(sin(phase)) * (compact ? 6 : 10)
                    let sway = reduceMotion ? 0 : sin(phase) * 2.2
                    let jump = jumpIndex == index ? -26.0 : 0.0
                    Image(member.image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: compact ? 72 : 110)
                        .rotationEffect(.degrees(sway), anchor: .bottom)
                        .offset(y: bounce + jump)
                        .shadow(color: .black.opacity(0.45), radius: 6, y: 5)
                        .onTapGesture {
                            guard !reduceMotion else { return }
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.45)) {
                                jumpIndex = index
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.38) {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                                    if jumpIndex == index { jumpIndex = nil }
                                }
                            }
                        }
                        .accessibilityLabel(member.name)
                }
            }
            .padding(.horizontal, 10)
            .padding(.top, compact ? 10 : 16)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity)
            .background(
                RadialGradient(
                    colors: [Color(red: 0.16, green: 0.09, blue: 0.38),
                             Color(red: 0.04, green: 0.06, blue: 0.12)],
                    center: .top, startRadius: 10, endRadius: 320)
            )
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color(red: 0.83, green: 0.69, blue: 0.22).opacity(0.55), lineWidth: 1)
            )
        }
    }
}
