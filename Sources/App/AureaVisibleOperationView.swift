// AUREA Dive visible-operation stage (2026-12-25,
// preparing). An in-app mirror of the real step the
// engine is executing through the external board:
// the cursor glides to the target, a ripple marks the
// tap, and typed text appears character by character.
// iOS gives no way to draw this over another app, so
// the stage lives inside AUREA Dive and says so
// (AureaVisibleOperation.stageNote). Official Vert
// face asset, house navy/gold/violet; no cheap
// stock animation. Reduce Motion stills the glide.
#if !LAB_PAD
import SwiftUI

struct AureaVisibleOperationView: View {
    let action: AureaVisibleAction
    let speed: AureaOperationSpeed
    let emergencyStopped: Bool

    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion
    @State private var cursorX = 0.5
    @State private var cursorY = 0.5
    @State private var rippleOn = false
    @State private var typedCount = 0

    private var moveSeconds: Double {
        reduceMotion ? 0 : Double(speed.cursorMoveMs) / 1000
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            stage
            Text(AureaVisibleOperation.stageNote)
                .font(.caption2)
                .foregroundStyle(Theme.ink2)
                .lineLimit(2)
        }
        .padding(12)
        .background(
            LinearGradient(
                colors: [Aurea.navy, Aurea.card],
                startPoint: .topLeading,
                endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: Aurea.radius,
                                 style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Aurea.radius,
                             style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Aurea.gold, Aurea.violet],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing),
                    lineWidth: 1))
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(AureaVisibleOperation.title)。"
            + action.caption)
        .accessibilityIdentifier("visible-operation-stage")
        .task(id: taskKey) { await play() }
    }

    private var taskKey: String {
        "\(action.step)-\(action.kind.rawValue)-"
            + "\(action.label)-\(action.text)-"
            + "\(speed.rawValue)-\(emergencyStopped)"
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(AureaBrandMark.faceImageName)
                .resizable().scaledToFill()
                .frame(width: 30, height: 30)
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(
                    Aurea.gold, lineWidth: 1.5))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(action.caption)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(speed.label)
                    .font(.caption2)
                    .foregroundStyle(Aurea.muted)
            }
            Spacer(minLength: 0)
            Text(AureaVisibleOperation.preparingLabel)
                .font(.caption2.weight(.bold))
                .padding(.horizontal, 6).padding(.vertical, 2)
                .background(Aurea.warn.opacity(0.22),
                            in: Capsule())
                .foregroundStyle(Aurea.warn)
        }
    }

    private var stage: some View {
        GeometryReader { geo in
            ZStack {
                RoundedRectangle(cornerRadius: 12,
                                 style: .continuous)
                    .fill(Color.white.opacity(0.06))
                RoundedRectangle(cornerRadius: 12,
                                 style: .continuous)
                    .strokeBorder(Theme.hairline,
                                  lineWidth: 0.5)
                targetChip(in: geo.size)
                if action.showsTyping {
                    typingField
                        .padding(.horizontal, 10)
                        .frame(maxHeight: .infinity,
                               alignment: .bottom)
                        .padding(.bottom, 8)
                }
                if action.showsRipple {
                    ripple(in: geo.size)
                }
                cursor(in: geo.size)
            }
        }
        .frame(height: 96)
    }

    /// The named target sits where the cursor is going,
    /// so the owner sees what will be tapped before the
    /// ripple lands. Unnamed steps show no chip.
    @ViewBuilder
    private func targetChip(in size: CGSize) -> some View {
        if !action.label.isEmpty,
           action.kind == .tap || action.kind == .open
            || action.kind == .approval {
            Text(action.label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Aurea.violet.opacity(0.55),
                            in: Capsule())
                .overlay(Capsule().strokeBorder(
                    Aurea.violetSoft, lineWidth: 0.5))
                .position(x: action.cursorX * size.width,
                          y: action.cursorY * size.height)
        }
    }

    private var typingField: some View {
        HStack(spacing: 2) {
            Text(String(action.text.prefix(typedCount)))
                .font(.subheadline)
                .foregroundStyle(.white)
                .lineLimit(1)
                .truncationMode(.head)
            Rectangle()
                .fill(Aurea.gold)
                .frame(width: 2, height: 16)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10).padding(.vertical, 7)
        .background(Color.black.opacity(0.35),
                    in: RoundedRectangle(cornerRadius: 9,
                                         style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 9,
                                  style: .continuous)
            .strokeBorder(Aurea.gold.opacity(0.6),
                          lineWidth: 0.5))
    }

    private func ripple(in size: CGSize) -> some View {
        let shape = AureaVisibleOperation.ripple(
            progress: rippleOn ? 1 : 0)
        return Circle()
            .strokeBorder(Aurea.gold, lineWidth: 2)
            .frame(width: 44, height: 44)
            .scaleEffect(shape.scale)
            .opacity(rippleOn ? shape.opacity : 0)
            .position(x: action.cursorX * size.width,
                      y: action.cursorY * size.height)
    }

    private func cursor(in size: CGSize) -> some View {
        Image(systemName: "cursorarrow")
            .font(.system(size: 22, weight: .semibold))
            .foregroundStyle(
                emergencyStopped || action.kind == .stopped
                    ? Aurea.muted : Aurea.gold)
            .shadow(color: Aurea.gold.opacity(0.55),
                    radius: 5)
            .position(x: cursorX * size.width,
                      y: cursorY * size.height)
            .accessibilityHidden(true)
    }

    /// Play one step: glide, ripple on tap, reveal typed
    /// text per character. A new action cancels this
    /// task (task id), so a stale step never finishes
    /// painting over the current one.
    private func play() async {
        typedCount = 0
        rippleOn = false
        guard !emergencyStopped,
              action.kind != .stopped else {
            withAnimation(.easeOut(duration: moveSeconds)) {
                cursorX = 0.5
                cursorY = 0.5
            }
            return
        }
        if action.kind == .swipe {
            withAnimation(.easeInOut(duration: moveSeconds)) {
                cursorX = 0.5
                cursorY = 0.68
            }
            try? await Task.sleep(for: .milliseconds(
                speed.cursorMoveMs))
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: moveSeconds)) {
                cursorY = 0.32
            }
            return
        }
        withAnimation(.easeInOut(duration: moveSeconds)) {
            cursorX = action.cursorX
            cursorY = action.cursorY
        }
        if action.showsRipple {
            try? await Task.sleep(for: .milliseconds(
                reduceMotion ? 0 : speed.cursorMoveMs))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(
                duration: Double(speed.rippleMs) / 1000)) {
                rippleOn = true
            }
        }
        if action.showsTyping {
            for count in 1...action.text.count {
                try? await Task.sleep(for: .milliseconds(
                    reduceMotion ? 0 : speed.typeCharMs))
                guard !Task.isCancelled else { return }
                typedCount = count
            }
        }
    }
}
#endif
