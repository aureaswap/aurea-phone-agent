// AUREA Dive build 61: ReplayKit screen-share sheet.
// Start/stop are always the user's own system-picker tap;
// this sheet only shows state, the picker, a caution and
// the newest on-device frame preview. The existing
// ScreenCaptureKit path (ScreenFeed) is unchanged.
#if !LAB_PAD
import SwiftUI
import ReplayKit

struct AureaBroadcastPicker: UIViewRepresentable {
    func makeUIView(context: Context)
        -> RPSystemBroadcastPickerView {
        let picker = RPSystemBroadcastPickerView(
            frame: CGRect(x: 0, y: 0, width: 220, height: 52))
        picker.preferredExtension =
            AureaBroadcastCopy.extensionBundleId
        picker.showsMicrophoneButton = false
        return picker
    }
    func updateUIView(
        _ uiView: RPSystemBroadcastPickerView,
        context: Context) {}
}

@MainActor
final class AureaBroadcastState: ObservableObject {
    @Published private(set) var phase:
        AureaBroadcastCopy.Phase = .notStarted
    @Published private(set) var frame: Image?
    @Published private(set) var frameUpdatedAt: Date?
    private var timer: Timer?

    private var container: URL? {
        FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier:
                AureaBroadcastCopy.appGroup)
    }

    func startPolling() {
        refresh()
        timer?.invalidate()
        timer = Timer.scheduledTimer(
            withTimeInterval: 2, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
    }

    func stopPolling() {
        timer?.invalidate()
        timer = nil
    }

    func refresh() {
        guard let container else {
            phase = .notStarted
            return
        }
        let stateText = try? String(
            contentsOf: container.appendingPathComponent(
                "state.txt"), encoding: .utf8)
        let frameURL = container.appendingPathComponent(
            "latest-frame.jpg")
        let modified = (try? FileManager.default
            .attributesOfItem(atPath: frameURL.path))?[
                .modificationDate] as? Date
        frameUpdatedAt = modified
        phase = AureaBroadcastCopy.phase(
            stateText: stateText,
            frameAgeSeconds: modified.map {
                Date().timeIntervalSince($0)
            })
        if phase == .sharing || phase == .paused,
           let data = try? Data(contentsOf: frameURL),
           let ui = UIImage(data: data) {
            frame = Image(uiImage: ui)
        } else if phase != .sharing {
            frame = nil
        }
    }
}

struct AureaBroadcastShareView: View {
    @StateObject private var state = AureaBroadcastState()
    @State private var showStopGuide = false
    var close: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    Image(systemName: "rectangle.on.rectangle")
                        .foregroundStyle(Aurea.gold)
                    Text(AureaBroadcastCopy.title)
                        .font(.headline)
                        .foregroundStyle(Theme.ink)
                    Text("準備中")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Aurea.warn.opacity(0.18),
                                    in: Capsule())
                        .foregroundStyle(Aurea.warn)
                }
                HStack(spacing: 8) {
                    Circle()
                        .fill(state.phase == .sharing
                              ? Theme.stop : Theme.socket)
                        .frame(width: 10, height: 10)
                    Text(AureaBroadcastCopy.statusLabel(
                        state.phase))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.ink)
                        .accessibilityIdentifier(
                            "broadcast-status")
                }
                Text(AureaBroadcastCopy.guide)
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                Text(AureaBroadcastCopy.caution)
                    .font(.footnote)
                    .foregroundStyle(Aurea.warn)
                AureaBroadcastPicker()
                    .frame(width: 220, height: 52)
                    .accessibilityIdentifier(
                        "broadcast-picker")
                if let frame = state.frame {
                    frame.resizable().scaledToFit()
                        .frame(maxWidth: 260, maxHeight: 260)
                        .clipShape(RoundedRectangle(
                            cornerRadius: 16))
                        .accessibilityIdentifier(
                            "broadcast-frame")
                    if let updated = state.frameUpdatedAt {
                        Text("最新フレーム: \(updated.formatted(date: .omitted, time: .standard))（端末内のみ）")
                            .font(.caption)
                            .foregroundStyle(Theme.ink2)
                    }
                }
                Button("停止のしかた") {
                    showStopGuide = true
                }
                .frame(maxWidth: .infinity, minHeight: 48)
                .accessibilityIdentifier("broadcast-stop-guide")
                Button("閉じる", action: close)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(Theme.ink2)
            }
            .padding(20)
        }
        .background(Theme.paper)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .accessibilityIdentifier("broadcast-sheet")
        .onAppear { state.startPolling() }
        .onDisappear { state.stopPolling() }
        .alert("画面共有の停止", isPresented: $showStopGuide) {
            Button("分かりました", role: .cancel) {}
        } message: {
            Text(AureaBroadcastCopy.stopGuide)
        }
    }
}
#endif
