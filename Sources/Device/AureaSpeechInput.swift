// Japanese speech input for the AUREA Dive instruction screen
// (added 2026-12-19, build 14). On-device recognition when the
// system offers it; audio itself is never stored or uploaded by
// this code — only the recognised text becomes the instruction.
#if !LAB_PAD
import AVFoundation
import Foundation
import Speech

@MainActor
final class AureaSpeechInput: ObservableObject {
    @Published private(set) var listening = false
    @Published private(set) var transcript = ""
    @Published private(set) var errorMessage: String?

    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "ja-JP"))
    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    /// Called once with the final transcript when listening ends.
    var onFinal: ((String) -> Void)?

    func start() async {
        guard !listening else { return }
        errorMessage = nil
        transcript = ""
        let speechOK = await withCheckedContinuation { cont in
            SFSpeechRecognizer.requestAuthorization { status in
                cont.resume(returning: status == .authorized)
            }
        }
        guard speechOK else {
            errorMessage = "音声認識の許可が必要です。設定で許可してください。"
            return
        }
        guard await AVAudioApplication.requestRecordPermission() else {
            errorMessage = "マイクの許可が必要です。設定で許可してください。"
            return
        }
        guard let recognizer, recognizer.isAvailable else {
            errorMessage = "このiPhoneでは日本語の音声認識が使えません。"
            return
        }
        let audio = AVAudioSession.sharedInstance()
        do {
            try audio.setCategory(.record, mode: .measurement, options: [.duckOthers])
            try audio.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            errorMessage = "マイクを開始できませんでした。"
            return
        }
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        if recognizer.supportsOnDeviceRecognition {
            request.requiresOnDeviceRecognition = true
        }
        self.request = request
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }
        engine.prepare()
        do {
            try engine.start()
        } catch {
            input.removeTap(onBus: 0)
            errorMessage = "マイクを開始できませんでした。"
            return
        }
        listening = true
        task = recognizer.recognitionTask(with: request) { [weak self] result, error in
            Task { @MainActor in
                guard let self else { return }
                if let result {
                    self.transcript = result.bestTranscription.formattedString
                    if result.isFinal {
                        self.finish(deliver: true)
                        return
                    }
                }
                if error != nil, self.listening {
                    // End of speech surfaces as an error on some iOS
                    // versions; deliver what was heard either way.
                    self.finish(deliver: !self.transcript.isEmpty)
                }
            }
        }
    }

    /// User tapped again: stop and deliver the transcript so far.
    func stopAndDeliver() { finish(deliver: true) }

    /// Emergency stop / leaving the screen: stop, deliver nothing.
    func cancel() { finish(deliver: false) }

    private func finish(deliver: Bool) {
        guard listening || task != nil else { return }
        listening = false
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task?.cancel()
        task = nil
        request = nil
        try? AVAudioSession.sharedInstance().setActive(
            false, options: .notifyOthersOnDeactivation)
        let text = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        if deliver, !text.isEmpty {
            onFinal?(text)
        } else if deliver {
            errorMessage = "聞き取れませんでした。もう一度話してください。"
        }
    }
}
#endif
