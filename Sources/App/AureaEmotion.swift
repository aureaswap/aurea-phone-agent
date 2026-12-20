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
/// 健康チェック / ストレス傾向 / 美容チェック / 歯の見え方チェック.
/// NOT a medical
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
    var dental = false

    static func load() -> AureaWellnessConsent {
        let d = UserDefaults.standard
        return AureaWellnessConsent(
            enabled: d.bool(forKey: "aurea.wellness.consent"),
            health: d.bool(forKey: "aurea.wellness.health"),
            stress: d.bool(forKey: "aurea.wellness.stress"),
            beauty: d.bool(forKey: "aurea.wellness.beauty"),
            dental: d.bool(forKey: "aurea.wellness.dental"))
    }

    func save() {
        let d = UserDefaults.standard
        d.set(enabled, forKey: "aurea.wellness.consent")
        d.set(health, forKey: "aurea.wellness.health")
        d.set(stress, forKey: "aurea.wellness.stress")
        d.set(beauty, forKey: "aurea.wellness.beauty")
        d.set(dental, forKey: "aurea.wellness.dental")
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
    var teethWhiteness: Double?
    var teethStain: Double?
    var plaqueVisibility: Double?
    var gumRedness: Double?
    var headForward: Double?
    var shoulderTilt: Double?
    var shoulderRaise: Double?
    var neckAngleDeviation: Double?
    var yawnRate: Double?
    var slowBlinkRate: Double?
    var headStability: Double?
    var breathingRateDeviation: Double?
    var breathingDepth: Double?
    var voiceHoarseness: Double?
    var throatClearingRate: Double?
    var coughRate: Double?
    var eyeRedness: Double?
    var jawClench: Double?
    var screenSessionLength: Double?
    var sedentaryRatio: Double?
    var movementLevel: Double?
    var noseRubRate: Double?
    var sneezeRate: Double?
    var pulseRateDeviation: Double?
    var facePuffiness: Double?
    var lipDryness: Double?
    var lipColorEvenness: Double?
    var hairShine: Double?
    var hairFrizz: Double?
    var scalpRedness: Double?
    var skinTanUnevenness: Double?
    var skinDryness: Double?
    var skinFlaking: Double?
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
    var teethAppearance: Double?
    var postureTendency: Double?
    var neckShoulderTension: Double?
    var sleepinessTendency: Double?
    var concentrationTendency: Double?
    var breathingShallowness: Double?
    var voiceStrain: Double?
    var throatDiscomfortTendency: Double?
    var eyeRednessTendency: Double?
    var jawClenchTendency: Double?
    var screenBreakNeed: Double?
    var activityShortageTendency: Double?
    var allergyLikeTendency: Double?
    var pulseDeviationTendency: Double?
    var smileRichness: Double?
    var relaxationTendency: Double?
    var facePuffinessTendency: Double?
    var lipAppearance: Double?
    var hairAppearance: Double?
    var sunburnAppearanceTendency: Double?
    var underEyeTendency: Double?
    var skinDrynessTendency: Double?
    var levels: [String: String] = [:]
    var advice: [String] = []
    var missing: [String] = []
}

enum AureaWellness {
    static let disclaimer =
        "これは医療診断ではありません。表情・声から見た傾向の目安です（準備中）。"
        + "虫歯の有無は判定できません。体調や歯に不安があるときは"
        + "医療機関・歯科医院に相談してください。"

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
              consent.health || consent.stress || consent.beauty
                || consent.dental else {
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
            out.postureTendency = need("posture", [w.headTilt, w.headForward, w.shoulderTilt, w.neckAngleDeviation])
            if (out.postureTendency ?? 0) >= 0.65 { out.advice.append("姿勢の崩れの傾向が高めです。画面の高さと椅子を調整し、背筋を伸ばして休憩を挟んでみてください。") }
            out.neckShoulderTension = need("neck_shoulder", [w.shoulderRaise, w.headTilt, w.neckAngleDeviation, s.browDown])
            if (out.neckShoulderTension ?? 0) >= 0.65 { out.advice.append("首・肩の力みの傾向が高めです。肩を回したり温めたりして、こまめに動いてみてください。") }
            out.sleepinessTendency = need("sleepiness", [w.yawnRate, w.slowBlinkRate, inv(w.eyeOpenness), s.pauseRatio, inv(s.voiceEnergy)])
            if (out.sleepinessTendency ?? 0) >= 0.65 { out.advice.append("眠気・睡眠不足の傾向が高めです。今夜は睡眠を優先し、運転など危険な作業は避けてください。") }
            out.concentrationTendency = need("concentration", [s.gazeOnScreen, inv(s.gazeAversion), w.headStability, inv(w.slowBlinkRate)])
            if let v = out.concentrationTendency, v < 0.35 { out.advice.append("集中の傾向が低めです。作業を一つに絞るか、短い休憩を挟んでみてください。") }
            out.breathingShallowness = need("breathing", [w.breathingRateDeviation, inv(w.breathingDepth), w.shoulderRaise])
            if (out.breathingShallowness ?? 0) >= 0.65 { out.advice.append("呼吸の浅さの傾向が高めです。ゆっくり息を吐く深呼吸を数回試してみてください。息苦しさがあるときは医療機関に相談してください。") }
            out.voiceStrain = need("voice_strain", [w.voiceHoarseness, w.throatClearingRate, w.coughRate])
            if (out.voiceStrain ?? 0) >= 0.65 { out.advice.append("声の疲れの傾向が高めです。声を休めて水分を取り、大きな声を避けてみてください。") }
            out.throatDiscomfortTendency = need("throat", [w.coughRate, w.throatClearingRate, w.voiceHoarseness])
            if (out.throatDiscomfortTendency ?? 0) >= 0.65 { out.advice.append("咳・喉の違和感の傾向が高めです。休養と水分を心がけ、続くときや熱があるときは医療機関に相談してください。") }
            out.eyeRednessTendency = need("eye_redness", [w.eyeRedness, s.eyeSquint, inv(w.eyeOpenness)])
            if (out.eyeRednessTendency ?? 0) >= 0.65 { out.advice.append("目の赤み・乾きの見え方の傾向が高めです。目を休めてこすらず、痛みや見え方の変化があるときは眼科に相談してください。") }
            out.jawClenchTendency = need("jaw_clench", [w.jawClench, s.lipPress, s.browDown])
            if (out.jawClenchTendency ?? 0) >= 0.65 { out.advice.append("食いしばりの傾向が高めです。歯を離して顎の力を抜き、続くときは歯科医院に相談してみてください。") }
            out.screenBreakNeed = need("screen_break", [w.screenSessionLength, s.eyeSquint, w.blinkRate, s.gazeOnScreen])
            if (out.screenBreakNeed ?? 0) >= 0.65 { out.advice.append("休憩不足の傾向が高めです。画面から離れて立ち上がり、遠くを見る時間を作ってみてください。") }
            out.activityShortageTendency = need("activity_shortage", [w.sedentaryRatio, inv(w.movementLevel), w.screenSessionLength])
            if (out.activityShortageTendency ?? 0) >= 0.65 { out.advice.append("活動量不足の傾向が高めです。短い散歩やストレッチなど、無理のない範囲で体を動かしてみてください。") }
            out.allergyLikeTendency = need("eye_nose", [w.eyeRedness, w.noseRubRate, w.sneezeRate])
            if (out.allergyLikeTendency ?? 0) >= 0.65 { out.advice.append("目鼻の違和感の傾向が高めです。顔を洗い、つらさが続くときは医療機関に相談してください。") }
            out.pulseDeviationTendency = need("pulse", [w.pulseRateDeviation, w.breathingRateDeviation, s.voiceEnergy])
            if (out.pulseDeviationTendency ?? 0) >= 0.65 { out.advice.append("脈の速さの傾向が高めです。運動直後や緊張でも上がります。胸の痛みや息苦しさがあるときはすぐに医療機関に相談してください。") }
            out.smileRichness = need("smile_richness", [s.smile, s.cheekRaise, inv(s.lipPress)])
            if let v = out.smileRichness, v < 0.35 { out.advice.append("笑顔・表情の豊かさが低めです。無理に笑う必要はありません。休憩や好きなことを挟んでみてください。") }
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
            out.relaxationTendency = need("relaxation", [s.smile, s.cheekRaise, inv(s.browDown), inv(s.lipPress)])
            if let v = out.relaxationTendency, v < 0.35 { out.advice.append("リラックスの傾向が低めです。深呼吸や短い休憩で力を抜いてみてください。") }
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
            out.facePuffinessTendency = need("face_puffiness", [w.facePuffiness, w.underEyeShadow, inv(w.eyeOpenness)])
            if (out.facePuffinessTendency ?? 0) >= 0.65 { out.advice.append("顔のむくみの見え方の傾向が高めです。睡眠と水分、塩分の取りすぎに気をつけてみてください。") }
            out.lipAppearance = need("lip_appearance", [inv(w.lipDryness), w.lipColorEvenness])
            if let v = out.lipAppearance, v < 0.35 { out.advice.append("唇の乾燥の見え方が気になる傾向です。保湿と水分補給を心がけてみてください。") }
            out.hairAppearance = need("hair_appearance", [w.hairShine, inv(w.hairFrizz), inv(w.scalpRedness)])
            if let v = out.hairAppearance, v < 0.35 { out.advice.append("髪の見え方が気になる傾向です。洗いすぎを避け、頭皮のかゆみや赤みが続くときは皮膚科に相談してください。") }
            out.sunburnAppearanceTendency = need("sunburn", [w.skinRedness, w.skinTanUnevenness, w.skinDryness])
            if (out.sunburnAppearanceTendency ?? 0) >= 0.65 { out.advice.append("日焼け・赤みの見え方の傾向が高めです。冷やして保湿し、日焼け対策を強めてみてください。痛みが強いときは皮膚科に相談してください。") }
            out.underEyeTendency = need("under_eye", [w.underEyeShadow, w.facePuffiness, inv(w.eyeOpenness)])
            if (out.underEyeTendency ?? 0) >= 0.65 { out.advice.append("目元の影の見え方の傾向が高めです。睡眠と目の休憩を優先してみてください。") }
            out.skinDrynessTendency = need("skin_dryness", [w.skinDryness, w.skinFlaking, w.lipDryness])
            if (out.skinDrynessTendency ?? 0) >= 0.65 { out.advice.append("肌の乾燥の見え方の傾向が高めです。保湿と洗顔の見直し、水分補給を心がけてみてください。") }
            if out.skinAppearance != nil {
                out.advice.append(
                    "美容チェックは見え方の目安です。保湿と日焼け対策、"
                    + "睡眠が基本です。")
            }
        }
        if consent.dental {
            out.teethAppearance = need("teeth_appearance",
                [w.teethWhiteness, inv(w.teethStain),
                 inv(w.plaqueVisibility), inv(w.gumRedness)])
            if out.teethAppearance != nil {
                out.advice.append(
                    "歯の見え方の目安です。虫歯の有無は判定できません。"
                    + "歯みがき・フロスと定期的な歯科検診が基本です。"
                    + "痛み・出血・しみる感じがあるときは歯科医院に"
                    + "相談してください。")
            }
        }
        for (name, v) in [("fatigue", out.fatigueTendency),
                          ("eye_strain", out.eyeStrainTendency),
                          ("facial_tension", out.facialTension),
                          ("voice_vitality", out.voiceVitality),
                          ("stress", out.stressTendency),
                          ("skin_appearance", out.skinAppearance),
                          ("teeth_appearance", out.teethAppearance),
                          ("posture", out.postureTendency), ("neck_shoulder", out.neckShoulderTension), ("sleepiness", out.sleepinessTendency), ("concentration", out.concentrationTendency), ("breathing", out.breathingShallowness), ("voice_strain", out.voiceStrain), ("throat", out.throatDiscomfortTendency), ("eye_redness", out.eyeRednessTendency), ("jaw_clench", out.jawClenchTendency), ("screen_break", out.screenBreakNeed), ("activity_shortage", out.activityShortageTendency), ("eye_nose", out.allergyLikeTendency), ("pulse", out.pulseDeviationTendency), ("smile_richness", out.smileRichness), ("relaxation", out.relaxationTendency), ("face_puffiness", out.facePuffinessTendency), ("lip_appearance", out.lipAppearance), ("hair_appearance", out.hairAppearance), ("sunburn", out.sunburnAppearanceTendency), ("under_eye", out.underEyeTendency), ("skin_dryness", out.skinDrynessTendency)] {
            if let v { out.levels[name] = level(v) }
        }
        if !out.levels.isEmpty { out.status = "ok" }
        return out
    }
}
