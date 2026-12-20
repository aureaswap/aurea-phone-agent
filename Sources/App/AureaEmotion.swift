import Foundation

/// AUREA emotion-aware reaction (preparing, consent-gated, on-device).
/// Mirrors Android Emotion.kt / Windows emotion.py. Inputs are
/// derived signals only (facial blendshape-like scores, gaze, voice
/// prosody 0...1 relative to the user's baseline). Raw camera
/// frames / audio never enter here, are never stored, and are
/// never uploaded. The result only changes how AUREA reacts; it
/// is a guess, not mind reading, and must never drive approval,
/// purchase, identity, or health decisions.
struct AureaEmotionConsent {
    var enabled = false
    var face = false
    var voice = false

    static func load() -> AureaEmotionConsent {
        let d = UserDefaults.standard
        return AureaEmotionConsent(
            enabled: d.bool(forKey: "aurea.emotion.consent"),
            face: d.bool(forKey: "aurea.emotion.face"),
            voice: d.bool(forKey: "aurea.emotion.voice"))
    }

    func save() {
        let d = UserDefaults.standard
        d.set(enabled, forKey: "aurea.emotion.consent")
        d.set(face, forKey: "aurea.emotion.face")
        d.set(voice, forKey: "aurea.emotion.voice")
    }
}

struct AureaEmotionSignals {
    var smile: Double?
    var cheekRaise: Double?
    var browDown: Double?
    var browInnerUp: Double?
    var eyeWide: Double?
    var eyeSquint: Double?
    var mouthOpen: Double?
    var lipPress: Double?
    var gazeOnScreen: Double?
    var gazeAversion: Double?
    var faceQuality: Double?
    var voiceEnergy: Double?
    var pitchVariability: Double?
    var speechRate: Double?
    var pauseRatio: Double?
}

struct AureaEmotionEstimate {
    var state = "neutral"
    var valence = 0.0
    var arousal = 0.0
    var attention = 0.0
    var confidence = 0.0
    var modalities: [String] = []
}

struct AureaEmotionReaction {
    var tone = "normal"
    var pacePercent = 95
    var pitchPercent = 0
    var verbosity = "normal"
    var askClarify = false
    var offerPause = false
    var confirmExtra = false
    var dragonMood = "calm"
    var sayHint = ""
}

enum AureaEmotion {
    private static func g(_ v: Double?, _ d: Double = 0) -> Double {
        guard let v else { return d }
        return max(0, min(1, v))
    }
    private static func clamp(_ v: Double, _ lo: Double = -1,
                              _ hi: Double = 1) -> Double {
        max(lo, min(hi, v))
    }

    static func estimate(_ s: AureaEmotionSignals,
                         _ consent: AureaEmotionConsent)
        -> AureaEmotionEstimate {
        guard consent.enabled else {
            return AureaEmotionEstimate(state: "disabled")
        }
        let useFace = consent.face &&
            [s.smile, s.browDown, s.eyeWide, s.gazeOnScreen]
                .contains { $0 != nil }
        let useVoice = consent.voice &&
            [s.voiceEnergy, s.pitchVariability, s.speechRate]
                .contains { $0 != nil }
        guard useFace || useVoice else { return AureaEmotionEstimate() }

        var valence = 0.0
        var arousalParts: [Double] = []
        if useFace {
            valence += 0.60 * g(s.smile) + 0.25 * g(s.cheekRaise)
                - 0.50 * g(s.browDown) - 0.35 * g(s.lipPress)
                - 0.20 * g(s.browInnerUp)
            arousalParts += [g(s.eyeWide), g(s.mouthOpen), g(s.browDown)]
        }
        if useVoice {
            valence += 0.20 * (g(s.pitchVariability, 0.5) - 0.5)
            arousalParts += [g(s.voiceEnergy, 0.5), g(s.speechRate, 0.5),
                             g(s.pitchVariability, 0.5),
                             1 - g(s.pauseRatio, 0.3)]
        }
        valence = clamp(valence)
        let arousal = clamp(arousalParts.reduce(0, +)
            / Double(arousalParts.count), 0, 1)
        var attention = 0.5
        if useFace, s.gazeOnScreen != nil {
            attention = clamp(0.5 + 0.6 * (g(s.gazeOnScreen) - 0.5)
                - 0.4 * g(s.gazeAversion), 0, 1)
        }
        var modalities: [String] = []
        if useFace { modalities.append("face") }
        if useVoice { modalities.append("voice") }
        var confidence = modalities.count == 1 ? 0.45 : 0.75
        if useFace, s.faceQuality != nil {
            confidence *= 0.5 + 0.5 * g(s.faceQuality)
        }
        let strength = min(1, abs(valence) + abs(arousal - 0.5))
        confidence = clamp(confidence * (0.6 + 0.4 * strength), 0, 1)

        let state: String
        switch true {
        case confidence < 0.35: state = "neutral"
        case valence >= 0.35: state = "happy"
        case valence <= -0.35 && arousal >= 0.55: state = "frustrated"
        case valence <= -0.20 && arousal >= 0.65: state = "stressed"
        case (g(s.browInnerUp) >= 0.45 || g(s.browDown) >= 0.45)
            && g(s.pauseRatio) >= 0.45 && valence < 0.15:
            state = "confused"
        case arousal <= 0.30
            && (g(s.eyeSquint) >= 0.5 || g(s.pauseRatio) >= 0.6):
            state = "tired"
        case attention >= 0.65 && (0.30...0.75).contains(arousal):
            state = "focused"
        default: state = "calm"
        }
        return AureaEmotionEstimate(state: state, valence: valence,
            arousal: arousal, attention: attention,
            confidence: confidence, modalities: modalities)
    }

    static func reaction(for est: AureaEmotionEstimate)
        -> AureaEmotionReaction {
        guard est.state != "disabled", est.state != "neutral",
              est.confidence >= 0.35 else { return AureaEmotionReaction() }
        switch est.state {
        case "happy":
            return AureaEmotionReaction(tone: "bright", pacePercent: 100,
                pitchPercent: 3, dragonMood: "happy")
        case "focused":
            return AureaEmotionReaction(verbosity: "short",
                dragonMood: "focused")
        case "calm":
            return AureaEmotionReaction(tone: "warm", pacePercent: 93)
        case "confused":
            return AureaEmotionReaction(tone: "gentle", pacePercent: 88,
                pitchPercent: -2, verbosity: "detailed", askClarify: true,
                confirmExtra: true, dragonMood: "worried",
                sayHint: "分かりにくかったら、もう少しゆっくり説明しますね。")
        case "tired":
            return AureaEmotionReaction(tone: "gentle", pacePercent: 88,
                pitchPercent: -3, verbosity: "short", offerPause: true,
                confirmExtra: true, dragonMood: "sleepy",
                sayHint: "少し疲れて見えます。休憩しますか？")
        case "stressed":
            return AureaEmotionReaction(tone: "calm", pacePercent: 90,
                pitchPercent: -2, verbosity: "short", offerPause: true,
                confirmExtra: true, dragonMood: "worried",
                sayHint: "急がなくて大丈夫です。一つずつ進めましょう。")
        case "frustrated":
            return AureaEmotionReaction(tone: "calm", pacePercent: 90,
                pitchPercent: -2, verbosity: "short", askClarify: true,
                confirmExtra: true, dragonMood: "worried",
                sayHint: "うまくいかなかったら、別のやり方を試しますね。")
        default:
            return AureaEmotionReaction()
        }
    }
}
