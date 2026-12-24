// AUREA Dive build 76: real voice memo.
// Recording and transcription both stay on this iPhone:
// SFSpeechRecognizer runs with requiresOnDeviceRecognition
// and recording never starts when on-device recognition
// is unavailable, so audio is never sent out to be
// transcribed. The temporary audio file is deleted as
// soon as transcription finishes; only the text remains.
#if !LAB_PAD
import AVFoundation
import Foundation
import Speech

@MainActor
final class AureaVoiceMemoRecorder: ObservableObject {
    @Published private(set) var recording = false
    @Published private(set) var liveTranscript = ""
    @Published private(set) var notice = ""
    /// Called when recording ends by itself (120s auto-stop
    /// or recognition final/error) so the transcript is
    /// saved exactly like a manual stop (build 96 fix:
    /// auto-stop used to discard the transcript).
    var onAutoFinish: ((String?, Double) -> Void)?

    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var audioFile: AVAudioFile?
    private var audioURL: URL?
    private var startedAt: Date?
    private var autoStop: Task<Void, Never>?

    var elapsedSeconds: Double {
        guard let startedAt else { return 0 }
        return Date().timeIntervalSince(startedAt)
    }

    /// Start after mic + speech permission. Returns false
    /// (with a human notice) when anything is missing;
    /// nothing is recorded in that case.
    func start() async -> Bool {
        guard !recording else { return true }
        notice = ""
        liveTranscript = ""
        let mic = await AVAudioApplication
            .requestRecordPermission()
        let speech = await withCheckedContinuation {
            (cont: CheckedContinuation<Bool, Never>) in
            SFSpeechRecognizer.requestAuthorization { status in
                cont.resume(returning: status == .authorized)
            }
        }
        let recognizer = SFSpeechRecognizer(
            locale: Locale(identifier: "ja-JP"))
        let onDevice = recognizer?.supportsOnDeviceRecognition
            ?? false
        guard AureaVoiceMemoReal.canStart(
            micGranted: mic, speechGranted: speech,
            onDeviceSupported: onDevice),
            let recognizer else {
            notice = AureaVoiceMemoReal.startBlockNotice(
                micGranted: mic, speechGranted: speech,
                onDeviceSupported: onDevice)
            return false
        }

        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(
                .record, mode: .measurement,
                options: .duckOthers)
            try session.setActive(true,
                                  options: .notifyOthersOnDeactivation)
        } catch {
            notice = AureaVoiceMemoReal.permissionNotice
            return false
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.requiresOnDeviceRecognition = true
        self.request = request

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(
                "aurea-voice-memo-\(UUID().uuidString).caf")
        audioURL = url

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        audioFile = try? AVAudioFile(
            forWriting: url, settings: format.settings)
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024,
                         format: format) { [weak self] buffer, _ in
            self?.request?.append(buffer)
            try? self?.audioFile?.write(from: buffer)
        }
        engine.prepare()
        do {
            try engine.start()
        } catch {
            cleanup(deleteAudio: true)
            notice = AureaVoiceMemoReal.permissionNotice
            return false
        }
        recording = true
        startedAt = Date()
        task = recognizer.recognitionTask(with: request) {
            [weak self] result, error in
            Task { @MainActor in
                guard let self else { return }
                if let result {
                    self.liveTranscript = result
                        .bestTranscription.formattedString
                }
                if error != nil || (result?.isFinal ?? false) {
                    if self.recording { self.autoFinish() }
                }
            }
        }
        autoStop = Task { [weak self] in
            try? await Task.sleep(
                for: .seconds(AureaVoiceMemoReal.maxSeconds))
            guard let self, self.recording else { return }
            self.autoFinish()
        }
        return true
    }

    /// Stop and return (transcript, seconds). The audio
    /// file is deleted here; only text comes back.
    func stop() -> (transcript: String?, seconds: Double) {
        let seconds = elapsedSeconds
        let text = AureaVoiceMemoReal.cleanedTranscript(
            liveTranscript)
        finish()
        return (text, seconds)
    }

    private func autoFinish() {
        let result = stop()
        onAutoFinish?(result.transcript, result.seconds)
    }

    private func finish() {
        guard recording else { return }
        recording = false
        autoStop?.cancel()
        autoStop = nil
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task?.cancel()
        task = nil
        request = nil
        audioFile = nil
        if let audioURL {
            try? FileManager.default.removeItem(at: audioURL)
        }
        audioURL = nil
        startedAt = nil
        try? AVAudioSession.sharedInstance().setActive(
            false, options: .notifyOthersOnDeactivation)
    }

    private func cleanup(deleteAudio: Bool) {
        engine.inputNode.removeTap(onBus: 0)
        request = nil
        audioFile = nil
        if deleteAudio, let audioURL {
            try? FileManager.default.removeItem(at: audioURL)
        }
        audioURL = nil
        startedAt = nil
    }
}
#endif
