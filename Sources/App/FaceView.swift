#if !LAB_PAD
import SwiftUI

@MainActor
final class MuseDisplay {
    static let shared = MuseDisplay()
    private var clock = MuseClock()
    private let start = CACurrentMediaTime()
    weak var session: PilotSession?
    private var last: (face: AgentFace, image: CGImage)?
    var time: Double { CACurrentMediaTime() - start }

    func tap() { clock.tap(at: time) }

    func live(_ fallback: @autoclosure () -> AgentFace) -> (face: AgentFace, image: CGImage) {
        let now = time
        if clock.hasFrame(at: now), let last { return last }
        let face = session?.displayFace ?? fallback()
        // The pilot finds the pointer by comparing screen frames (PilotSession.screenInUse): hold a calm still meanwhile.
        if session?.screenInUse == true { return (face, AgentFacePainter.still(face)) }
        var native = clock.pose(face, at: now).native
        live_render(&native)
        let frame = (face, AgentFacePainter.bitmap(live_cell))
        last = frame
        return frame
    }
}

extension PilotSession {
    var displayFace: AgentFace {
        let talk = AgentFace.at(MuseDisplay.shared.time, phase: talker.state,
                                ready: talker.preparedHere && talker.micOpen, speaking: talker.speaking, level: talker.level)
        var turn = talk
        if MusePose.followsPhase(talking: talker.state != .idle || talker.speaking, bubbleOut: bubble.active,
                                 pilotBusy: phase != .idle && phase != .ready && phase != .waiting) {
            turn = HomeStage.face(for: phase)
            turn.caption = talk.caption
        }
        var face = WorkCue.face(turn, overlay: workSignal.overlay, phase: talker.state)
        if face.result != nil { face.resultID = workSignal.resultID }
        if face.mood == .working { face.ring = stepProgress }
        return face
    }
}

/// AUREA's face: Vert, the green dragon (official logo art). The state stays readable without the old
/// pixel robot: off is dimmed and desaturated, idle is full colour with a green ring, listening and
/// speaking pulse, thinking shows a turning violet arc, working fills a green progress arc, error is red.
struct FaceView: View {
    let face: AgentFace
    let size: CGFloat
    var still = false
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var visible = false

    private var pose: MusePose { MusePose(face) }
    private var mode: MusePose.Mode { pose.mode }
    private var working: Bool { pose.working }

    private var ringColor: Color {
        if working { return Color(red: 0.16, green: 0.78, blue: 0.42) }
        switch mode {
        case .off: return Color.white.opacity(0.35)
        case .idle: return Color(red: 0.16, green: 0.78, blue: 0.42)
        case .listening: return Aurea.gold
        case .boot, .thinking: return Aurea.violet
        case .speaking: return Aurea.gold
        case .error: return Color(red: 0.92, green: 0.3, blue: 0.3)
        }
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.05, paused: still || reduce || !visible || phase != .active)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let pulse = still || reduce ? 0.0 : sin(t * 6)
            ZStack {
                Image("VertFace").resizable().scaledToFill()
                    .saturation(mode == .off ? 0.2 : 1)
                    .brightness(mode == .off ? -0.28 : 0)
                    .scaleEffect(mode == .speaking ? 1 + 0.015 * pulse : 1)
                ring(at: t)
                if mode == .off {
                    Image(systemName: "moon.zzz.fill")
                        .font(.system(size: max(14, size * 0.11), weight: .bold))
                        .foregroundStyle(Color.white.opacity(0.85))
                        .shadow(color: .black.opacity(0.7), radius: 4)
                        .offset(x: size * 0.3, y: -size * 0.3)
                }
            }
        }
        .frame(width: size, height: size)
        .background(Color(red: 0.02, green: 0.05, blue: 0.14))
        .clipped()
        .onScrollVisibilityChange(threshold: 0.01) { visible = $0 }
        .accessibilityHidden(true)
    }

    @ViewBuilder private func ring(at t: Double) -> some View {
        let inset = max(3, size * 0.02)
        let width = max(3, size * 0.022)
        if working {
            Circle().trim(from: 0, to: max(0.04, min(1, face.ring)))
                .stroke(ringColor, style: StrokeStyle(lineWidth: width, lineCap: .round))
                .rotationEffect(.degrees(-90)).padding(inset)
            Circle().stroke(ringColor.opacity(0.25), lineWidth: width).padding(inset)
        } else if mode == .thinking || mode == .boot {
            Circle().trim(from: 0, to: 0.3)
                .stroke(ringColor, style: StrokeStyle(lineWidth: width, lineCap: .round))
                .rotationEffect(.degrees(still || reduce ? -90 : t.truncatingRemainder(dividingBy: 1.2) / 1.2 * 360))
                .padding(inset)
            Circle().stroke(ringColor.opacity(0.25), lineWidth: width).padding(inset)
        } else if mode == .listening {
            Circle().stroke(ringColor.opacity(0.45 + 0.55 * min(1, max(0, face.ring))),
                            lineWidth: width + CGFloat(min(1, max(0, face.ring))) * width)
                .padding(inset)
        } else if mode == .speaking {
            Circle().stroke(ringColor.opacity(0.65 + 0.35 * abs(sin(t * 6))), lineWidth: width).padding(inset)
        } else if mode == .off {
            Circle().stroke(ringColor, style: StrokeStyle(lineWidth: width, dash: [6, 6])).padding(inset)
        } else {
            Circle().stroke(ringColor.opacity(0.9), lineWidth: width).padding(inset)
        }
    }
}

struct DisplayStrip: View {
    let face: AgentFace
    var expiry: String?
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.scenePhase) private var phase
    @Environment(\.dynamicTypeSize) private var type
    private var pose: MusePose { MusePose(face) }
    private var color: Color { Color(cgColor: pose.accent) }

    var body: some View {
        Group {
            if type.isAccessibilitySize {
                VStack(spacing: 8) {
                    HStack(spacing: 8) { mode; Spacer(minLength: 0); meter }
                    legend.frame(maxWidth: .infinity, alignment: .trailing)
                }
            } else {
                HStack(spacing: 8) {
                    mode
                    Spacer(minLength: 0)
                    meter
                    Spacer(minLength: 0)
                    legend
                }
            }
        }
        .minimumScaleFactor(0.45)
        .font(Theme.mono).monospacedDigit().foregroundStyle(.white).lineLimit(1)
        .accessibilityHidden(true)
    }

    private var mode: some View {
        HStack(spacing: 8) {
            LED(color: color, lit: pose.mode != .off)
            Text(pose.working ? "working" : String(describing: pose.mode))
        }
    }

    private var legend: some View {
        Text(verbatim: expiry.map { "until \($0)" } ?? "AUREA").foregroundStyle(Aurea.gold.opacity(0.9))
    }

    private var meter: some View {
        let chase = pose.mode == .thinking && !pose.working && !reduce && phase == .active
            && MuseDisplay.shared.session?.screenInUse != true
        let level = pose.working ? face.ring : pose.level
        let count = reduce && !pose.working ? (pose.mode == .off ? 0 : 1) : Int((level * 8).rounded())
        return TimelineView(.animation(minimumInterval: 0.22, paused: !chase)) { context in
            let cursor = Int(context.date.timeIntervalSinceReferenceDate / 0.22) % 8
            HStack(spacing: 3) {
                ForEach(0..<8) { i in
                    let lit = chase ? i == cursor : i < count
                    RoundedRectangle(cornerRadius: 1)
                        .fill(lit ? color : Color.white.opacity(0.23))
                        .frame(width: 5, height: 9)
                        .shadow(color: lit ? color.opacity(0.6) : .clear, radius: 3)
                }
            }
        }
        .frame(width: 61, height: 10).accessibilityHidden(true)
    }
}

extension GeometryProxy {
    var reservedBottom: CGFloat {
        let height = size.height + safeAreaInsets.top + safeAreaInsets.bottom
        return max(0, Theme.bottomReserve * height - safeAreaInsets.bottom)
    }
}
#endif
