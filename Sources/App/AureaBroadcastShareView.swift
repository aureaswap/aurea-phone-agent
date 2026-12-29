// AUREA Dive build 61/104: ReplayKit screen-share sheet.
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

    /// Phase only, for the chat share bar: reads the
    /// state text and frame mtime, never loads or
    /// deletes a frame.
    func refreshPhaseOnly() {
        guard let container else {
            phase = .notStarted
            return
        }
        let stateText = try? String(
            contentsOf: container.appendingPathComponent(
                "state.txt"), encoding: .utf8)
        let modified = (try? FileManager.default
            .attributesOfItem(atPath: container
                .appendingPathComponent(
                    "latest-frame.jpg").path))?[
                .modificationDate] as? Date
        phase = AureaBroadcastCopy.phase(
            stateText: stateText,
            frameAgeSeconds: modified.map {
                Date().timeIntervalSince($0)
            })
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
        // Build 104: a finished / emergency-stopped /
        // stale frame must not linger in the App Group
        // (extension killed without writing finished).
        // A user-frozen copy lives in memory only.
        if phase == .finished
            || phase == .emergencyStopped
            || (modified.map {
                Date().timeIntervalSince($0) > 15 } ?? false) {
            try? FileManager.default
                .removeItem(at: frameURL)
            if phase != .sharing { frame = nil }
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
    @State private var aiBilling = ""
    // Build 99: a frame frozen by the user's own tap, so
    // returning from another app does not overwrite the
    // screen they want to ask about within ~2 seconds.
    @State private var frozenData: Data?
    @State private var frozenAt: Date?
    @State private var pendingApprovalHash: String?
    // Numbered-pin guidance: on-device OCR elements of
    // the shared frame, circled on the preview. Never
    // sent, never tapped by the app (iOS limit).
    @State private var guidePins: [AureaScreenGuide.Pin] = []
    @State private var guideImage: UIImage?
    @State private var selectedPinNumber: Int?
    @State private var guideMessage = ""
    @State private var guideChoices: [String] = []
    @State private var guideRunning = false
    var close: () -> Void

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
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
                Text(AureaBroadcastCopy.nextActionLabel(
                    state.phase))
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Aurea.gold)
                    .accessibilityIdentifier(
                        "broadcast-next-action")
                AureaBroadcastPicker()
                    .frame(width: 220, height: 52)
                    .accessibilityIdentifier(
                        "broadcast-picker")
                Text(state.phase == .sharing
                     ? "止めるときはこのボタン、または画面上部の赤い表示から止めてください"
                     : "開始はこのボタンから、毎回あなたが押します")
                    .font(.caption)
                    .foregroundStyle(Theme.ink2)
                if state.phase != .sharing {
                    Text("パスワード等が映る画面では開始しないでください")
                        .font(.caption)
                        .foregroundStyle(Aurea.warn)
                }
                if state.phase == .sharing
                    && !safety.emergencyStopped {
                    Button("緊急停止する（送信と保存を止める）") {
                        safety.emergencyStop()
                        purgeFrames()
                        aiConsent = false
                        aiStatus = "緊急停止しました。"
                            + "共有そのものは画面上部の"
                            + "赤い表示から止めてください"
                        showStopGuide = true
                    }
                    .frame(maxWidth: .infinity,
                           minHeight: 48)
                    .foregroundStyle(Aurea.warn)
                    .accessibilityIdentifier(
                        "broadcast-emergency-stop")
                }
                if let guideImage, !guidePins.isEmpty {
                    pinnedFrame(guideImage)
                } else if let frame = state.frame {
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
                Text(AureaIOSAppLaunch.capabilityNote)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                    .accessibilityIdentifier(
                        "broadcast-capability-note")
                Divider()
                Text(AureaScreenGuide.title)
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                Text(AureaScreenGuide.note)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                Button(guideRunning ? "画面を読んでいます…"
                       : "番号ピンで案内する") {
                    Task { await runGuide() }
                }
                .frame(maxWidth: .infinity, minHeight: 48)
                .disabled(guideRunning
                          || safety.emergencyStopped)
                .accessibilityIdentifier("broadcast-guide-run")
                if !guidePins.isEmpty {
                    ScrollView(.horizontal,
                               showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(guidePins) { pin in
                                Button(
                                    "\(pin.number) \(pin.element.label)"
                                ) {
                                    selectPin(pin)
                                }
                                .frame(minHeight: 44)
                                .accessibilityIdentifier(
                                    "broadcast-guide-pin-\(pin.number)")
                            }
                        }
                    }
                }
                if !guideMessage.isEmpty {
                    Text(guideMessage)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Aurea.gold)
                        .accessibilityIdentifier(
                            "broadcast-guide-message")
                }
                if !guideChoices.isEmpty {
                    ScrollView(.horizontal,
                               showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(guideChoices,
                                    id: \.self) { choice in
                                Button(choice) {
                                    choose(choice)
                                }
                                .frame(minHeight: 44)
                                .accessibilityIdentifier(
                                    "broadcast-guide-choice")
                            }
                        }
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
                Text(AureaScreenShareAI.billingNote)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                    .accessibilityIdentifier(
                        "broadcast-ai-billing-note")
                Text("他のアプリを見ながら聞くときは、"
                     + "ショートカット「今の画面をAIに聞く"
                     + "（準備中）」が使えます。ここで聞くときは、"
                     + "戻る前の画面を固定してください。")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                HStack(spacing: 10) {
                    Button("今の画面を固定する") {
                        state.refresh()
                        let age = state.frameUpdatedAt.map {
                            Date().timeIntervalSince($0) }
                        guard AureaScreenShareAI.canFreeze(
                            sharing: state.phase == .sharing,
                            consentOn: aiConsent,
                            emergencyStopped:
                                safety.emergencyStopped,
                            frameAgeSeconds: age),
                              let data = state.frameData()
                        else {
                            frozenData = nil
                            frozenAt = nil
                            aiStatus = AureaScreenShareAI
                                .freezeDeniedLabel
                            return
                        }
                        frozenData = data
                        frozenAt = Date()
                        aiStatus = "画面を固定しました。"
                            + "質問を入れて聞いてください"
                    }
                    .frame(minHeight: 44)
                    .accessibilityIdentifier(
                        "broadcast-ai-freeze")
                    if frozenAt != nil {
                        Button("固定を消す") {
                            frozenData = nil
                            frozenAt = nil
                        }
                        .frame(minHeight: 44)
                        .accessibilityIdentifier(
                            "broadcast-ai-unfreeze")
                    }
                }
                if let frozenAt {
                    Text("固定した画面: "
                         + frozenAt.formatted(
                            date: .omitted, time: .standard)
                         + "（5分以内に聞いてください）")
                        .font(.caption)
                        .foregroundStyle(Aurea.gold)
                        .accessibilityIdentifier(
                            "broadcast-ai-frozen-at")
                }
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
                if !aiBilling.isEmpty {
                    Text(aiBilling)
                        .font(.caption)
                        .foregroundStyle(Theme.ink2)
                        .accessibilityIdentifier(
                            "broadcast-ai-billing")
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
        .onChange(of: aiConsent) { _, on in
            if !on {
                purgeFrames()
                aiStatus = "許可をOFFにし、フレームを消しました"
            }
        }
        .onChange(of: safety.emergencyStopped) { _, stopped in
            if stopped {
                purgeFrames()
                aiConsent = false
                aiStatus = "緊急停止中のためAIへ送りません。"
                    + "共有そのものは画面上部の赤い表示から"
                    + "止めてください"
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
                 + "パスワードや認証コードの画面では送りません。"
                 + AureaScreenShareAI.billingNote)
        }
    }

    private func purgeFrames() {
        state.deleteFrameFile()
        frozenData = nil
        frozenAt = nil
        pendingApprovalHash = nil
        clearGuide()
    }

    private func clearGuide() {
        guidePins = []
        guideImage = nil
        selectedPinNumber = nil
        guideChoices = []
    }

    /// Frame preview with numbered pins circled at the
    /// OCR positions; the selected pin also gets a box.
    /// Display size is computed from the image aspect so
    /// normalized coordinates map without letterboxing.
    private func pinnedFrame(_ image: UIImage) -> some View {
        let scale = (image.size.width > 0
            && image.size.height > 0)
            ? min(260.0 / image.size.width,
                  340.0 / image.size.height) : 1
        let width = image.size.width * scale
        let height = image.size.height * scale
        return Image(uiImage: image)
            .resizable()
            .frame(width: width, height: height)
            .overlay {
                ZStack {
                    ForEach(guidePins) { pin in
                        if pin.number == selectedPinNumber {
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Aurea.gold,
                                        lineWidth: 3)
                                .frame(
                                    width: max(28,
                                        pin.element.width
                                            * width),
                                    height: max(28,
                                        pin.element.height
                                            * height))
                                .position(
                                    x: pin.element.centerX
                                        * width,
                                    y: pin.element.centerY
                                        * height)
                        }
                        Text("\(pin.number)")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 24, height: 24)
                            .background(
                                pin.needsApproval
                                    ? Aurea.warn : Aurea.gold,
                                in: Circle())
                            .position(
                                x: pin.element.centerX * width,
                                y: pin.element.centerY
                                    * height)
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .accessibilityIdentifier("broadcast-guide-frame")
    }

    private func selectPin(_ pin: AureaScreenGuide.Pin) {
        let guide = AureaScreenGuide.guide(
            target: pin.element.label, pins: [pin],
            secretScreen: false,
            emergencyStopped: safety.emergencyStopped)
        selectedPinNumber = guide.pin?.number
        guideMessage = guide.message
        guideChoices = guide.choices
    }

    private func choose(_ choice: String) {
        if choice == "やめる" {
            selectedPinNumber = nil
            guideMessage = "やめました。画面はそのままです"
            guideChoices = AureaScreenGuide.defaultChoices
            return
        }
        if choice == "内容を確認する" {
            guideMessage = AureaScreenGuide.approvalLabel
            return
        }
        // Next-step choices fill the question box; the
        // user still taps ask and passes approval.
        question = choice
        guideMessage = "質問に入れました。"
            + "「今の画面をAIに聞く」を押してください"
    }

    /// On-device only: OCR the shared/frozen frame into
    /// elements and number the control-like places.
    /// Secret screen -> frame deleted, no pins, no
    /// labels shown. Nothing is sent or tapped.
    private func runGuide() async {
        guard !guideRunning else { return }
        if safety.emergencyStopped {
            clearGuide()
            guideMessage = AureaScreenGuide.emergencyLabel
            return
        }
        state.refresh()
        guard let raw = frozenData ?? state.frameData()
        else {
            guideMessage = AureaScreenShareAI.Decision
                .notSharing.label
            return
        }
        guideRunning = true
        defer { guideRunning = false }
        let elements = await Self.ocrElements(raw)
        let text = elements.map { $0.label }
            .joined(separator: "\n")
        if AureaScreenShareAI.isSecretScreen(
            ocrText: text) {
            purgeFrames()
            guideMessage = AureaScreenGuide.secretLabel
            return
        }
        guidePins = AureaScreenGuide.pins(from: elements)
        guideImage = UIImage(data: raw)
        selectedPinNumber = nil
        guideChoices = AureaScreenGuide.defaultChoices
        guideMessage = guidePins.isEmpty
            ? "押せそうな場所が見つかりませんでした。"
                + "画面を変えてからもう一度どうぞ"
            : "番号をタップすると、次の一手を案内します"
                + "（送りません・タップはあなた自身です）"
    }

    /// Gated send: consent (default OFF) -> emergency
    /// stop -> sharing -> on-device OCR secret check
    /// (frame deleted, nothing sent/logged) -> approval
    /// -> throttle/dedupe/size -> one JPEG to the server.
    private func askAI(approved: Bool) async {
        guard !aiSending else { return }
        state.refresh()
        let frozen = frozenData
        guard let raw = frozen ?? state.frameData() else {
            aiStatus = AureaScreenShareAI.Decision
                .notSharing.label
            return
        }
        // Shared throttle/dedupe with the shortcut intent.
        let defaults = UserDefaults.standard
        if lastSentAt == nil,
           defaults.object(
            forKey: AureaScreenShareAI.lastSentAtKey) != nil {
            lastSentAt = Date(timeIntervalSince1970:
                defaults.double(
                    forKey: AureaScreenShareAI.lastSentAtKey))
            lastSentHash = defaults.string(
                forKey: AureaScreenShareAI.lastSentHashKey)
        }
        aiSending = true
        defer { aiSending = false }
        let elements = await Self.ocrElements(raw)
        let ocr = elements.map { $0.label }
            .joined(separator: "\n")
        let secret = AureaScreenShareAI
            .isSecretScreen(ocrText: ocr)
        if secret {
            state.deleteFrameFile()
            frozenData = nil
            frozenAt = nil
            clearGuide()
        } else {
            // Same frame the user approved: number its
            // places on-device so the reply can circle
            // one. Labels never leave the phone here.
            guidePins = AureaScreenGuide.pins(
                from: elements)
            guideImage = UIImage(data: raw)
        }
        let jpeg = Self.shrunkJPEG(raw) ?? raw
        let hash = AureaScreenShareAI.frameHash(jpeg)
        let decision = AureaScreenShareAI.decide(.init(
            consentOn: aiConsent,
            // A user-frozen frame may be asked about even
            // after sharing stops; consent, approval,
            // emergency stop and the secret check still
            // gate it, and the frozen time is on screen.
            sharing: state.phase == .sharing
                || frozen != nil,
            emergencyStopped: safety.emergencyStopped,
            approvalRequired:
                safety.approvalOn[.send] == true,
            approved: approved,
            secretScreen: secret,
            frameAgeSeconds: frozen != nil
                ? frozenAt.map {
                    Date().timeIntervalSince($0) }
                : state.frameUpdatedAt.map {
                    Date().timeIntervalSince($0) },
            secondsSinceLastSend: lastSentAt.map {
                Date().timeIntervalSince($0)
            },
            frameHash: hash,
            lastSentHash: lastSentHash,
            frameBytes: jpeg.count,
            signedIn: AureaKeychain.signedIn,
            maxFrameAgeSeconds: frozen != nil
                ? AureaScreenShareAI.maxFrozenAgeSeconds
                : AureaScreenShareAI.maxFrameAgeSeconds))
        switch decision {
        case .needsApproval:
            pendingApprovalHash = hash
            showSendApproval = true
        case .ok:
            if approved,
               !AureaScreenShareAI.approvalMatches(
                   pendingHash: pendingApprovalHash,
                   currentHash: hash) {
                pendingApprovalHash = hash
                aiStatus = AureaScreenShareAI
                    .approvalStaleLabel
                showSendApproval = true
                return
            }
            pendingApprovalHash = nil
            aiStatus = "AIに聞いています…"
            let reply = await AureaServerClient()
                .screenShareAsk(question: question,
                                jpeg: jpeg)
            // The server's own charged / balance numbers,
            // shown exactly; unknown is never shown as 0.
            aiBilling = reply.billingLabel
            if reply.stopSuggested {
                purgeFrames()
                aiConsent = false
                aiReply = reply.text
                aiStatus = AureaScreenShareAI
                    .stopSuggestedLabel
                showStopGuide = true
            } else if reply.ok {
                lastSentAt = Date()
                lastSentHash = hash
                let defaults = UserDefaults.standard
                defaults.set(lastSentAt!
                    .timeIntervalSince1970,
                    forKey: AureaScreenShareAI.lastSentAtKey)
                defaults.set(hash,
                    forKey: AureaScreenShareAI
                        .lastSentHashKey)
                aiReply = reply.text
                aiStatus = "AIの返事です（画面は保存されません）"
                if let pin = AureaScreenGuide.highlight(
                    reply: reply.text, pins: guidePins) {
                    selectPin(pin)
                }
            } else {
                aiReply = ""
                aiStatus = reply.errorLabel
            }
        default:
            aiStatus = decision.label
        }
    }

    /// On-device OCR only; text is used for the secret
    /// check and then dropped (never stored or sent).
    nonisolated static func ocrText(_ data: Data) async
        -> String {
        await ocrElements(data).map { $0.label }
            .joined(separator: "\n")
    }

    /// On-device OCR with positions for numbered-pin
    /// guidance. Vision boxes use a bottom-left origin;
    /// elements use top-left normalized coordinates.
    /// Labels stay on the phone.
    nonisolated static func ocrElements(_ data: Data)
        async -> [AureaScreenGuide.Element] {
        await Task.detached(priority: .userInitiated) {
            guard let source = CGImageSourceCreateWithData(
                    data as CFData, nil),
                  let image = CGImageSourceCreateImageAtIndex(
                    source, 0, nil) else { return [] }
            let request = VNRecognizeTextRequest()
            // Accurate: this OCR is the secret-screen
            // gate, so missing a password label is the
            // failure that matters.
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["ja-JP", "en-US"]
            request.usesLanguageCorrection = false
            let handler = VNImageRequestHandler(
                cgImage: image, options: [:])
            try? handler.perform([request])
            return (request.results ?? []).compactMap {
                observation in
                guard let candidate = observation
                    .topCandidates(1).first else {
                    return nil
                }
                let box = observation.boundingBox
                return AureaScreenGuide.Element(
                    label: candidate.string,
                    x: Double(box.minX),
                    y: Double(1 - box.maxY),
                    width: Double(box.width),
                    height: Double(box.height),
                    confidence: Double(
                        candidate.confidence))
            }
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
