import Foundation

// In-chat image/video creation card (2026-12-26):
// natural-language detection, edit instructions,
// pricing estimates, card state transitions, probe
// and response parsing, 16-language labels.

typealias M = AureaMediaCreate

// Detection: image / video requests.
let dog = M.detect("犬の画像を作って", previous: nil)
expectEqual(dog?.kind, .image)
expectEqual(dog?.prompt, "犬")
expectEqual(dog?.ratio, .square)
expectEqual(dog?.isEdit, false)

let sea = M.detect("海の動画を作って", previous: nil)
expectEqual(sea?.kind, .video)
expectEqual(sea?.prompt, "海")
expectEqual(sea?.ratio, .landscape)
expectEqual(sea?.seconds, 5)
expectEqual(sea?.resolution, "720p")

let poster = M.detect(
    "縦長のポスターを作って", previous: nil)
expectEqual(poster?.kind, .image)
expectEqual(poster?.ratio, .portrait)

let longVideo = M.detect(
    "猫の動画を10秒1080pで作って", previous: nil)
expectEqual(longVideo?.kind, .video)
expectEqual(longVideo?.seconds, 10)
expectEqual(longVideo?.resolution, "1080p")

let english = M.detect(
    "create an image of a dog", previous: nil)
expectEqual(english?.kind, .image)
expectEqual(english?.prompt, "a dog")

// Ordinary conversation / operations / how-to are
// not creation requests.
expect(M.detect("こんにちは", previous: nil) == nil)
expect(M.detect("設定を開いて", previous: nil) == nil)
expect(M.detect("画像の作り方を教えて",
                previous: nil) == nil)
expect(M.detect("この画像を読み取って",
                previous: nil) == nil)
expect(M.detect("", previous: nil) == nil)

// Edit instructions need previous media.
expect(M.detect("これを夜にして", previous: nil) == nil)
let night = M.detect("これを夜にして", previous: dog)
expectEqual(night?.kind, .image)
expectEqual(night?.isEdit, true)
expect(night?.prompt.contains("犬") == true)
expect(night?.prompt.contains("夜") == true)
let nightVideo = M.detect(
    "さっきの動画を夜にして", previous: sea)
expectEqual(nightVideo?.kind, .video)
// Device settings never become media edits.
expect(M.detect("音量を大きくして",
                previous: dog) == nil)
expect(M.detect("画面を明るくして",
                previous: dog) == nil)

// Pricing: existing numbers only.
let probe = M.Probe()
expectEqual(probe.imageConfigured, false)
expectEqual(probe.videoPreparing, true)
expect(M.estimate(dog!, probe: probe) == nil)
expectEqual(M.estimate(sea!, probe: probe), 0.6)
expectEqual(
    M.estimate(longVideo!, probe: probe), 2.7)
expectEqual(M.formatCredits(0.6), "0.6")
expectEqual(M.formatCredits(1.2), "1.2")
expectEqual(M.formatCredits(2.70), "2.7")
expect(M.priceLine(dog!, probe: probe)
    .contains("0.05"))
expect(M.priceLine(sea!, probe: probe)
    .contains("0.6"))

// Probe parse: measured shape (2026-12-26) keeps
// image preparing; a configured probe clears it.
let measured = M.Probe.parse([
    "ok": true,
    "image_configured": false,
    "media": [[
        "id": "video_generation",
        "live": true,
        "status": "preparing",
        "verified": false,
        "sell_credits_per_second": [
            "480p": 0.06, "720p": 0.12,
            "1080p": 0.27,
        ],
    ]],
])
expectEqual(measured.imageConfigured, false)
expectEqual(measured.videoPreparing, true)
expectEqual(measured.creditsPerSecond["720p"], 0.12)
expect(measured.isPreparing(.image))
expect(measured.isPreparing(.video))

let live = M.Probe.parse([
    "image_configured": true,
    "media": [[
        "id": "video_generation",
        "live": true,
        "status": "live",
        "verified": true,
    ]],
])
expectEqual(live.imageConfigured, true)
expectEqual(live.videoPreparing, false)
expect(!live.isPreparing(.image))
expect(!live.isPreparing(.video))

// Card state transitions + start gate.
var card = M.Card(request: sea!)
expectEqual(card.phase, .editing)
expect(card.canStart(signedIn: true,
                     emergencyStopped: false,
                     probe: probe))
expect(!card.canStart(signedIn: false,
                      emergencyStopped: false,
                      probe: probe))
expect(!card.canStart(signedIn: true,
                      emergencyStopped: true,
                      probe: probe))
expect(card.begin())
expectEqual(card.phase, .running)
expect(!card.begin())  // no double-start
expect(!card.canStart(signedIn: true,
                      emergencyStopped: false,
                      probe: probe))
card.finish(url: "https://example.com/v.mp4",
            charged: 0.6)
expectEqual(card.phase, .done)
expectEqual(card.resultURL,
            "https://example.com/v.mp4")
card.backToEditing()
expectEqual(card.phase, .editing)
card.begin()
card.fail("network")
expectEqual(card.phase, .failed)
expect(card.canStart(signedIn: true,
                     emergencyStopped: false,
                     probe: probe))

// Image card cannot start while preparing.
var imageCard = M.Card(request: dog!)
expect(!imageCard.canStart(signedIn: true,
                           emergencyStopped: false,
                           probe: probe))
expect(imageCard.canStart(signedIn: true,
                          emergencyStopped: false,
                          probe: live))

// Request bodies: existing contract.
let imageBody = M.createBody(dog!)
expectEqual(imageBody["feature"] as? String,
            "image_sns")
expectEqual(imageBody["text"] as? String, "犬")
let videoBody = M.createBody(sea!)
expectEqual(videoBody["feature"] as? String,
            "video_generation")
expectEqual(videoBody["resolution"] as? String,
            "720p")
expectEqual(videoBody["seconds"] as? Int, 5)
var wide = dog!
wide.ratio = .landscape
expectEqual(M.createBody(wide)["feature"] as? String,
            "image_eyecatch")
var tall = dog!
tall.ratio = .portrait
expectEqual(M.createBody(tall)["feature"] as? String,
            "image_sns")
expect((M.createBody(tall)["extra"] as? String)?
    .contains("Vertical") == true)
let poll = M.pollBody(jobId: "j1", pollToken: "t1")
expectEqual(poll["feature"] as? String,
            "video_generation_poll")
expectEqual(poll["job_id"] as? String, "j1")
expectEqual(poll["poll_token"] as? String, "t1")

// Response parsing: done / running / failed, and
// non-https URLs never count as finished media.
let done = M.parseResult([
    "ok": true,
    "video_url": "https://example.com/v.mp4",
    "charged_credits": 0.6,
])
expect(done.isDone)
expectEqual(done.charged, 0.6)
let running = M.parseResult([
    "ok": true, "status": "processing",
    "job_id": "j1", "poll_token": "t1",
])
expect(running.isRunning)
expectEqual(running.jobId, "j1")
let failed = M.parseResult([
    "ok": false, "error": "preparing",
])
expect(failed.isFailed)
expectEqual(failed.errorText, "preparing")
let nested = M.parseResult([
    "ok": true,
    "data": ["image_url":
        "https://example.com/i.jpg"],
])
expect(nested.isDone)
let insecure = M.parseResult([
    "ok": true, "url": "http://example.com/i.jpg",
    "job_id": "j2",
])
expect(!insecure.isDone)

// 16 languages, every row filled.
expectEqual(M.labels.count, 16)
for (_, rows) in M.labels {
    expectEqual(rows.count, 26)
    expect(rows.allSatisfy { !$0.isEmpty })
}
expectEqual(M.label(2), "準備中")
expectEqual(M.label(3, lang: "en"), "Create")
expectEqual(M.ratioLabel(.portrait), "縦長")
