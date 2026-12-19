// VertStageView.swift — AUREA Dive iPhone app (build 15, preparing).
//
// Vert, the green dragon, as the face of the agent: the official
// VertFace artwork is shown as-is (never redrawn) and only its
// motion changes with the agent state — breathing while idle,
// pulsing while listening, swaying while thinking, bobbing while
// working, calling for attention while approval is pending,
// bouncing once on completion, and holding still (dimmed) when
// stopped. Reduce Motion turns every motion off.
//
//   Approval defaults, the emergency stop, the password-typing ban
//   and every other safety default are untouched by this view.
#if !LAB_PAD
import SwiftUI

enum VertState: Equatable {
    case idle        // 待機: breathing
    case listening   // 聞き取り: pulse
    case thinking    // 考え中: sway
    case working     // 操作中: working bob
    case approval    // 承認待ち: attention
    case done        // 完了: one bounce
    case stopped     // 停止: still, dimmed

    var label: String {
        switch self {
        case .idle: "待機中"
        case .listening: "聞き取り中…話してください"
        case .thinking: "考え中…"
        case .working: "操作中…"
        case .approval: "承認待ち"
        case .done: "完了"
        case .stopped: "停止中"
        }
    }

    var ringColor: Color {
        switch self {
        case .idle: Color(red: 0.16, green: 0.78, blue: 0.42)
        case .listening, .done: Aurea.gold
        case .thinking: Aurea.violet
        case .working: Color(red: 0.16, green: 0.78, blue: 0.42)
        case .approval: Aurea.warn
        case .stopped: Color.white.opacity(0.35)
        }
    }

    /// Map the instruction screen's existing signals onto a state.
    /// Emergency stop wins over everything; approval wins over work.
    static func from(listening: Bool, running: Bool, thinking: Bool = false,
                     approvalPending: Bool, emergencyStopped: Bool,
                     status: String) -> VertState {
        if emergencyStopped { return .stopped }
        if approvalPending { return .approval }
        if listening { return .listening }
        if running { return thinking ? .thinking : .working }
        if status.hasPrefix("完了") { return .done }
        if status.hasPrefix("停止") || status.hasPrefix("緊急停止") { return .stopped }
        return .idle
    }
}

struct VertStageView: View {
    let state: VertState
    var detail: String = ""
    var size: CGFloat = 184
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var doneSince: Date?

    var body: some View {
        VStack(spacing: 10) {
            TimelineView(.animation(minimumInterval: 0.04,
                                    paused: reduceMotion || state == .stopped
                                        || scenePhase != .active)) { context in
                let t = context.date.timeIntervalSinceReferenceDate
                ZStack {
                    // Soft glow behind Vert, tinted by state.
                    Circle()
                        .fill(state.ringColor.opacity(state == .stopped ? 0.05 : 0.22))
                        .blur(radius: 26)
                        .scaleEffect(glowScale(at: t))
                    Image("VertFace")
                        .resizable().scaledToFill()
                        .saturation(state == .stopped ? 0.2 : 1)
                        .brightness(state == .stopped ? -0.28 : 0)
                        .clipShape(Circle())
                        .scaleEffect(scale(at: t))
                        .rotationEffect(.degrees(tilt(at: t)))
                        .offset(y: bob(at: t, now: context.date))
                    ring(at: t)
                    if state == .approval {
                        Image(systemName: "exclamationmark.circle.fill")
                            .font(.system(size: max(20, size * 0.16), weight: .bold))
                            .foregroundStyle(Aurea.warn)
                            .background(Circle().fill(Aurea.navy).padding(2))
                            .offset(x: size * 0.36, y: -size * 0.36)
                    }
                    if state == .stopped {
                        Image(systemName: "moon.zzz.fill")
                            .font(.system(size: max(16, size * 0.12), weight: .bold))
                            .foregroundStyle(Color.white.opacity(0.85))
                            .shadow(color: .black.opacity(0.7), radius: 4)
                            .offset(x: size * 0.34, y: -size * 0.34)
                    }
                }
                .frame(width: size, height: size)
            }
            Text(state.label)
                .font(.title3.weight(.bold))
                .foregroundStyle(Theme.ink)
                .accessibilityIdentifier("vert-state")
            if !detail.isEmpty, detail != state.label {
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .onChange(of: state) { _, new in
            doneSince = new == .done ? Date() : nil
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("緑の龍ヴェルト、\(state.label)")
    }

    // MARK: - Motion (all amplitudes are zero under Reduce Motion)

    private func scale(at t: Double) -> Double {
        guard !reduceMotion else { return 1 }
        switch state {
        case .idle: return 1 + 0.02 * sin(t * 1.6)          // breathing
        case .listening: return 1 + 0.05 * sin(t * 7)        // pulse
        case .thinking: return 1 + 0.015 * sin(t * 2.2)
        case .working: return 1 + 0.03 * sin(t * 5)
        case .approval: return 1 + 0.06 * abs(sin(t * 4.5))  // attention
        case .done, .stopped: return 1
        }
    }

    private func tilt(at t: Double) -> Double {
        guard !reduceMotion else { return 0 }
        switch state {
        case .thinking: return 3.5 * sin(t * 2.2)   // sway
        case .working: return 2.5 * sin(t * 5)      // working tilt
        default: return 0
        }
    }

    private func bob(at t: Double, now: Date) -> Double {
        guard !reduceMotion else { return 0 }
        switch state {
        case .idle: return 3 * sin(t * 1.6)
        case .working: return -4 * abs(sin(t * 5))
        case .done:
            // One decaying bounce, about 1.2 seconds.
            guard let doneSince else { return 0 }
            let e = now.timeIntervalSince(doneSince)
            guard e < 1.2 else { return 0 }
            return -16 * abs(sin(e * .pi * 2.5)) * (1 - e / 1.2)
        default: return 0
        }
    }

    private func glowScale(at t: Double) -> Double {
        guard !reduceMotion else { return 1 }
        switch state {
        case .listening, .approval: return 1.05 + 0.1 * abs(sin(t * 5))
        case .idle: return 1 + 0.04 * sin(t * 1.6)
        default: return 1.02
        }
    }

    @ViewBuilder private func ring(at t: Double) -> some View {
        let width = max(3, size * 0.024)
        switch state {
        case .thinking:
            Circle().trim(from: 0, to: 0.3)
                .stroke(state.ringColor,
                        style: StrokeStyle(lineWidth: width, lineCap: .round))
                .rotationEffect(.degrees(reduceMotion ? -90
                                         : t.truncatingRemainder(dividingBy: 1.2) / 1.2 * 360))
            Circle().stroke(state.ringColor.opacity(0.25), lineWidth: width)
        case .working:
            Circle()
                .stroke(state.ringColor,
                        style: StrokeStyle(lineWidth: width, lineCap: .round,
                                           dash: [10, 7]))
                .rotationEffect(.degrees(reduceMotion ? 0
                                         : t.truncatingRemainder(dividingBy: 2.4) / 2.4 * 360))
        case .listening:
            Circle().stroke(state.ringColor
                                .opacity(0.55 + 0.45 * abs(sin(t * 7))),
                            lineWidth: width + 2 * abs(sin(t * 7)))
        case .approval:
            Circle().stroke(state.ringColor,
                            lineWidth: width + 2.5 * abs(sin(t * 4.5)))
        case .stopped:
            Circle().stroke(state.ringColor,
                            style: StrokeStyle(lineWidth: width, dash: [6, 6]))
        case .idle, .done:
            Circle().stroke(state.ringColor.opacity(0.9), lineWidth: width)
        }
    }
}

/// One conversation bubble: the user's instruction on the right,
/// AUREA's reply on the left, under the dragon stage.
struct VertBubble: View {
    let text: String
    var isUser = false

    var body: some View {
        HStack {
            if isUser { Spacer(minLength: 40) }
            Text(text)
                .font(.subheadline)
                .foregroundStyle(isUser ? Color.black : Theme.ink)
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(isUser ? Aurea.gold : Theme.surface,
                            in: RoundedRectangle(cornerRadius: 18,
                                                 style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(isUser ? Color.clear : Theme.hairline,
                                  lineWidth: 0.5))
            if !isUser { Spacer(minLength: 40) }
        }
        .frame(maxWidth: .infinity,
               alignment: isUser ? .trailing : .leading)
    }
}

#Preview {
    VStack(spacing: 16) {
        VertStageView(state: .working, detail: "メモを開いて入力しています")
        VertBubble(text: "メモを開いてテストと入力して", isUser: true)
        VertBubble(text: "承知しました。メモを開きます。")
    }
    .padding()
    .background(Aurea.navy)
}
#endif
