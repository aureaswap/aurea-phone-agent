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

/// Wellness tendency check (preparing, consent-gated, on-device).
/// 健康チェック / ストレス傾向 / 美容チェック. NOT a medical
/// diagnosis, never names a disease: coarse tendencies only, for
/// the user themselves. Missing signals yield nil (no invented
/// score). Raw frames/audio never enter, are never stored or
/// uploaded. Never for approval, purchase, insurance, employment,
/// pricing, ranking, or medical decisions.
struct AureaWellnessConsent {
    var enabled = false
    var health = false
    var stress = false
    var beauty = false

    static func load() -> AureaWellnessConsent {
        let d = UserDefaults.standard
        return AureaWellnessConsent(
            enabled: d.bool(forKey: "aurea.wellness.consent"),
            health: d.bool(forKey: "aurea.wellness.health"),
            stress: d.bool(forKey: "aurea.wellness.stress"),
            beauty: d.bool(forKey: "aurea.wellness.beauty"))
    }

    func save() {
        let d = UserDefaults.standard
        d.set(enabled, forKey: "aurea.wellness.consent")
        d.set(health, forKey: "aurea.wellness.health")
        d.set(stress, forKey: "aurea.wellness.stress")
        d.set(beauty, forKey: "aurea.wellness.beauty")
    }
}

struct AureaWellnessSignals {
    var blinkRate: Double?
    var eyeOpenness: Double?
    var headTilt: Double?
    var skinUniformity: Double?
    var skinShine: Double?
    var skinRedness: Double?
    var underEyeShadow: Double?
}

struct AureaWellnessCheck {
    var status = "disabled"  // disabled|insufficient|ok
    var preparing = true
    var disclaimer = AureaWellness.disclaimer
    var fatigueTendency: Double?
    var eyeStrainTendency: Double?
    var facialTension: Double?
    var voiceVitality: Double?
    var stressTendency: Double?
    var skinAppearance: Double?
    var levels: [String: String] = [:]
    var advice: [String] = []
    var missing: [String] = []
}

enum AureaWellness {
    static let disclaimer =
        "これは医療診断ではありません。表情・声から見た傾向の目安です（準備中）。"
        + "体調に不安があるときは医療機関に相談してください。"

    private static func c(_ v: Double?) -> Double? {
        v.map { max(0, min(1, $0)) }
    }
    private static func inv(_ v: Double?) -> Double? {
        c(v).map { 1 - $0 }
    }
    private static func level(_ v: Double) -> String {
        v < 0.35 ? "低め" : (v >= 0.65 ? "高め" : "ふつう")
    }

    static func check(_ s: AureaEmotionSignals,
                      _ w: AureaWellnessSignals,
                      _ consent: AureaWellnessConsent)
        -> AureaWellnessCheck {
        guard consent.enabled,
              consent.health || consent.stress || consent.beauty else {
            return AureaWellnessCheck(status: "disabled")
        }
        var out = AureaWellnessCheck(status: "insufficient")
        func need(_ name: String, _ parts: [Double?]) -> Double? {
            let got = parts.compactMap { c($0) }
            guard got.count >= 2 else {
                out.missing.append(name)
                return nil
            }
            return got.reduce(0, +) / Double(got.count)
        }
        if consent.health {
            out.fatigueTendency = need("fatigue",
                [s.eyeSquint, s.pauseRatio, inv(s.voiceEnergy),
                 inv(w.eyeOpenness)])
            out.eyeStrainTendency = need("eye_strain",
                [s.eyeSquint, w.blinkRate, inv(w.eyeOpenness)])
            out.facialTension = need("facial_tension",
                [s.browDown, s.lipPress, s.browInnerUp])
            out.voiceVitality = need("voice_vitality",
                [s.voiceEnergy, s.pitchVariability, s.speechRate])
            if (out.fatigueTendency ?? 0) >= 0.65 {
                out.advice.append(
                    "疲れの傾向が高めです。休憩と睡眠を優先してみてください。")
            }
            if (out.eyeStrainTendency ?? 0) >= 0.65 {
                out.advice.append(
                    "目の疲れの傾向が高めです。画面から目を離して遠くを"
                    + "見る時間を作ってみてください。")
            }
        }
        if consent.stress {
            out.stressTendency = need("stress",
                [s.browDown, s.lipPress, s.speechRate, s.voiceEnergy,
                 inv(s.smile)])
            if (out.stressTendency ?? 0) >= 0.65 {
                out.advice.append(
                    "ストレスの傾向が高めです。深呼吸や短い休憩を挟んで"
                    + "みてください。つらさが続くときは専門家に相談して"
                    + "ください。")
            }
        }
        if consent.beauty {
            out.skinAppearance = need("skin_appearance",
                [w.skinUniformity, inv(w.skinShine), inv(w.skinRedness),
                 inv(w.underEyeShadow)])
            if out.skinAppearance != nil {
                out.advice.append(
                    "美容チェックは見え方の目安です。保湿と日焼け対策、"
                    + "睡眠が基本です。")
            }
        }
        for (name, v) in [("fatigue", out.fatigueTendency),
                          ("eye_strain", out.eyeStrainTendency),
                          ("facial_tension", out.facialTension),
                          ("voice_vitality", out.voiceVitality),
                          ("stress", out.stressTendency),
                          ("skin_appearance", out.skinAppearance)] {
            if let v { out.levels[name] = level(v) }
        }
        if !out.levels.isEmpty { out.status = "ok" }
        return out
    }
}
