// AUREA Dive build 61: ReplayKit screen-share sheet.
// Start/stop are always the user's own system-picker tap;
// this sheet only shows state, the picker, a caution and
// the newest on-device frame preview. The existing
// ScreenCaptureKit path (ScreenFeed) is unchanged.
#if !LAB_PAD
import SwiftUI
import UIKit
import ReplayKit
import Vision
import ImageIO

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

    private var container: URL? {
        FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier:
                AureaBroadcastCopy.appGroup)
    }


    /// Raw newest frame bytes for the gated AI path.
    /// Never logged; secret-screen frames are deleted.
    func frameData() -> Data? {
        guard let container else { return nil }
        return try? Data(contentsOf: container
            .appendingPathComponent("latest-frame.jpg"))
    }

    func deleteFrameFile() {
        guard let container else { return }
        try? FileManager.default.removeItem(
            at: container.appendingPathComponent(
                "latest-frame.jpg"))
        frame = nil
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
    @ObservedObject private var safety = AureaSafety.shared
    @AppStorage(AureaScreenShareAI.consentKey)
    private var aiConsent = false
    @State private var showStopGuide = false
    @State private var question = ""
    @State private var aiStatus = ""
    @State private var aiReply = ""
    @State private var aiSending = false
    @State private var showSendApproval = false
    @State private var lastSentAt: Date?
    @State private var lastSentHash: String?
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
                ForEach(Array(AureaBroadcastCopy.steps
                    .enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: 8) {
                        Text("\(index + 1)")
                            .font(.caption.weight(.bold))
                            .frame(width: 20, height: 20)
                            .background(Aurea.gold.opacity(0.2),
                                        in: Circle())
                            .foregroundStyle(Theme.ink)
                        Text(step)
                            .font(.subheadline)
                            .foregroundStyle(Theme.ink2)
                    }
                }
                Text(AureaBroadcastCopy.nextActionLabel(
                    state.phase))
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Aurea.gold)
                    .accessibilityIdentifier(
                        "broadcast-next-action")
                Text(AureaBroadcastCopy.otherAppGuide)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                Text(AureaBroadcastCopy.returnGuide)
                    .font(.footnote)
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
                        Text(AureaBroadcastCopy
                            .frameFreshnessLabel(
                                ageSeconds: Date()
                                    .timeIntervalSince(updated))
                            + ": \(updated.formatted(date: .omitted, time: .standard))")
                            .font(.caption)
                            .foregroundStyle(Theme.ink2)
                    }
                }
                Divider()
                Text(AureaScreenShareAI.title)
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                Toggle(AureaScreenShareAI.consentLabel,
                       isOn: $aiConsent)
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink)
                    .accessibilityIdentifier(
                        "broadcast-ai-consent")
                Text(AureaScreenShareAI.consentNote)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                TextField("AIへの質問（空なら画面の説明）",
                          text: $question)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier(
                        "broadcast-ai-question")
                Button(aiSending ? "AIに聞いています…"
                       : AureaScreenShareAI.askLabel) {
                    Task { await askAI(approved: false) }
                }
                .frame(maxWidth: .infinity, minHeight: 48)
                .disabled(aiSending
                          || safety.emergencyStopped)
                .accessibilityIdentifier("broadcast-ai-ask")
                if safety.emergencyStopped {
                    Text("緊急停止中のためAIへ送りません")
                        .font(.footnote)
                        .foregroundStyle(Aurea.warn)
                }
                if !aiStatus.isEmpty {
                    Text(aiStatus)
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                        .accessibilityIdentifier(
                            "broadcast-ai-status")
                }
                if !aiReply.isEmpty {
                    Text(aiReply)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink)
                        .accessibilityIdentifier(
                            "broadcast-ai-reply")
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
        .task {
            while !Task.isCancelled {
                state.refresh()
                try? await Task.sleep(for: .seconds(2))
            }
        }
        .alert("画面共有の停止", isPresented: $showStopGuide) {
            Button("分かりました", role: .cancel) {}
        } message: {
            Text(AureaBroadcastCopy.stopGuide)
        }
        .alert("画面をAIへ送りますか？",
               isPresented: $showSendApproval) {
            Button("送る") {
                Task { await askAI(approved: true) }
            }
            Button("やめる", role: .cancel) {
                aiStatus = "送信をやめました"
            }
        } message: {
            Text("縮小した今の画面1枚だけをAIへ送ります。"
                 + "パスワードや認証コードの画面では送りません。")
        }
    }

    /// Gated send: consent (default OFF) -> emergency
    /// stop -> sharing -> on-device OCR secret check
    /// (frame deleted, nothing sent/logged) -> approval
    /// -> throttle/dedupe/size -> one JPEG to the server.
    private func askAI(approved: Bool) async {
        guard !aiSending else { return }
        state.refresh()
        guard let raw = state.frameData() else {
            aiStatus = AureaScreenShareAI.Decision
                .notSharing.label
            return
        }
        aiSending = true
        defer { aiSending = false }
        let ocr = await Self.ocrText(raw)
        let secret = AureaScreenShareAI
            .isSecretScreen(ocrText: ocr)
        if secret { state.deleteFrameFile() }
        let jpeg = Self.shrunkJPEG(raw) ?? raw
        let hash = AureaScreenShareAI.frameHash(jpeg)
        let decision = AureaScreenShareAI.decide(.init(
            consentOn: aiConsent,
            sharing: state.phase == .sharing,
            emergencyStopped: safety.emergencyStopped,
            approvalRequired:
                safety.approvalOn[.send] == true,
            approved: approved,
            secretScreen: secret,
            frameAgeSeconds: state.frameUpdatedAt.map {
                Date().timeIntervalSince($0)
            },
            secondsSinceLastSend: lastSentAt.map {
                Date().timeIntervalSince($0)
            },
            frameHash: hash,
            lastSentHash: lastSentHash,
            frameBytes: jpeg.count,
            signedIn: AureaKeychain.signedIn))
        switch decision {
        case .needsApproval:
            showSendApproval = true
        case .ok:
            aiStatus = "AIに聞いています…"
            let reply = await AureaServerClient()
                .screenShareAsk(question: question,
                                jpeg: jpeg)
            if let reply, !reply.isEmpty {
                lastSentAt = Date()
                lastSentHash = hash
                aiReply = reply
                aiStatus = "AIの返事です（画面は保存されません）"
            } else {
                aiStatus = "まだAIへつながっていません（準備中）。"
                    + "画面は送られていません"
            }
        default:
            aiStatus = decision.label
        }
    }

    /// On-device OCR only; text is used for the secret
    /// check and then dropped (never stored or sent).
    nonisolated static func ocrText(_ data: Data) async
        -> String {
        await Task.detached(priority: .userInitiated) {
            guard let source = CGImageSourceCreateWithData(
                    data as CFData, nil),
                  let image = CGImageSourceCreateImageAtIndex(
                    source, 0, nil) else { return "" }
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .fast
            request.recognitionLanguages = ["ja-JP", "en-US"]
            request.usesLanguageCorrection = false
            let handler = VNImageRequestHandler(
                cgImage: image, options: [:])
            try? handler.perform([request])
            return (request.results ?? [])
                .compactMap { $0.topCandidates(1).first?.string }
                .joined(separator: "\n")
        }.value
    }

    /// Re-encode at most 720px / lower quality so the
    /// sent frame stays small even from older extensions.
    nonisolated static func shrunkJPEG(_ data: Data) -> Data? {
        guard let source = CGImageSourceCreateWithData(
                data as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(
                source, 0, nil) else { return nil }
        let target = AureaScreenShareAI.targetSize(
            width: image.width, height: image.height)
        var out = image
        if target.width != image.width
            || target.height != image.height,
           let context = CGContext(
            data: nil, width: target.width,
            height: target.height, bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipLast
                .rawValue) {
            context.interpolationQuality = .medium
            context.draw(image, in: CGRect(
                x: 0, y: 0, width: target.width,
                height: target.height))
            out = context.makeImage() ?? image
        }
        let buffer = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(
            buffer, "public.jpeg" as CFString, 1, nil)
        else { return nil }
        CGImageDestinationAddImage(dest, out, [
            kCGImageDestinationLossyCompressionQuality:
                AureaScreenShareAI.jpegQuality,
        ] as CFDictionary)
        guard CGImageDestinationFinalize(dest) else {
            return nil
        }
        return buffer as Data
    }
}
#endif
