import Foundation

// 電話ガード (準備中): proof needs evidence, voice
// switches at utterance boundary, daily cap hashed.

expectEqual(
    AureaPhoneGuard.judge(
        AureaPhoneGuard.Evidence(answered: false)),
    .noAnswer)
expectEqual(
    AureaPhoneGuard.judge(
        AureaPhoneGuard.Evidence(
            answered: true, durationSec: 60,
            hasRecord: true)),
    .unproven)
expectEqual(
    AureaPhoneGuard.judge(
        AureaPhoneGuard.Evidence(
            answered: true, durationSec: 60,
            confirmationInTranscript: true,
            hasRecord: true)),
    .proven)
expect(AureaPhoneGuard.transcriptConfirms(
    "はい、予約できました。"))

var voice = AureaPhoneGuard.VoiceState(speaking: true)
voice = AureaPhoneGuard.requestVoice(voice, .bright)
expectEqual(voice.current, .natural)
voice = AureaPhoneGuard.utteranceDone(voice)
expectEqual(voice.current, .bright)

let today = "2026-12-26"
var encoded = ""
for _ in 0..<3 {
    expect(AureaPhoneGuard.checkCap(
        encoded, today: today,
        number: "090-0000-0000").allowed)
    encoded = AureaPhoneGuard.recordCall(
        encoded, today: today,
        number: "+81 90 0000 0000")
}
expect(!AureaPhoneGuard.checkCap(
    encoded, today: today,
    number: "09000000000").allowed)
expect(!encoded.contains("090"))
expect(AureaPhoneGuard.checkCap(
    encoded, today: "2026-12-27",
    number: "090-0000-0000").allowed)

let weather = AureaWeatherToday.parse(
    "{\"current\":{\"temperature_2m\":12.4,"
        + "\"weather_code\":1},\"daily\":{"
        + "\"temperature_2m_max\":[15.2],"
        + "\"temperature_2m_min\":[4.6],"
        + "\"precipitation_probability_max\":[20]}}")
expect(weather?.contains("晴れ") == true)
expect(weather?.contains("降水確率20%") == true)
expect(AureaWeatherToday.parse("{}") == nil)
