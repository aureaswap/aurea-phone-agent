// AUREA Dive build 90: realtime translation screen.
// Conversation mode: partner speaks -> on-device
// transcription -> translation shown large -> read aloud;
// then my reply goes the other way, without a break.
// Recognition requires on-device support for the chosen
// language; audio is never sent out to be transcribed.
// Only the text goes to the existing AUREA chat
// endpoints. Works during the emergency stop.
#if !LAB_PAD
import AVFoundation
import Speech
import SwiftUI

@MainActor
final class AureaTranslateListener: ObservableObject {
    @Published private(set) var listening = false
    @Published private(set) var transcript = ""
    @Published private(set) var notice = ""

    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var autoStop: Task<Void, Never>?
    var onFinish: ((String) -> Void)?

    func start(code: String) async {
        guard !listening else { return }
        notice = ""
        transcript = ""
        let mic = await AVAudioApplication
            .requestRecordPermission()
        let speech = await withCheckedContinuation {
            (cont: CheckedContinuation<Bool, Never>) in
            SFSpeechRecognizer.requestAuthorization { status in
                cont.resume(returning: status == .authorized)
            }
        }
        let locale = Locale(
            identifier: AureaTranslate.lang(code)
                .speechLocale)
        let recognizer = SFSpeechRecognizer(locale: locale)
        let onDevice = recognizer?
            .supportsOnDeviceRecognition ?? false
        guard mic, speech, onDevice, let recognizer else {
            notice = AureaTranslate.speechBlockNotice(
                micGranted: mic, speechGranted: speech,
                onDeviceSupported: onDevice, code: code)
            return
        }
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(
                .playAndRecord, mode: .default,
                options: [.duckOthers, .defaultToSpeaker])
            try session.setActive(
                true, options: .notifyOthersOnDeactivation)
        } catch {
            notice = AureaTranslate.speechBlockNotice(
                micGranted: false, speechGranted: speech,
                onDeviceSupported: onDevice, code: code)
            return
        }
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.requiresOnDeviceRecognition = true
        self.request = request
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024,
                         format: format) { [weak self] buffer, _ in
            self?.request?.append(buffer)
        }
        engine.prepare()
        do {
            try engine.start()
        } catch {
            cleanup()
            notice = "聞き取りを始められませんでした。"
                + "文字で入力してください。"
            return
        }
        listening = true
        task = recognizer.recognitionTask(with: request) {
            [weak self] result, error in
            Task { @MainActor in
                guard let self else { return }
                if let result {
                    self.transcript = result
                        .bestTranscription.formattedString
                }
                if error != nil || (result?.isFinal ?? false) {
                    if self.listening { self.stop() }
                }
            }
        }
        autoStop = Task { [weak self] in
            try? await Task.sleep(for: .seconds(30))
            guard let self, self.listening else { return }
            self.stop()
        }
    }

    func stop() {
        guard listening else { return }
        let text = transcript.trimmingCharacters(
            in: .whitespacesAndNewlines)
        cleanup()
        if !text.isEmpty { onFinish?(text) }
    }

    private func cleanup() {
        listening = false
        autoStop?.cancel()
        autoStop = nil
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task?.cancel()
        task = nil
        request = nil
        try? AVAudioSession.sharedInstance().setActive(
            false, options: .notifyOthersOnDeactivation)
    }
}

@MainActor
final class AureaTranslateSpeaker: ObservableObject {
    private let synthesizer = AVSpeechSynthesizer()

    func speak(_ text: String, code: String) {
        let spoken = AureaTranslate.spokenText(
            text, toCode: code)
        guard !spoken.isEmpty else { return }
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: spoken)
        utterance.voice = AVSpeechSynthesisVoice(
            language: AureaTranslate.lang(code).voiceLocale)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }
}

struct AureaTranslateView: View {
    @StateObject private var listener =
        AureaTranslateListener()
    @StateObject private var speaker =
        AureaTranslateSpeaker()
    @State private var myCode = "ja"
    @State private var partnerCode = "en"
    @State private var nextSpeaker:
        AureaTranslate.Speaker = .partner
    @State private var inputText = ""
    @State private var busy = false
    @State private var notice = ""
    @State private var turns: [AureaTranslate.Turn] = []
    @State private var autoSpeak = true

    private var latest: AureaTranslate.Turn? { turns.last }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(AureaTranslate.note)
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
            languageRow
            if let latest {
                resultCard(latest)
            }
            if listener.listening {
                Text("聞き取り中… "
                    + (listener.transcript.isEmpty
                        ? "話してください"
                        : listener.transcript))
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink)
                    .accessibilityIdentifier(
                        "translate-listening")
            }
            if busy {
                Text("翻訳中…")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
            }
            if !notice.isEmpty {
                Text(notice).font(.footnote)
                    .foregroundStyle(Theme.ink)
            }
            if !listener.notice.isEmpty {
                Text(listener.notice).font(.footnote)
                    .foregroundStyle(Theme.ink)
            }
            micButtons
            Toggle("翻訳を自動で読み上げる",
                   isOn: $autoSpeak)
                .accessibilityIdentifier("translate-autospeak")
            textRow
            historyList
        }
        .onAppear { wireListener() }
        .onDisappear {
            listener.stop()
            speaker.stop()
        }
    }

    private var languageRow: some View {
        HStack(spacing: 8) {
            languageMenu(
                title: "あなた", code: $myCode,
                id: "translate-my-lang")
            Button {
                let tmp = myCode
                myCode = partnerCode
                partnerCode = tmp
            } label: {
                Image(systemName: "arrow.left.arrow.right")
                    .frame(width: 44, height: 44)
            }
            .foregroundStyle(Aurea.gold)
            .accessibilityIdentifier("translate-swap")
            .accessibilityLabel("言語を入れ替える")
            languageMenu(
                title: "相手", code: $partnerCode,
                id: "translate-partner-lang")
        }
    }

    private func languageMenu(
        title: String, code: Binding<String>, id: String
    ) -> some View {
        Menu {
            ForEach(AureaTranslate.languages,
                    id: \.code) { lang in
                Button(lang.label) {
                    code.wrappedValue = lang.code
                }
            }
        } label: {
            VStack(spacing: 2) {
                Text(title).font(.caption)
                    .foregroundStyle(Theme.ink2)
                Text(AureaTranslate.lang(code.wrappedValue)
                    .label)
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
            }
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(Theme.surface,
                        in: RoundedRectangle(cornerRadius: 12))
        }
        .accessibilityIdentifier(id)
    }

    private func resultCard(
        _ turn: AureaTranslate.Turn
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(turn.speaker.label + "："
                + AureaTranslate.lang(turn.fromCode).label
                + " → "
                + AureaTranslate.lang(turn.toCode).label)
                .font(.caption)
                .foregroundStyle(Theme.ink2)
            Text(turn.source)
                .font(.subheadline)
                .foregroundStyle(Theme.ink2)
            Text(turn.translated)
                .font(.title2.weight(.bold))
                .foregroundStyle(Theme.ink)
                .accessibilityIdentifier("translate-result")
            Button("読み上げる") {
                speaker.speak(turn.translated,
                              code: turn.toCode)
            }
            .frame(minHeight: 44)
            .foregroundStyle(Aurea.gold)
            .accessibilityIdentifier("translate-speak")
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface,
                    in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Aurea.gold.opacity(0.5)))
    }

    private var micButtons: some View {
        HStack(spacing: 10) {
            micButton(speaker: .partner,
                      id: "translate-mic-partner")
            micButton(speaker: .me,
                      id: "translate-mic-me")
        }
    }

    private func micButton(
        speaker who: AureaTranslate.Speaker, id: String
    ) -> some View {
        let isNext = nextSpeaker == who
        return Button {
            if listener.listening {
                listener.stop()
            } else {
                nextSpeaker = who
                wireListener()
                let code = who == .me ? myCode : partnerCode
                Task { await listener.start(code: code) }
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: listener.listening
                    && isNext ? "stop.circle.fill" : "mic.fill")
                    .font(.title2)
                Text(who == .me
                    ? "あなたが話す" : "相手が話す")
                    .font(.subheadline.weight(.bold))
                Text(AureaTranslate.lang(
                    who == .me ? myCode : partnerCode).label)
                    .font(.caption)
            }
            .frame(maxWidth: .infinity, minHeight: 72)
        }
        .buttonStyle(InstrumentKey(
            fill: isNext ? Theme.hero : nil))
        .disabled(busy)
        .accessibilityIdentifier(id)
    }

    private var textRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField(
                "文字で入力（"
                    + AureaTranslate.lang(
                        nextSpeaker == .me
                            ? myCode : partnerCode).label
                    + "）",
                text: $inputText, axis: .vertical)
                .lineLimit(2...4)
                .textFieldStyle(.roundedBorder)
                .accessibilityIdentifier("translate-input")
            Button("文字を翻訳する") {
                let text = inputText
                inputText = ""
                translate(text, speaker: nextSpeaker)
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .buttonStyle(InstrumentKey(fill: Theme.hero))
            .disabled(busy
                || inputText.trimmingCharacters(
                    in: .whitespacesAndNewlines).isEmpty)
            .accessibilityIdentifier("translate-text-go")
        }
    }

    private var historyList: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !turns.isEmpty {
                Text("会話の記録（この画面だけ・保存しません）")
                    .font(.caption)
                    .foregroundStyle(Theme.ink2)
                ForEach(turns.reversed()) { turn in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(turn.speaker.label + "："
                            + turn.source)
                            .font(.footnote)
                            .foregroundStyle(Theme.ink2)
                        Text(turn.translated)
                            .font(.subheadline)
                            .foregroundStyle(Theme.ink)
                    }
                }
                Button("記録を消す") { turns = [] }
                    .frame(minHeight: 44)
                    .foregroundStyle(Theme.ink2)
                    .accessibilityIdentifier(
                        "translate-clear")
            }
        }
    }

    private func wireListener() {
        listener.onFinish = { text in
            translate(text, speaker: nextSpeaker)
        }
    }

    private func translate(
        _ text: String, speaker who: AureaTranslate.Speaker
    ) {
        let from = who == .me ? myCode : partnerCode
        let to = who == .me ? partnerCode : myCode
        if let reason = AureaTranslate.blockReason(
            text: text, fromCode: from, toCode: to,
            signedIn: AureaKeychain.signedIn) {
            notice = reason
            return
        }
        notice = ""
        busy = true
        Task {
            let result = await AureaServerClient()
                .translate(text: text, fromCode: from,
                           toCode: to)
            busy = false
            guard let result else {
                notice = "翻訳できませんでした。"
                    + "通信を確認してもう一度どうぞ。"
                return
            }
            turns = AureaTranslate.addTurn(
                turns: turns, speaker: who,
                fromCode: from, toCode: to,
                source: text, translated: result,
                nowMs: Int64(
                    Date().timeIntervalSince1970 * 1000))
            nextSpeaker = who.other
            if autoSpeak {
                speaker.speak(result, code: to)
            }
        }
    }
}
#endif
